# Terraform: AWS infrastructure

Creates the AWS side of the ecommerce platform in `ap-south-1` (Mumbai): a
three-tier VPC across three Availability Zones, the EC2 machines for
Kubernetes and PostgreSQL, a public load balancer with HTTPS, and the
Cloudflare DNS records. It also writes the Ansible inventory, so the next
step (Ansible) can configure the machines straight away.

## Architecture

```mermaid
flowchart TB
    users([Users]) --> cf[Cloudflare<br/>DNS and HTTPS proxy]
    laptop([Your laptop<br/>Terraform, Ansible])

    subgraph aws[AWS ap-south-1]
        subgraph vpc[VPC 10.0.0.0/16, three AZs]
            igw[Internet gateway]
            subgraph public[Public subnets 10.0.1-3.0/24]
                alb[Application Load Balancer<br/>HTTPS 443, ACM *.domain]
                nat[NAT gateway, AZ a]
            end
            subgraph app[Private app subnets 10.0.11-13.0/24]
                w1[worker1, AZ a]
                w2[worker2, AZ b]
                w3[worker3, AZ c]
                cps[cp1 / cp2 / cp3<br/>control plane, one per AZ]
            end
            subgraph data[Private DB subnets 10.0.21-23.0/24]
                pgp[(Postgres primary, AZ a)]
                pgr[(Postgres replica, AZ b)]
            end
        end
        ssm[AWS Systems Manager]
        state[(S3 bucket<br/>Terraform state)]
    end

    cf --> igw --> alb
    alb -->|NodePort 30080| w1
    alb -->|NodePort 30080| w2
    alb -->|NodePort 30080| w3
    w1 -->|5432| pgp
    pgp -.->|streaming replication| pgr
    nat -->|outbound only| igw
    laptop -.->|SSH over SSM| ssm
    ssm -.-> cps
    laptop --> state
```

| Tier | Subnets | Route to the internet | What runs there |
|---|---|---|---|
| Public | `10.0.1.0/24`, `10.0.2.0/24`, `10.0.3.0/24` | Internet gateway | ALB, NAT gateway |
| Private app | `10.0.11.0/24`, `10.0.12.0/24`, `10.0.13.0/24` | NAT gateway (outbound only) | 3 control-plane nodes (t3.large), 3 workers (t3.large) |
| Private DB | `10.0.21.0/24`, `10.0.22.0/24`, `10.0.23.0/24` | NAT gateway (outbound only, for installs) | PostgreSQL primary and replica (t3.small) |

### Design decisions

- **Three AZs, one control-plane node and one worker in each.** The control
  plane needs a majority (2 of 3) to work, so it survives the loss of any one
  AZ, and every AZ serves traffic.
- **Control-plane nodes run no apps.** The ALB only targets the workers, so an
  app that misbehaves cannot starve the Kubernetes API or its database.
- **Security groups chain the tiers:** internet → ALB (80, 443) → workers
  (30080 only) → database (5432 only). The database servers also accept 5432
  from each other, for replication.
- **No SSH port anywhere, no bastion host.** Every instance has an IAM role for
  AWS Systems Manager (SSM). Ansible runs SSH inside an SSM session, so access
  is controlled by IAM and logged.
- **One NAT gateway**, in AZ a, to keep the cost down. If AZ a failed, the
  private subnets would lose outbound internet access, but running workloads
  would keep running.
- **Free S3 gateway endpoint**, so S3 traffic from private subnets skips the
  NAT gateway's per-GB charge.
- **TLS end to end:** Cloudflare's free certificate for visitors, and an ACM
  wildcard certificate on the ALB, which Cloudflare's "Full (strict)" mode
  checks. Hostnames are first-level (`shop.<domain>`), the only level
  Cloudflare's free certificate covers.
- **Hardened instances:** IMDSv2 only, encrypted gp3 volumes, no public IPs.
  A newer Ubuntu AMI never replaces a running instance (`ignore_changes`).
- **State in S3** with versioning, encryption, blocked public access, HTTPS
  only, and native lock files (no DynamoDB table).

## Layout

```
terraform/
  bootstrap/                  S3 bucket for the state (run once, local state)
  environments/production/    the stack: wires the modules together
    inventory.tf              writes ../../../ansible/inventories/production/hosts.yml
  modules/
    network/                  VPC, subnets, gateways, route tables, S3 endpoint
    security-groups/          ALB, Kubernetes node and database groups
    compute/                  control-plane and worker EC2 instances, IAM role
    database/                 PostgreSQL primary and replica EC2 instances
    alb/                      ALB, target group, listeners, ACM, Cloudflare DNS
```

## Prerequisites

- Terraform 1.11 or later
- AWS CLI v2, credentials for the target account, and the
  [Session Manager plugin](https://docs.aws.amazon.com/systems-manager/latest/userguide/session-manager-working-with-install-plugin.html)
- Your domain on Cloudflare, with its SSL/TLS mode set to **Full (strict)**
  (SSL/TLS > Overview; this applies to every proxied record in the zone)
- A Cloudflare API token with **Zone: Read** and **DNS: Edit** on that zone
- On the AWS Free plan: check that your account can launch t3.large instances

## Run it

### 1. SSH key for Ansible

```bash
ssh-keygen -t ed25519 -f ~/.ssh/ecommerce-ansible -C ecommerce-ansible
```

### 2. State bucket (once)

```bash
cd terraform/bootstrap
terraform init
terraform apply
terraform output -raw backend_config > ../environments/production/backend.hcl
```

### 3. Settings

```bash
cd ../environments/production
cp terraform.tfvars.example terraform.tfvars    # set domain_name and ssh_public_key
export CLOUDFLARE_API_TOKEN=...                  # never put it in a file in the repo
```

### 4. Create everything

```bash
terraform init -backend-config=backend.hcl
terraform plan
terraform apply
```

The first `init` adds the Cloudflare and local providers to
`.terraform.lock.hcl`: commit that file.

`apply` takes a few minutes, mostly waiting for the certificate to be issued.
When it finishes it prints the site URLs, the ALB address, the database
primary's private IP (the backend's `DB_HOST`) and the path of the Ansible
inventory it wrote.

### 5. Check access

```bash
# A shell on any node through SSM, no SSH involved
aws ssm start-session --target <instance-id> --region ap-south-1

# What Ansible does: SSH through SSM, using the generated inventory
cd ../../../ansible
ansible all -m ping
```

The ALB targets show as unhealthy until the ingress controller is running on
the cluster: that comes with the Ansible and GitOps steps.

## Cost and cleanup

With everything running, expect roughly **$0.70 an hour** (about $17 a day)
on-demand. Most of that is the eight EC2 instances; the rest is the NAT
gateway, the ALB, disks and public IPv4 addresses. Control-plane nodes on
t3.medium (`control_plane_instance_type`) would save about $3 a day. Stopping instances is not
enough to stop the charges (the NAT gateway, disks and addresses keep
billing), so destroy what you are not using:

```bash
cd terraform/environments/production
terraform destroy

# Final cleanup only: also delete the state bucket and all its versions
cd ../../bootstrap
terraform apply -var force_destroy=true
terraform destroy -var force_destroy=true
```

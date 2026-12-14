# E-commerce AWS Infrastructure

A three-tier, multi-AZ e-commerce home lab built using
Terraform, Ansible, Canonical Kubernetes and PostgreSQL.

## Architecture

Region: eu-north-1 (Stockholm)

- Three Availability Zones
- One VPC with nine subnets
- Public Application Load Balancer
- Regional NAT Gateway
- Three private Kubernetes control-plane/worker nodes
- Three private PostgreSQL nodes
- Private Kubernetes API Network Load Balancer
- Private PostgreSQL Network Load Balancer
- Patroni and three-member etcd
- Synchronous PostgreSQL replication
- Encrypted EBS storage
- pgBackRest backups and WAL archiving to S3
- AWS Systems Manager administration
- S3 Terraform remote state with native locking

## Repository structure

terraform/bootstrap/       Remote state infrastructure
terraform/environments/    Lab environment configuration
terraform/modules/         Reusable AWS modules
ansible/inventory/         Terraform inventory generation
ansible/roles/             Server configuration roles
ansible/playbooks/         Configuration and verification
ansible/platform/          Platform configuration
scripts/                   Operational automation

## Deployment policy

This project is intended for on-demand home lab use.

Do not provision workload infrastructure until all application
and GitOps repositories have completed offline validation.

Remain on the AWS Free Plan. AWS credits are limited and
resource consumption must be monitored.

## Offline validation

    terraform fmt -check -recursive terraform/
    terraform -chdir=terraform/environments/lab validate
    terraform -chdir=terraform/environments/lab test

## Final deployment

After reviewing the AWS account, credits and Terraform plan:

    scripts/deploy-infrastructure.sh --deploy

## Kubernetes administration

Open the private API tunnel:

    scripts/kubernetes-tunnel.sh k8s-1

In another terminal:

    export KUBECONFIG="$HOME/.kube/ecommerce-lab.yaml"
    kubectl get nodes
    kubectl get pods -A

## Infrastructure verification

    scripts/verify-infrastructure.sh

## Cleanup

    scripts/terraform-safe.sh lab destroy

Review the destruction plan before approval.

Database EBS volumes will be deleted during destruction.
Nonempty versioned backup buckets require explicit cleanup.

The remote-state bootstrap infrastructure is managed separately.

## Security

- No public EC2 addresses
- No public SSH access
- SSH administration through AWS SSM
- IMDSv2 required
- Encrypted storage
- Scoped PostgreSQL backup IAM permissions
- PostgreSQL TLS and SCRAM authentication
- Credentials stored outside Git

The public application ALB initially uses HTTP.
Do not expose sensitive application data before enabling HTTPS.

## Validation status

The architecture targets single-node failure tolerance.
Actual availability, failover time, data durability and backup
restoration must be verified during live acceptance testing.

## Helm and GitOps ownership

Application Helm charts, platform Helm configurations,
environment values, Argo CD applications and monitoring
configuration are maintained in the ecommerce-gitops repository.

This repository owns AWS infrastructure provisioning,
server configuration, Kubernetes bootstrap, PostgreSQL HA,
backup automation and infrastructure operations.

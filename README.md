# Ecommerce infrastructure

Terraform, Ansible, and Helm charts for the ecommerce Kubernetes platform. The
application and GitOps configuration live in the sibling repositories
`ecommerce-backend`, `ecommerce-frontend`, and `ecommerce-gitops`.

## Delivery flow

```text
push develop/staging ─┐                 ┌─> staging values in ecommerce-gitops
                      ├─> GitHub Actions ├─> build and push immutable GHCR tag
push main/prod ───────┘                 └─> production values in ecommerce-gitops
                                                    │
                                                    v
                                       Argo CD reconciles Helm charts
```

GitHub Actions in each application repository maps `develop`/`staging` to the
GitHub Environment `Staging` and `main`/`prod` to `Production`. Configure the
same variable and secret names in both GitHub Environments. The current names
and value examples are listed below.

The current workflows read these GitHub Environment variables in both
`Staging` and `Production` (keep the names identical and change the values per
environment):

| Variable | Backend value example | Frontend value example |
| --- | --- | --- |
| `REGISTRY` | `ghcr.io` | `ghcr.io` |
| `IMAGE_NAME` | `cloudops-engineering-works/ecommerce-backend` | `cloudops-engineering-works/ecommerce-frontend` |
| `TAG_PREFIX` | `staging` / `prod` | `staging` / `prod` |
| `GITOPS_REPO` | `cloudops-engineering-works/ecommerce-gitops` | `cloudops-engineering-works/ecommerce-gitops` |
| `GITOPS_VALUES_FILE` | `environments/staging/backend-values.yaml` or `environments/production/backend-values.yaml` | `environments/staging/frontend-values.yaml` or `environments/production/frontend-values.yaml` |

Set the same secret name, `GITOPS_TOKEN`, in each GitHub Environment with
permission to update the GitOps repository. The frontend workflow also reads
`NEXT_PUBLIC_SITE_URL` and `NEXT_PUBLIC_SITE_NAME`; define these in both
environments because they are consumed at image build time. The workflows use
the built-in `GITHUB_TOKEN` for GHCR login, so no separate registry password is
needed when package permissions are configured.

## Repository layout

- `terraform/`: AWS network across three AZs, Kubernetes and PostgreSQL
  instances, ALB with HTTPS, Cloudflare DNS and S3 state (see
  [`terraform/README.md`](terraform/README.md)).
- `ansible/`: Canonical Kubernetes setup and Argo CD installation/bootstrap.
- `helm/ecommerce-backend/` and `helm/ecommerce-frontend/`: application charts.
- `helm/monitoring/`: umbrella chart for Prometheus/Grafana, Loki, and Alloy.
- `../ecommerce-gitops/`: Argo CD Applications and staging/production values.

The GitOps repository references these charts from this repository. Keep runtime
deployment values, image tags, and secrets in the GitOps repository. Store
secrets in Kubernetes Secrets or an external secret manager; do not put secret
values in Git.

## Requirements

- Terraform >= 1.11, AWS provider 6.x, AWS credentials with infrastructure
  permissions, your domain on Cloudflare and a Cloudflare API token (Zone Read,
  DNS Edit). The Ubuntu 24.04 AMI is looked up automatically.
- Ansible Core and the `community.general` collection, the AWS CLI and the AWS
  Systems Manager Session Manager plugin on the Ansible controller, and the SSH
  key described in `terraform/README.md`. Ansible uses SSH tunnelled through
  SSM, so no S3 bucket is needed.
- Helm 3 for local chart lint/template commands. Argo CD renders Helm charts;
  it owns deployment lifecycle.
- GitHub access to the three repositories and GHCR package access for the
  cluster's workloads.

## Build the infrastructure

The full runbook (state bucket, settings, apply, cost and cleanup) is in
[`terraform/README.md`](terraform/README.md). In short:

```bash
cd terraform/bootstrap
terraform init && terraform apply          # S3 bucket for the state, once
terraform output -raw backend_config > ../environments/production/backend.hcl

cd ../environments/production
cp terraform.tfvars.example terraform.tfvars   # domain_name, ssh_public_key
export CLOUDFLARE_API_TOKEN=...
terraform init -backend-config=backend.hcl
terraform fmt -check -recursive ../..
terraform validate
terraform plan
```

The production network spans `ap-south-1a`, `ap-south-1b` and `ap-south-1c`,
with one control-plane node and one worker in each AZ, a self-managed
PostgreSQL primary and replica in the private database subnets, and a single
NAT Gateway for cost control. State is stored in S3 with versioning,
encryption and locking. Inspect the plan and run `terraform apply` yourself
when ready.

`terraform apply` also writes the Ansible inventory,
`ansible/inventories/production/hosts.yml`, with every instance ID, so nothing
has to be copied from the outputs by hand. The nodes have no public IPs and
the security groups do not expose the Kubernetes API.

## Configure Ansible and Canonical Kubernetes

1. Run `terraform apply` first: it writes the inventory with each instance's
   ID. Ansible connects with SSH tunnelled through an SSM session, using the
   key set in `ssh_private_key_path`. No public SSH rule is required.
2. Log the AWS CLI in to the same account and region (`ap-south-1`). The
   operator's AWS identity needs permission to start SSM sessions.
3. Install collections with `ansible-galaxy collection install -r
   ansible/requirements.yml` and set `ANSIBLE_CONFIG=ansible/ansible.cfg`.
4. Run `ansible-playbook ansible/playbooks/site.yml` from the repository root.
   The inventory routes SSH through SSM for nodes in private subnets.
5. Confirm node readiness with `ansible-playbook
   ansible/playbooks/site.yml --tags verify`.

Canonical Kubernetes is bootstrapped once on `cp1`. Ansible generates short-lived
join tokens on that node and uses them to join the other control-plane and
worker nodes. Keep the token output masked; the playbook marks token tasks as
`no_log`.

## Install Argo CD and hand over deployment ownership

Run `ansible-playbook ansible/playbooks/argocd.yml` after Kubernetes is ready.
It installs the community-maintained Argo CD Helm chart into `argocd`, adds
read-only Git credentials for the private GitOps repository when configured,
and applies the GitOps root Application. Argo CD then installs the app and
monitoring charts from this repository using environment values from
`ecommerce-gitops`.

Set `GITOPS_REPO_URL`, `INFRA_REPO_URL`, `GITOPS_USERNAME`, and `GITOPS_TOKEN`
in the Ansible controller environment before running the playbook when either
Git repository is private. Use a read-only fine-grained token that can read both
repositories. The playbook does not print the credential. For public repos,
omit the username and token.

Before Argo CD syncs application workloads, create the external database and
namespace secrets referenced by GitOps values. For the backend, the secret
`ecommerce-backend-secrets` must include `DB_USERNAME`, `DB_PASSWORD`,
`SUPERADMIN_USERNAME`, `SUPERADMIN_PASSWORD`, and `COOKIE_SECRET`. The
`DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_SCHEMA`, CORS, and asset URL settings are
provided as non-secret values. The Grafana chart expects
`grafana-admin-credentials` in `monitoring` with keys `admin-user` and
`admin-password`. Provide these through your approved secret manager or create
them out-of-band; never commit the values to either Git repository.

## Local chart checks

```bash
helm lint helm/ecommerce-backend
helm lint helm/ecommerce-frontend
helm dependency build helm/monitoring
helm lint helm/monitoring
helm template ecommerce-backend helm/ecommerce-backend -f ../ecommerce-gitops/environments/staging/backend-values.yaml
```

The monitoring chart downloads upstream dependencies from Prometheus
Community and Grafana when built. Review dependency versions and chart changes
before upgrading.

## Notes from implementation and troubleshooting

- The application workflows already use GitHub Environments and immutable
  SHA-based image tags. GitOps remains the deployment source of truth; CI only
  commits the new image tag to the appropriate values file.
- Private EC2 nodes cannot be used as direct SSH targets from a laptop. The
  Terraform-generated inventory therefore tunnels SSH through AWS SSM instead
  of opening SSH to the internet.
- The first configuration only installed the `k8s` snap; that alone did not
  create a cluster. The playbook now bootstraps the first control plane and
  joins the remaining nodes with time-limited tokens.
- Screenshots cannot be captured by the current coding environment. For the
  requested evidence, capture the Terraform plan, Ansible node readiness,
  Argo CD Applications, and Grafana dashboards in your desktop session with
  the system date/time visible. Save them under `evidence/` before submission.

## Important operational limits

The Terraform topology is a practical learning environment, not a complete
production landing zone. It uses one NAT Gateway (in `ap-south-1a`) to save
cost, Terraform runs from a workstation rather than a pipeline, and PostgreSQL
runs on two self-managed EC2 instances with manual failover and its data on
the root volume. The ALB, TLS certificate and Cloudflare DNS records are
created by Terraform; the ALB targets stay unhealthy until the ingress
controller listens on NodePort 30080, and the GitOps values still use
placeholder DNS names. Configure backups and monitoring retention for a real
deployment. NAT Gateway, EC2, EBS, the ALB and data transfer all cost money:
see `terraform/README.md` for estimates, and destroy the stack when not in use.

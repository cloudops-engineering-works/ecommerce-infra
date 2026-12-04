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

- `terraform/`: AWS VPC, subnets, security groups, and private Kubernetes nodes.
- `ansible/`: Canonical Kubernetes setup and Argo CD installation/bootstrap.
- `helm/ecommerce-backend/` and `helm/ecommerce-frontend/`: application charts.
- `helm/monitoring/`: umbrella chart for Prometheus/Grafana, Loki, and Alloy.
- `../ecommerce-gitops/`: Argo CD Applications and staging/production values.

The GitOps repository references these charts from this repository. Keep runtime
deployment values, image tags, and secrets in the GitOps repository. Store
secrets in Kubernetes Secrets or an external secret manager; do not put secret
values in Git.

## Requirements

- Terraform >= 1.9, AWS provider 6.x, AWS credentials with infrastructure
  permissions, and a valid Ubuntu 22.04+ AMI ID for the selected region.
- Ansible Core, the `amazon.aws` and `community.general` collections, AWS CLI,
  and AWS Systems Manager Session Manager Plugin on the Ansible controller.
  An S3 bucket for SSM file transfers is also required.
- Helm 3 for local chart lint/template commands. Argo CD renders Helm charts;
  it owns deployment lifecycle.
- GitHub access to the three repositories and GHCR package access for the
  cluster's workloads.

## Build the infrastructure

```bash
cd terraform/environments/production
terraform init
terraform fmt -check -recursive ../..
terraform validate
terraform plan -var='kubernetes_ami_id=ami-REPLACE_WITH_UBUNTU_AMI'
```

The production network currently spans `ap-south-1a` and `ap-south-1b`, with a
single NAT Gateway for cost control. That gateway is an availability and
cross-AZ traffic dependency. The Terraform files do not apply changes; inspect
the plan and run `terraform apply` yourself when ready. Terraform state must be
stored remotely with locking and encryption before team use.

After apply, obtain private IPs and instance IDs from Terraform outputs (or the
AWS Console). Ensure the controller reaches private nodes through SSM; the nodes
have no public IPs. The security groups are intentionally private and do not
expose a public Kubernetes API endpoint.

From the production Terraform directory, the instance IDs can be exported into
the Ansible inventory environment with:

```bash
export K8S_CP1_INSTANCE_ID="$(terraform output -json control_plane_instance_ids | jq -r '.[0]')"
export K8S_CP2_INSTANCE_ID="$(terraform output -json control_plane_instance_ids | jq -r '.[1]')"
export K8S_CP3_INSTANCE_ID="$(terraform output -json control_plane_instance_ids | jq -r '.[2]')"
export K8S_WORKER1_INSTANCE_ID="$(terraform output -json worker_instance_ids | jq -r '.[0]')"
export K8S_WORKER2_INSTANCE_ID="$(terraform output -json worker_instance_ids | jq -r '.[1]')"
```

## Configure Ansible and Canonical Kubernetes

1. Export the instance IDs from Terraform outputs as `K8S_CP1_INSTANCE_ID`,
   `K8S_CP2_INSTANCE_ID`, `K8S_CP3_INSTANCE_ID`, `K8S_WORKER1_INSTANCE_ID`, and
   `K8S_WORKER2_INSTANCE_ID`. The inventory resolves those values at runtime.
2. Set `ANSIBLE_SSM_BUCKET` to an existing S3 bucket in the same region and
   `AWS_REGION` to `ap-south-1` (or the region used by Terraform). The operator's
   AWS identity needs SSM and bucket access. No public SSH rule is required.
3. Install collections with `ansible-galaxy collection install -r
   ansible/requirements.yml` and set `ANSIBLE_CONFIG=ansible/ansible.cfg`.
4. Run `ansible-playbook ansible/playbooks/site.yml` from the repository root.
   The playbook uses the SSM connection plugin for nodes in private subnets.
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
  inventory therefore uses AWS SSM instead of opening SSH to the internet.
- The first configuration only installed the `k8s` snap; that alone did not
  create a cluster. The playbook now bootstraps the first control plane and
  joins the remaining nodes with time-limited tokens.
- Screenshots cannot be captured by the current coding environment. For the
  requested evidence, capture the Terraform plan, Ansible node readiness,
  Argo CD Applications, and Grafana dashboards in your desktop session with
  the system date/time visible. Save them under `evidence/` before submission.

## Important operational limits

The Terraform topology is a practical learning environment, not a complete
production landing zone. It currently uses one NAT Gateway, no managed state
backend, no automated Terraform deployment, and placeholder DNS names in the
GitOps values. The private node subnets also need an external AWS load balancer
or an approved network path before public clients can reach the Cilium ingress
controller. Configure domain names, TLS, external database/secrets, backups,
and monitoring retention for a real deployment. Apply costs are incurred by
NAT Gateways, EC2 instances, EBS volumes, and data transfer.

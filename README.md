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

- `terraform/`: Single-node AWS Free Plan demo in Stockholm, with local state and Session Manager access.
- `ansible/`: Canonical Kubernetes setup and Argo CD installation/bootstrap.
- `helm/ecommerce-backend/` and `helm/ecommerce-frontend/`: application charts.
- `helm/monitoring/`: umbrella chart for Prometheus/Grafana, Loki, and Alloy.
- `../ecommerce-gitops/`: Argo CD Applications and staging/production values.

The GitOps repository references these charts from this repository. Keep runtime
deployment values, image tags, and secrets in the GitOps repository. Store
secrets in Kubernetes Secrets or an external secret manager; do not put secret
values in Git.

## Requirements

- Terraform >= 1.11, AWS provider 6.x, and access to an AWS Free Plan project in
  Stockholm (`eu-north-1`).
- Ansible Core, the collections in `ansible/requirements.yml`, AWS CLI v2, the
  Session Manager plugin, and an SSH key for the generated inventory.
- Helm 3 for local chart lint/template commands. Argo CD renders Helm charts;
  it owns deployment lifecycle.
- GitHub access to the three repositories and GHCR package access for the
  cluster's workloads.

## Build the infrastructure

Follow the [Terraform runbook](terraform/README.md) to check the AWS plan,
review the Terraform plan, and verify the resulting Session Manager connection.
The configuration generates `ansible/inventories/production/hosts.yml`.

## Configure Ansible and Canonical Kubernetes

From the repository root, using the same AWS profile as Terraform:

```bash
export ANSIBLE_CONFIG=ansible/ansible.cfg
ansible-galaxy collection install -r ansible/requirements.yml
ansible-playbook ansible/playbooks/site.yml -e canonical_k8s_bootstrap_enabled=true
ansible-playbook ansible/playbooks/site.yml --tags verify
```

The inventory schedules workloads on `cp1`, the single control plane.
To configure PostgreSQL on that host, run `scripts/create-secrets.sh --generate-only`
and then `ansible-playbook ansible/playbooks/postgres.yml`.

## Install Argo CD and hand over deployment ownership

Run `ansible-playbook ansible/playbooks/argocd.yml` after Kubernetes is ready.
It installs the community-maintained Argo CD Helm chart into `argocd`, adds
read-only Git credentials for the private GitOps repository when configured,
and applies the GitOps root Application. Argo CD then installs the app and
monitoring charts from this repository using environment values from
`ecommerce-gitops`. The Stockholm inventory uses a ClusterIP service for Argo CD.
Use Kubernetes port forwarding over Session Manager to reach it.

Set `GITOPS_REPO_URL`, `INFRA_REPO_URL`, `GITOPS_USERNAME`, and `GITOPS_TOKEN`
in the Ansible controller environment before running the playbook when either
Git repository is private. Use a read-only fine-grained token that can read both
repositories. The playbook does not print the credential. For public repos,
omit the username and token.

After PostgreSQL is running, use `scripts/create-secrets.sh` with a kubeconfig
that reaches the cluster. It creates the environment namespaces and the backend,
frontend, and Grafana Secrets referenced by GitOps. The Grafana Secret is
`grafana-admin` in `monitoring`. Create these prerequisites before application
sync and keep their values out of Git.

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

## Demo limitations

The single host is a failure point. Kubernetes volumes and the PostgreSQL data
directory live on the EC2 root disk. Export any evidence or data you need before
teardown. The GitOps values require environment-specific review before
application sync, including hostnames and monitoring storage and retention.
Records for AWS credit usage are in the AWS Settings billing view.

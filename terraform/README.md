# Stockholm Terraform demo

This configuration targets an AWS Free Plan project in Europe (Stockholm),
`eu-north-1`. It creates one Ubuntu 24.04 `m7i-flex.large`, a 50 GiB encrypted
gp3 root disk, a VPC, and one subnet with an internet gateway. The instance has
one automatically assigned public IPv4 address for outbound access. Its security
group has no inbound rules. Ansible uses SSH over Session Manager. Kubernetes and
the PostgreSQL primary share the host. Terraform state is local.

Eligible EC2 usage, storage, the public IPv4 address, and any metered network
usage can consume AWS credits. Before each apply, verify **Current plan: Free**
and a positive credit balance in AWS Settings for the project. Continue only
while the project is on the Free plan. AWS documents the
[Free plan](https://docs.aws.amazon.com/awsaccountbilling/latest/aboutv2/free-tier-plans.html)
and [eligible compute and storage](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/ec2-free-tier-usage.html).
Terraform requires explicit confirmation of that check and rejects credentials
for any account other than the configured project account.

## Plan

1. Install Terraform 1.11+, a current AWS CLI v2, and the Session Manager
   plugin. Sign in and select the existing Stockholm project.

   ```bash
   aws login --profile ecommerce-demo --region eu-north-1
   export AWS_PROFILE=ecommerce-demo
   aws sts get-caller-identity --region eu-north-1 --query Account --output text
   ```

   Compare that account ID with **Additional info** on the AWS project page.
   If an SDK cannot load the login profile, use a separate profile with the
   [AWS CLI credential-process bridge](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sign-in.html#cli-configure-sign-in-process).
   Keep that same profile for Terraform, Ansible, and Session Manager.

2. Check that AWS reports the selected type as eligible. The plan separately
   checks which Stockholm zones offer the type and looks up a Free Tier–eligible
   Canonical AMI. Regional offerings alone do not confirm your project's
   permissions, quota, or available capacity.

   ```bash
   aws ec2 describe-instance-types --region eu-north-1 \
     --filters Name=instance-type,Values=m7i-flex.large Name=free-tier-eligible,Values=true \
     --query 'InstanceTypes[].InstanceType' --output text
   ```

3. From the repository root, create a dedicated key if you do not already have
   one. Copy the example variables and fill in the project account ID and
   contents of the **public** key. After checking the billing page, set
   `free_plan_confirmed = true` in the local file.

   ```bash
   ssh-keygen -t ed25519 -f ~/.ssh/ecommerce-demo
   cd terraform/environments/production
   cp terraform.tfvars.example terraform.tfvars
   ```

4. Initialize, validate, and generate the first plan.

   ```bash
   terraform init -lockfile=readonly
   terraform fmt -check
   terraform validate
   terraform plan -out=demo.tfplan
   terraform show -no-color demo.tfplan
   ```

   Check for one EC2 instance, its 50 GiB root volume, and no inbound security
   group rules. The supporting resources should be VPC networking, the SSH public
   key, the Session Manager role and instance profile, and a local inventory file.
   Capture the plan with your system date and time visible for the assignment.

## Provision and verify

Review the latest Free Plan status and the saved plan before applying. Run
these commands from the Terraform environment directory.

```bash
terraform apply demo.tfplan
instance_id=$(terraform output -raw instance_id)
aws ssm describe-instance-information --region eu-north-1 \
  --filters "Key=InstanceIds,Values=$instance_id" \
  --query 'InstanceInformationList[].PingStatus' --output text
```

Wait for `Online`. From the repository root, test the generated Ansible inventory.

```bash
export ANSIBLE_CONFIG=ansible/ansible.cfg
ansible-galaxy collection install -r ansible/requirements.yml
ansible kubernetes -m ansible.builtin.ping
```

The inventory uses `cp1` and `pg-primary` as aliases for the same instance.
The existing Ansible and Argo CD entry points are documented in the repository
README. Reach internal services through Session Manager and Kubernetes port
forwarding during the demo.

## Tear down

After capturing your evidence, use `terraform plan -destroy` to review the
teardown and run `terraform destroy` from the same checkout using the same
project profile. Terraform releases the instance's public IPv4 address and
deletes its root disk, including local Kubernetes and PostgreSQL data. Keep
local `terraform.tfstate` until teardown is complete. The state, local plan,
populated variables, keys, and generated inventory are excluded from Git.

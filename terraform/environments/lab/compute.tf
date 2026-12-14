locals {
  ubuntu_ami_id = coalesce(
    var.ubuntu_ami_id,
    data.aws_ami.ubuntu.id
  )
}

resource "aws_key_pair" "lab" {
  key_name   = "${local.name_prefix}-ssh"
  public_key = trimspace(file(pathexpand(var.ssh_public_key_path)))

  tags = local.common_tags

  lifecycle {
    precondition {
      condition = startswith(
        trimspace(file(pathexpand(var.ssh_public_key_path))),
        "ssh-ed25519 "
      )

      error_message = "Provide an OpenSSH Ed25519 public key."
    }
  }

  depends_on = [terraform_data.safety_gate]
}

module "kubernetes" {
  source = "../../modules/ec2"

  nodes  = local.kubernetes_nodes
  ami_id = local.ubuntu_ami_id

  subnet_ids = module.vpc.app_subnet_ids

  security_group_ids = [
    module.security_groups.security_group_ids["kubernetes"]
  ]

  instance_profile_name = module.iam.instance_profile_names["kubernetes"]

  key_name  = aws_key_pair.lab.key_name
  component = "Kubernetes"
  tags      = local.common_tags

  depends_on = [
    terraform_data.safety_gate,
    module.vpc,
    module.security_groups,
    module.iam
  ]
}

module "postgresql" {
  source = "../../modules/ec2"

  nodes  = local.postgresql_nodes
  ami_id = local.ubuntu_ami_id

  subnet_ids = module.vpc.database_subnet_ids

  security_group_ids = [
    module.security_groups.security_group_ids["postgresql"]
  ]

  instance_profile_name = module.iam.instance_profile_names["postgresql"]

  key_name  = aws_key_pair.lab.key_name
  component = "PostgreSQL"
  tags      = local.common_tags

  depends_on = [
    terraform_data.safety_gate,
    module.vpc,
    module.security_groups,
    module.iam
  ]
}

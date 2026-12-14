locals {
  node_roles = toset([
    "kubernetes",
    "postgresql"
  ])
}

data "aws_partition" "current" {}

data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "node" {
  for_each = local.node_roles

  name               = "${var.name_prefix}-${each.key}-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json

  tags = merge(var.tags, {
    Component = "IAM"
  })
}

resource "aws_iam_role_policy_attachment" "ssm" {
  for_each = local.node_roles

  role = aws_iam_role.node[each.key].name

  policy_arn = "arn:${data.aws_partition.current.partition}:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "node" {
  for_each = local.node_roles

  name = "${var.name_prefix}-${each.key}-profile"
  role = aws_iam_role.node[each.key].name

  tags = merge(var.tags, {
    Component = "IAM"
  })

  depends_on = [
    aws_iam_role_policy_attachment.ssm
  ]
}

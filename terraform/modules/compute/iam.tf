locals {
  k8s_node_managed_policies = {
    ssm = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
    ecr = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
  }
}

# Trust Policy: specifies WHO is allowed to assume this IAM Role (EC2 service only)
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

resource "aws_iam_role" "k8s_node" {
  name               = "${var.name_prefix}-k8s-node-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json

  tags = {
    Name = "${var.name_prefix}-k8s-node-role"
    Tier = "private-app"
  }
}

# Permissions Policies: specifies WHAT the EC2 instance is allowed to do
resource "aws_iam_role_policy_attachment" "k8s_node" {
  for_each = local.k8s_node_managed_policies

  role       = aws_iam_role.k8s_node.name
  policy_arn = each.value
}

# Instance Profile: the container AWS requires to attach an IAM Role to an EC2 instance
resource "aws_iam_instance_profile" "k8s_node" {
  name = "${var.name_prefix}-k8s-node-profile"
  role = aws_iam_role.k8s_node.name

  tags = {
    Name = "${var.name_prefix}-k8s-node-profile"
    Tier = "private-app"
  }
}

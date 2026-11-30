resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

# Trust policy: only the named GitHub Environments of one repository
data "aws_iam_policy_document" "ci_trust" {
  for_each = var.github_repositories

  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values = [
        for env in var.github_environments :
        "repo:${var.github_org}/${each.value}:environment:${env}"
      ]
    }
  }
}

resource "aws_iam_role" "ci" {
  for_each = var.github_repositories

  name               = "${var.project}-${each.key}-ci"
  assume_role_policy = data.aws_iam_policy_document.ci_trust[each.key].json
}

# Permissions: push images to this repository only
data "aws_iam_policy_document" "ci_ecr_push" {
  for_each = var.github_repositories

  statement {
    sid       = "EcrLogin"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  statement {
    sid = "PushToOwnRepository"
    actions = [
      "ecr:BatchCheckLayerAvailability",
      "ecr:InitiateLayerUpload",
      "ecr:UploadLayerPart",
      "ecr:CompleteLayerUpload",
      "ecr:PutImage",
    ]
    resources = [aws_ecr_repository.app[each.key].arn]
  }
}

resource "aws_iam_role_policy" "ci_ecr_push" {
  for_each = var.github_repositories

  name   = "ecr-push"
  role   = aws_iam_role.ci[each.key].id
  policy = data.aws_iam_policy_document.ci_ecr_push[each.key].json
}

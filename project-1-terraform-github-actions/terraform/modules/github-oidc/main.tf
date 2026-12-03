
locals {
  github_oidc_url  = "https://token.actions.githubusercontent.com"
  github_oidc_host = "token.actions.githubusercontent.com"
}

# ---------------------------------------------------------
# GITHUB ACTIONS OIDC PROVIDER
# ---------------------------------------------------------

resource "aws_iam_openid_connect_provider" "github" {
  url = local.github_oidc_url

  client_id_list = [
    "sts.amazonaws.com"
  ]

  tags = merge(var.tags, {
    Name      = "${var.project_name}-github-oidc"
    ManagedBy = "Terraform"
  })
}

# ---------------------------------------------------------
# GITHUB ACTIONS TRUST POLICIES
# One exact trust policy per GitHub Environment.
#
# Security conditions:
# 1. Audience must be sts.amazonaws.com.
# 2. Subject must match the exact repository and environment.
# 3. Git reference must be refs/heads/main.
# ---------------------------------------------------------

data "aws_iam_policy_document" "github_actions_assume_role" {
  for_each = var.github_environments

  statement {
    effect = "Allow"

    actions = [
      "sts:AssumeRoleWithWebIdentity"
    ]

    principals {
      type = "Federated"

      identifiers = [
        aws_iam_openid_connect_provider.github.arn
      ]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.github_oidc_host}:aud"

      values = [
        "sts.amazonaws.com"
      ]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.github_oidc_host}:sub"

      values = [
        "repo:${var.github_repository}:environment:${each.key}"
      ]
    }

    condition {
      test     = "StringEquals"
      variable = "${local.github_oidc_host}:ref"

      values = [
        "refs/heads/main"
      ]
    }
  }
}

# ---------------------------------------------------------
# ENVIRONMENT-SPECIFIC GITHUB ACTIONS IAM ROLES
# Permissions will be attached in a separate implementation.
# ---------------------------------------------------------

resource "aws_iam_role" "github_actions" {
  for_each = var.github_environments

  name = "${var.project_name}-github-actions-${each.key}"

  assume_role_policy = (
    data.aws_iam_policy_document.github_actions_assume_role[each.key].json
  )

  max_session_duration = 3600

  tags = merge(var.tags, {
    Name        = "${var.project_name}-github-actions-${each.key}"
    Environment = each.key
    ManagedBy   = "Terraform"
  })
}

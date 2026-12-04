data "aws_iam_policy_document" "terraform_state_access" {
  statement {
    sid    = "GetTerraformStateBucketLocation"
    effect = "Allow"

    actions = [
      "s3:GetBucketLocation"
    ]

    resources = [
      "arn:aws:s3:::${var.terraform_state_bucket_name}"
    ]
  }

  statement {
    sid    = "ListApprovedTerraformStates"
    effect = "Allow"

    actions = [
      "s3:ListBucket"
    ]

    resources = [
      "arn:aws:s3:::${var.terraform_state_bucket_name}"
    ]

    condition {
      test     = "StringLike"
      variable = "s3:prefix"

      values = flatten([
        for key in var.terraform_state_keys : [
          key,
          "${key}.tflock"
        ]
      ])
    }
  }

  statement {
    sid    = "ReadAndWriteApprovedTerraformStates"
    effect = "Allow"

    actions = [
      "s3:GetObject",
      "s3:PutObject"
    ]

    resources = [
      for key in var.terraform_state_keys :
      "arn:aws:s3:::${var.terraform_state_bucket_name}/${key}"
    ]
  }

  statement {
    sid    = "ManageApprovedTerraformStateLocks"
    effect = "Allow"

    actions = [
      "s3:GetObject",
      "s3:PutObject",
      "s3:DeleteObject"
    ]

    resources = [
      for key in var.terraform_state_keys :
      "arn:aws:s3:::${var.terraform_state_bucket_name}/${key}.tflock"
    ]
  }
}

resource "aws_iam_policy" "terraform_state_access" {
  name        = "${var.project_name}-tfstate-access"
  description = "Restricted S3 access to the shared Terraform state and lockfile."

  policy = data.aws_iam_policy_document.terraform_state_access.json

  tags = merge(var.tags, {
    Name      = "${var.project_name}-tfstate-access"
    ManagedBy = "Terraform"
  })
}

resource "aws_iam_role_policy_attachment" "infra_terraform_state_access" {
  role       = aws_iam_role.github_actions["infra"].name
  policy_arn = aws_iam_policy.terraform_state_access.arn
}
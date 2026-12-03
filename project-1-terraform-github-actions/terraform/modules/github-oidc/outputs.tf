
output "github_oidc_provider_arn" {
  description = "AWS IAM OIDC provider ARN for GitHub Actions."
  value       = aws_iam_openid_connect_provider.github.arn
}

output "github_actions_role_arns" {
  description = "GitHub Actions IAM role ARNs keyed by GitHub Environment."
  value = {
    for environment, role in aws_iam_role.github_actions :
    environment => role.arn
  }
}

output "github_actions_role_names" {
  description = "GitHub Actions IAM role names keyed by GitHub Environment."
  value = {
    for environment, role in aws_iam_role.github_actions :
    environment => role.name
  }
}
module "github_oidc" {
  source = "../../modules/github-oidc"

  project_name               = var.project_name
  github_repository          = var.github_repository
  github_repository_owner_id = var.github_repository_owner_id
  github_repository_id       = var.github_repository_id
  github_environments        = var.github_environments

  terraform_state_bucket_name = var.terraform_state_bucket_name
  terraform_state_keys        = var.terraform_state_keys

  aws_account_id = var.aws_account_id
  tags           = var.common_tags
}

output "github_oidc_provider_arn" {
  description = "GitHub Actions OIDC provider ARN."
  value       = module.github_oidc.github_oidc_provider_arn
}

output "github_actions_role_arns" {
  description = "GitHub Actions IAM role ARNs by environment."
  value       = module.github_oidc.github_actions_role_arns
}

output "github_actions_role_names" {
  description = "GitHub Actions IAM role names by environment."
  value       = module.github_oidc.github_actions_role_names
}
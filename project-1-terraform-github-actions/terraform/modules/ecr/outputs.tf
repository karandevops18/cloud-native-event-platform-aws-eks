
output "repository_urls" {
  description = "Application ECR repository URLs"

  value = {
    for env, repo in aws_ecr_repository.application :
    env => repo.repository_url
  }
}

output "repository_arns" {
  description = "Application ECR repository ARNs"

  value = {
    for env, repo in aws_ecr_repository.application :
    env => repo.arn
  }
}

output "cfn_demo_repository_url" {
  description = "CloudFormation demo ECR repository URL"
  value       = aws_ecr_repository.cfn_demo.repository_url
}

output "cfn_demo_repository_arn" {
  description = "CloudFormation demo ECR repository ARN"
  value       = aws_ecr_repository.cfn_demo.arn
}

output "state_bucket_name" {
  description = "Terraform remote state S3 bucket"
  value       = aws_s3_bucket.terraform_state.id
}

output "state_bucket_arn" {
  description = "ARN of Terraform state bucket"
  value       = aws_s3_bucket.terraform_state.arn
}
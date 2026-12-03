
variable "aws_region" {
  description = "AWS deployment region."
  type        = string
  default     = "us-east-2"
}

variable "project_name" {
  description = "Project resource naming prefix."
  type        = string
  default     = "cloud-native-event-platform"
}

variable "aws_account_id" {
  description = "AWS account ID used to construct project resource ARNs."
  type        = string
  default     = "637131561898"

  validation {
    condition     = can(regex("^[0-9]{12}$", var.aws_account_id))
    error_message = "aws_account_id must be a 12-digit AWS account ID."
  }
}

variable "github_repository" {
  description = "GitHub repository in OWNER/REPOSITORY format."
  type        = string
  default     = "karandevops18/cloud-native-event-platform-aws-eks"
}

variable "github_environments" {
  description = "GitHub Environments permitted to assume AWS roles."
  type        = set(string)
  default     = ["infra", "dev", "stage", "prod"]
}

variable "terraform_state_bucket_name" {
  description = "S3 bucket containing Terraform state."
  type        = string
  default     = "cloud-native-event-platform-tfstate-637131561898-us-east-2"
}

variable "shared_terraform_state_key" {
  description = "Exact S3 object key for the shared infrastructure Terraform state."
  type        = string
  default     = "cloud-native-event-platform/shared/terraform.tfstate"
}

variable "common_tags" {
  description = "Common resource tags."
  type        = map(string)

  default = {
    Project     = "cloud-native-event-platform"
    Owner       = "CloudNativePlatform"
    ProjectType = "Learning"
    ManagedBy   = "Terraform"
  }
}

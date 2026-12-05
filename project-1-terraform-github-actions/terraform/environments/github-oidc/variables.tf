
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

variable "github_repository_owner_id" {
  description = "Immutable numeric ID of the GitHub repository owner."
  type        = string
  default     = "193510434"

  validation {
    condition     = can(regex("^[0-9]+$", var.github_repository_owner_id))
    error_message = "github_repository_owner_id must contain only numeric digits."
  }
}

variable "github_repository_id" {
  description = "Immutable numeric ID of the GitHub repository."
  type        = string
  default     = "1479120128"

  validation {
    condition     = can(regex("^[0-9]+$", var.github_repository_id))
    error_message = "github_repository_id must contain only numeric digits."
  }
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

variable "terraform_state_keys" {
  description = "Exact S3 object keys accessible to the GitHub Actions infra role."
  type        = set(string)

  default = [
    "cloud-native-event-platform/github-oidc/terraform.tfstate",
    "cloud-native-event-platform/shared/terraform.tfstate",
    "cloud-native-event-platform/dev/terraform.tfstate",
    "cloud-native-event-platform/stage/terraform.tfstate",
    "cloud-native-event-platform/prod/terraform.tfstate"
  ]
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

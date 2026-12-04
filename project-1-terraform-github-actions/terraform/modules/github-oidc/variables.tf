
variable "project_name" {
  description = "Project naming prefix for GitHub Actions IAM roles."
  type        = string
}

variable "github_repository" {
  description = "Exact GitHub repository in OWNER/REPOSITORY format."
  type        = string

  default = "karandevops18/cloud-native-event-platform-aws-eks"

  validation {
    condition     = can(regex("^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$", var.github_repository))
    error_message = "github_repository must use OWNER/REPOSITORY format."
  }
}

variable "github_repository_owner_id" {
  description = "Immutable numeric ID of the GitHub repository owner."
  type        = string

  validation {
    condition     = can(regex("^[0-9]+$", var.github_repository_owner_id))
    error_message = "github_repository_owner_id must contain only numeric digits."
  }
}

variable "github_repository_id" {
  description = "Immutable numeric ID of the GitHub repository."
  type        = string

  validation {
    condition     = can(regex("^[0-9]+$", var.github_repository_id))
    error_message = "github_repository_id must contain only numeric digits."
  }
}

variable "github_environments" {
  description = "GitHub Environments permitted to assume dedicated AWS roles."
  type        = set(string)

  default = [
    "infra",
    "dev",
    "stage",
    "prod"
  ]

  validation {
    condition = (
      length(var.github_environments) == 4 &&
      var.github_environments == toset(["infra", "dev", "stage", "prod"])
    )
    error_message = "The configured GitHub Environments must be infra, dev, stage, and prod."
  }
}

variable "tags" {
  description = "Common resource tags."
  type        = map(string)
  default     = {}
}

variable "terraform_state_bucket_name" {
  description = "S3 bucket containing the shared Terraform state."
  type        = string

  validation {
    condition     = length(trimspace(var.terraform_state_bucket_name)) > 0
    error_message = "terraform_state_bucket_name must not be empty."
  }
}

variable "terraform_state_keys" {
  description = "Exact S3 object keys for GitHub OIDC, shared, dev, stage, and prod Terraform states."
  type        = set(string)

  validation {
    condition = (
      length(var.terraform_state_keys) == 5 &&
      var.terraform_state_keys == toset([
        "cloud-native-event-platform/github-oidc/terraform.tfstate",
        "cloud-native-event-platform/shared/terraform.tfstate",
        "cloud-native-event-platform/dev/terraform.tfstate",
        "cloud-native-event-platform/stage/terraform.tfstate",
        "cloud-native-event-platform/prod/terraform.tfstate"
      ])
    )

    error_message = "terraform_state_keys must contain exactly the approved GitHub OIDC, shared, dev, stage, and prod state keys."
  }
}

variable "aws_account_id" {
  description = "AWS account ID used to construct project resource ARNs."
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.aws_account_id))
    error_message = "aws_account_id must be a 12-digit AWS account ID."
  }
}

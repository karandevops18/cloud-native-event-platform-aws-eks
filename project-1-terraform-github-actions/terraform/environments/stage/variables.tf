
variable "aws_region" {
  description = "AWS region for the STAGE environment."
  type        = string
  default     = "us-east-2"
}

variable "aws_account_id" {
  description = "AWS account ID."
  type        = string
  default     = "637131561898"

  validation {
    condition     = can(regex("^[0-9]{12}$", var.aws_account_id))
    error_message = "AWS account ID must contain exactly 12 digits."
  }
}

variable "project_name" {
  description = "Project naming prefix."
  type        = string
  default     = "cloud-native-event-platform"
}

variable "environment" {
  description = "Deployment environment."
  type        = string
  default     = "stage"

  validation {
    condition     = var.environment == "stage"
    error_message = "This Terraform root is dedicated to the STAGE environment."
  }
}

variable "common_tags" {
  description = "Common resource tags."
  type        = map(string)

  default = {
    Project     = "cloud-native-event-platform"
    Environment = "stage"
    Owner       = "CloudNativePlatform"
    ProjectType = "Learning"
    ManagedBy   = "Terraform"
  }
}

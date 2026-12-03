
variable "project_name" {
  description = "Project naming prefix"
  type        = string
}

variable "environments" {
  description = "Application environments"
  type        = set(string)
  default     = ["dev", "stage", "prod"]
}

variable "enable_image_scanning" {
  description = "Enable ECR image scanning on push"
  type        = bool
  default     = true
}

variable "tags" {
  description = "Common resource tags"
  type        = map(string)
  default     = {}
}

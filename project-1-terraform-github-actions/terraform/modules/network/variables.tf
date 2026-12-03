variable "project_name" {
  description = "Project identifier used in resource names."
  type        = string
}

variable "vpc_cidr" {
  description = "VPC CIDR. The approved subnet layout is designed for 10.20.0.0/16."
  type        = string
  default     = "10.20.0.0/16"

  validation {
    condition     = var.vpc_cidr == "10.20.0.0/16"
    error_message = "This module's approved subnet layout requires vpc_cidr = 10.20.0.0/16."
  }
}

variable "cluster_name" {
  description = "EKS cluster name used for subnet discovery tags."
  type        = string
}

variable "tags" {
  description = "Common resource tags."
  type        = map(string)
  default     = {}
}

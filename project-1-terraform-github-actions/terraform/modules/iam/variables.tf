variable "project_name" {
  description = "Project naming prefix."
  type        = string
}

variable "cluster_name" {
  description = "EKS cluster name used to scope Pod Identity trust."
  type        = string
}

variable "aws_region" {
  description = "AWS region hosting the EKS cluster."
  type        = string
}

variable "enable_bootstrap_cni_policy" {
  description = "Temporarily attach VPC CNI permissions to the worker role during initial bootstrap."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Common resource tags."
  type        = map(string)
  default     = {}
}
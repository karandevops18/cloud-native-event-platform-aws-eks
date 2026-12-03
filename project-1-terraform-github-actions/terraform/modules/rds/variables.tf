variable "project_name" {
  description = "Project naming prefix."
  type        = string
}

variable "vpc_id" {
  description = "Shared VPC ID."
  type        = string
}

variable "private_db_subnet_ids" {
  description = "Private database subnet IDs in at least two AZs."
  type        = list(string)

  validation {
    condition     = length(var.private_db_subnet_ids) >= 2
    error_message = "RDS DB subnet groups require subnets in at least two Availability Zones."
  }
}

variable "application_security_group_id" {
  description = "Dedicated EKS worker/application security group allowed to connect to PostgreSQL."
  type        = string
}

variable "database_name" {
  description = "Initial PostgreSQL database name."
  type        = string
  default     = "event_platform"
}

variable "master_username" {
  description = "RDS master username. The password is managed by RDS in Secrets Manager."
  type        = string
  default     = "dbadmin"
}

variable "engine_version" {
  description = "PostgreSQL engine version available in the deployment region."
  type        = string
}

variable "instance_class" {
  description = "RDS instance class."
  type        = string
  default     = "db.t4g.micro"
}

variable "allocated_storage" {
  description = "Initial allocated storage in GiB."
  type        = number
  default     = 20
}

variable "log_retention_days" {
  description = "PostgreSQL CloudWatch log retention."
  type        = number
  default     = 1
}

variable "tags" {
  description = "Common resource tags."
  type        = map(string)
  default     = {}
}

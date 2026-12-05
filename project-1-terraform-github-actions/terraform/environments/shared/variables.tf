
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

variable "cluster_name" {
  description = "Shared EKS cluster name."
  type        = string
  default     = "cloud-native-event-eks"
}

variable "vpc_cidr" {
  description = "Approved shared VPC CIDR."
  type        = string
  default     = "10.20.0.0/16"
}

variable "kubernetes_version" {
  description = "EKS Kubernetes control plane version."
  type        = string
  default     = "1.37"
}

variable "ubuntu_ami_id" {
  description = "Verified Ubuntu EKS-compatible AMI ID for us-east-2."
  type        = string
}

variable "eks_public_access_cidrs" {
  description = "GitHub Actions runner public IPv4 address in /32 CIDR notation."
  type        = list(string)

  validation {
    condition = length(var.eks_public_access_cidrs) > 0 && alltrue([
      for cidr in var.eks_public_access_cidrs :
      can(cidrhost(cidr, 0)) && can(regex("/32$", cidr))
    ])
    error_message = "Provide the GitHub Actions runner IPv4 address in /32 CIDR notation."
  }
}

variable "node_instance_type" {
  description = "EKS worker instance type."
  type        = string
  default     = "t3.medium"
}

variable "node_min_size" {
  description = "Minimum EKS worker count."
  type        = number
  default     = 2
}

variable "node_desired_size" {
  description = "Initial desired EKS worker count."
  type        = number
  default     = 2
}

variable "node_max_size" {
  description = "Maximum EKS worker count."
  type        = number
  default     = 3
}

variable "node_disk_size" {
  description = "Encrypted worker root volume size in GiB."
  type        = number
  default     = 30
}

variable "cluster_log_retention_days" {
  description = "EKS control plane log retention."
  type        = number
  default     = 1
}

variable "database_name" {
  description = "Initial PostgreSQL database name."
  type        = string
  default     = "event_platform"
}

variable "database_master_username" {
  description = "RDS master username."
  type        = string
  default     = "dbadmin"
}

variable "rds_engine_version" {
  description = "PostgreSQL engine version available in us-east-2."
  type        = string
}

variable "rds_instance_class" {
  description = "RDS instance class."
  type        = string
  default     = "db.t4g.micro"
}

variable "rds_allocated_storage" {
  description = "Initial RDS storage in GiB."
  type        = number
  default     = 20
}

variable "rds_log_retention_days" {
  description = "RDS PostgreSQL log retention."
  type        = number
  default     = 1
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


variable "enable_bootstrap_cni_policy" {
  description = "Temporary VPC CNI permission for initial EKS node bootstrap. Disable after Pod Identity verification."
  type        = bool
  default     = true
}


# ---------------------------------------------------------
# EKS Managed Add-on Versions
# ---------------------------------------------------------

variable "vpc_cni_addon_version" {
  description = "Amazon VPC CNI EKS add-on version."
  type        = string
  default     = "v1.22.4-eksbuild.14"
}

variable "coredns_addon_version" {
  description = "CoreDNS EKS add-on version."
  type        = string
  default     = "v1.14.7-eksbuild.35"
}

variable "kube_proxy_addon_version" {
  description = "kube-proxy EKS add-on version."
  type        = string
  default     = "v1.37.0-eksbuild.39"
}

variable "ebs_csi_addon_version" {
  description = "Amazon EBS CSI Driver EKS add-on version."
  type        = string
  default     = "v1.69.0-eksbuild.1"
}

variable "pod_identity_agent_addon_version" {
  description = "Amazon EKS Pod Identity Agent add-on version."
  type        = string
  default     = "v1.4.1-eksbuild.3"
}
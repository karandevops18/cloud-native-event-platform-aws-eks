variable "cluster_name" {
  description = "EKS cluster name."
  type        = string
}

variable "kubernetes_version" {
  description = "EKS Kubernetes version supported in the selected region."
  type        = string
}

variable "cluster_role_arn" {
  description = "EKS control plane IAM role ARN."
  type        = string
}

variable "node_role_arn" {
  description = "EKS worker node IAM role ARN."
  type        = string
}

variable "private_subnet_ids" {
  description = "At least two private application subnets in distinct AZs."
  type        = list(string)

  validation {
    condition = (
      length(var.private_subnet_ids) >= 2 &&
      length(distinct(var.private_subnet_ids)) >= 2
    )
    error_message = "Provide at least two distinct private subnet IDs."
  }
}

variable "public_access_cidrs" {
  description = "Authorized IPv4 CIDRs for public Kubernetes API access. Supply the operator IP as /32."
  type        = list(string)

  validation {
    condition     = length(var.public_access_cidrs) > 0 && alltrue([for cidr in var.public_access_cidrs : can(cidrhost(cidr, 0))])
    error_message = "Provide at least one valid IPv4 CIDR for the public EKS endpoint."
  }
}

variable "ubuntu_ami_id" {
  description = "Region-specific Ubuntu 24.04 EKS-compatible AMD64 AMI ID, verified for the selected Kubernetes version."
  type        = string
}

variable "node_instance_type" {
  description = "Worker node instance type."
  type        = string
  default     = "t3.medium"
}

variable "node_min_size" {
  description = "Minimum managed node group size."
  type        = number
  default     = 2
}

variable "node_desired_size" {
  description = "Initial desired managed node group size."
  type        = number
  default     = 2
}

variable "node_max_size" {
  description = "Maximum managed node group size."
  type        = number
  default     = 3
}

variable "node_disk_size" {
  description = "Worker root volume size in GiB."
  type        = number
  default     = 30
}

variable "cluster_log_retention_days" {
  description = "CloudWatch EKS control-plane log retention."
  type        = number
  default     = 1
}

variable "tags" {
  description = "Common resource tags."
  type        = map(string)
  default     = {}
}


# ---------------------------------------------------------
# EKS Add-on Pod Identity Role ARNs
# ---------------------------------------------------------

variable "vpc_cni_role_arn" {
  description = "IAM role ARN used by the Amazon VPC CNI add-on through EKS Pod Identity."
  type        = string
}

variable "ebs_csi_role_arn" {
  description = "IAM role ARN used by the Amazon EBS CSI Driver add-on through EKS Pod Identity."
  type        = string
}

variable "load_balancer_controller_role_arn" {
  description = "IAM role ARN used by AWS Load Balancer Controller through EKS Pod Identity."
  type        = string
}


# ---------------------------------------------------------
# EKS Managed Add-on Versions
# ---------------------------------------------------------

variable "vpc_cni_addon_version" {
  description = "Pinned version of the Amazon VPC CNI EKS add-on."
  type        = string
  default     = "v1.22.4-eksbuild.14"
}

variable "coredns_addon_version" {
  description = "Pinned version of the CoreDNS EKS add-on."
  type        = string
  default     = "v1.14.7-eksbuild.35"
}

variable "kube_proxy_addon_version" {
  description = "Pinned version of the kube-proxy EKS add-on."
  type        = string
  default     = "v1.36.0-eksbuild.65"
}

variable "ebs_csi_addon_version" {
  description = "Pinned version of the Amazon EBS CSI Driver EKS add-on."
  type        = string
  default     = "v1.68.1-eksbuild.1"
}

variable "pod_identity_agent_addon_version" {
  description = "Pinned version of the Amazon EKS Pod Identity Agent add-on."
  type        = string
  default     = "v1.4.1-eksbuild.3"
}
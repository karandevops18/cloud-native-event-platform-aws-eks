
# Network outputs
output "vpc_id" {
  description = "Shared VPC ID."
  value       = module.network.vpc_id
}

output "public_subnet_ids" {
  description = "Public subnet IDs."
  value       = module.network.public_subnet_ids
}

output "private_app_subnet_ids" {
  description = "Private application subnet IDs."
  value       = module.network.private_app_subnet_ids
}

output "private_db_subnet_ids" {
  description = "Private database subnet IDs."
  value       = module.network.private_db_subnet_ids
}

output "availability_zones" {
  description = "Selected Availability Zones."
  value       = module.network.availability_zones
}

output "nat_gateway_id" {
  description = "Shared NAT Gateway ID."
  value       = module.network.nat_gateway_id
}

# IAM outputs
output "eks_cluster_role_arn" {
  description = "EKS cluster IAM role ARN."
  value       = module.iam.eks_cluster_role_arn
}

output "eks_node_role_arn" {
  description = "EKS worker IAM role ARN."
  value       = module.iam.eks_node_role_arn
}

# EKS outputs
output "eks_cluster_name" {
  description = "Shared EKS cluster name."
  value       = module.eks.cluster_name
}

output "eks_cluster_endpoint" {
  description = "EKS Kubernetes API endpoint."
  value       = module.eks.cluster_endpoint
}

output "eks_node_security_group_id" {
  description = "Worker security group used by RDS ingress."
  value       = module.eks.node_security_group_id
}

output "eks_node_group_status" {
  description = "Managed node group status."
  value       = module.eks.node_group_status
}

# RDS outputs
output "rds_endpoint" {
  description = "Shared PostgreSQL endpoint."
  value       = module.rds.rds_endpoint
}

output "rds_port" {
  description = "PostgreSQL port."
  value       = module.rds.rds_port
}

output "rds_secret_arn" {
  description = "RDS-managed master credentials secret ARN."
  value       = module.rds.master_secret_arn
}

# ECR outputs
output "ecr_repository_urls" {
  description = "Application ECR repository URLs by environment."
  value       = module.ecr.repository_urls
}

output "ecr_cfn_demo_repository_url" {
  description = "CloudFormation demo ECR repository URL."
  value       = module.ecr.cfn_demo_repository_url
}

# ---------------------------------------------------------
# EKS Cluster Additional Outputs
# ---------------------------------------------------------

output "eks_cluster_arn" {
  description = "Shared EKS cluster ARN."
  value       = module.eks.cluster_arn
}

output "eks_cluster_security_group_id" {
  description = "EKS control plane security group ID."
  value       = module.eks.cluster_security_group_id
}

output "eks_cluster_node_group_arn" {
  description = "EKS managed node group ARN."
  value       = module.eks.node_group_arn
}


# ---------------------------------------------------------
# EKS Managed Add-on Versions
# ---------------------------------------------------------

output "eks_addon_versions" {
  description = "Configured EKS managed add-on versions."

  value = {
    vpc_cni            = module.eks.vpc_cni_addon_version
    coredns            = module.eks.coredns_addon_version
    kube_proxy         = module.eks.kube_proxy_addon_version
    ebs_csi            = module.eks.ebs_csi_addon_version
    pod_identity_agent = module.eks.pod_identity_agent_addon_version
  }
}


# ---------------------------------------------------------
# EKS Managed Add-on Status
# ---------------------------------------------------------




# ---------------------------------------------------------
# Pod Identity Outputs
# ---------------------------------------------------------

output "load_balancer_controller_pod_identity_association_arn" {
  description = "AWS Load Balancer Controller Pod Identity association ARN."
  value       = module.eks.load_balancer_controller_association_arn
}

output "vpc_cni_pod_identity_role_arn" {
  description = "Dedicated IAM role ARN for VPC CNI."
  value       = module.iam.vpc_cni_role_arn
}

output "ebs_csi_pod_identity_role_arn" {
  description = "Dedicated IAM role ARN for EBS CSI Driver."
  value       = module.iam.ebs_csi_role_arn
}

output "load_balancer_controller_pod_identity_role_arn" {
  description = "Dedicated IAM role ARN for AWS Load Balancer Controller."
  value       = module.iam.load_balancer_controller_role_arn
}
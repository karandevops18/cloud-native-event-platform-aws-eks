output "cluster_name" {
  description = "EKS cluster name."
  value       = aws_eks_cluster.this.name
}

output "cluster_arn" {
  description = "EKS cluster ARN."
  value       = aws_eks_cluster.this.arn
}

output "cluster_endpoint" {
  description = "EKS Kubernetes API endpoint."
  value       = aws_eks_cluster.this.endpoint
}

output "cluster_certificate_authority_data" {
  description = "EKS cluster certificate authority data."
  value       = aws_eks_cluster.this.certificate_authority[0].data
  sensitive   = true
}

output "cluster_security_group_id" {
  description = "EKS control plane cluster security group ID."
  value       = aws_eks_cluster.this.vpc_config[0].cluster_security_group_id
}

output "node_security_group_id" {
  description = "Dedicated EKS worker node security group ID. Use this as the RDS ingress source."
  value       = aws_security_group.nodes.id
}

output "node_group_arn" {
  description = "EKS managed node group ARN."
  value       = aws_eks_node_group.this.arn
}

output "node_group_status" {
  description = "EKS managed node group status."
  value       = aws_eks_node_group.this.status
}

# ---------------------------------------------------------
# EKS Managed Add-on Outputs
# ---------------------------------------------------------

output "vpc_cni_addon_version" {
  description = "Installed Amazon VPC CNI add-on version."
  value       = aws_eks_addon.vpc_cni.addon_version
}

output "coredns_addon_version" {
  description = "Installed CoreDNS add-on version."
  value       = aws_eks_addon.coredns.addon_version
}

output "kube_proxy_addon_version" {
  description = "Installed kube-proxy add-on version."
  value       = aws_eks_addon.kube_proxy.addon_version
}

output "ebs_csi_addon_version" {
  description = "Installed Amazon EBS CSI Driver add-on version."
  value       = aws_eks_addon.ebs_csi.addon_version
}

output "pod_identity_agent_addon_version" {
  description = "Installed EKS Pod Identity Agent add-on version."
  value       = aws_eks_addon.pod_identity_agent.addon_version
}


# ---------------------------------------------------------
# EKS Add-on Status Outputs
# ---------------------------------------------------------



# ---------------------------------------------------------
# AWS Load Balancer Controller Pod Identity
# ---------------------------------------------------------

output "load_balancer_controller_association_arn" {
  description = "EKS Pod Identity association ARN for AWS Load Balancer Controller."
  value       = aws_eks_pod_identity_association.load_balancer_controller.association_arn
}

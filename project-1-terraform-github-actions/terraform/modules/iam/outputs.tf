output "eks_cluster_role_arn" {
  description = "EKS control plane IAM role ARN."
  value       = aws_iam_role.eks_cluster.arn
}

output "eks_node_role_arn" {
  description = "EKS managed node group IAM role ARN."
  value       = aws_iam_role.eks_node.arn
}

output "vpc_cni_role_arn" {
  description = "VPC CNI Pod Identity IAM role ARN."
  value       = aws_iam_role.vpc_cni.arn
}

output "ebs_csi_role_arn" {
  description = "EBS CSI Pod Identity IAM role ARN."
  value       = aws_iam_role.ebs_csi.arn
}

output "load_balancer_controller_role_arn" {
  description = "AWS Load Balancer Controller Pod Identity IAM role ARN."
  value       = aws_iam_role.load_balancer_controller.arn
}

output "load_balancer_controller_policy_arn" {
  description = "AWS Load Balancer Controller customer-managed policy ARN."
  value       = aws_iam_policy.load_balancer_controller.arn
}
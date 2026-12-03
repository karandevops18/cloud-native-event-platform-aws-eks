output "vpc_id" {
  description = "VPC ID."
  value       = aws_vpc.this.id
}

output "public_subnet_ids" {
  description = "Public subnet IDs."
  value       = [aws_subnet.this["public-a"].id, aws_subnet.this["public-b"].id]
}

output "private_app_subnet_ids" {
  description = "Private application subnet IDs."
  value       = [aws_subnet.this["private-app-a"].id, aws_subnet.this["private-app-b"].id]
}

output "private_db_subnet_ids" {
  description = "Private database subnet IDs."
  value       = [aws_subnet.this["private-db-a"].id, aws_subnet.this["private-db-b"].id]
}

output "availability_zones" {
  description = "Selected availability zones."
  value       = local.azs
}

output "nat_gateway_id" {
  description = "Single NAT Gateway ID."
  value       = aws_nat_gateway.this.id
}

output "eks_auth_endpoint_id" {
  description = "EKS Auth API interface VPC endpoint ID."
  value       = aws_vpc_endpoint.eks_auth.id
}

output "eks_auth_endpoint_dns_entries" {
  description = "DNS entries for the EKS Auth API interface endpoint."
  value       = aws_vpc_endpoint.eks_auth.dns_entry
}

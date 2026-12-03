# EKS Terraform Module

Creates the shared EKS control plane and a managed node group.

## Approved baseline

- Private application subnets in two AZs
- Public and private Kubernetes API endpoints
- Public endpoint restricted to an operator-supplied IPv4 CIDR `/32`
- Five EKS control-plane log categories
- One-day CloudWatch log retention
- Managed node group: `t3.medium`, min/desired 2, max 3
- Custom Ubuntu 24.04 AMD64 AMI
- Encrypted 30 GiB gp3 worker root volume
- Dedicated worker-node security group

## Critical AMI requirement

The supplied AMI must be an Ubuntu EKS-optimized image compatible with the exact EKS Kubernetes version and region, and must contain a compatible `/etc/eks/bootstrap.sh`. A generic Ubuntu AMI is not sufficient. Verify the Canonical EKS image release and bootstrap behavior before deployment. The module intentionally does not discover or guess an AMI ID.

## Security

The dedicated worker-node security group is exposed as `node_security_group_id`.
The RDS module must use this ID as its PostgreSQL ingress source, not the EKS control-plane cluster security group.

The bootstrap script does not enable shell tracing because cluster metadata should not be unnecessarily written to cloud-init logs.

## Access

The EKS cluster creator admin permission is enabled for initial lab bootstrap. Replace or explicitly manage this access through EKS access entries before treating the cluster as a long-lived environment.

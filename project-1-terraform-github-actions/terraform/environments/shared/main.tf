
module "network" {
  source = "../../modules/network"

  project_name = var.project_name
  cluster_name = var.cluster_name
  vpc_cidr     = var.vpc_cidr
  tags         = var.common_tags
}

# Base IAM roles required before creating the EKS cluster.
module "iam" {
  source = "../../modules/iam"

  project_name                = var.project_name
  cluster_name                = var.cluster_name
  aws_region                  = var.aws_region
  enable_bootstrap_cni_policy = var.enable_bootstrap_cni_policy

  tags = var.common_tags
}





# Shared EKS control plane and managed worker nodes.
module "eks" {
  source = "../../modules/eks"

  cluster_name       = var.cluster_name
  kubernetes_version = var.kubernetes_version

  cluster_role_arn = module.iam.eks_cluster_role_arn
  node_role_arn    = module.iam.eks_node_role_arn

  private_subnet_ids = module.network.private_app_subnet_ids

  public_access_cidrs = var.eks_public_access_cidrs

  ubuntu_ami_id = var.ubuntu_ami_id

  node_instance_type = var.node_instance_type
  node_min_size      = var.node_min_size
  node_desired_size  = var.node_desired_size
  node_max_size      = var.node_max_size
  node_disk_size     = var.node_disk_size

  cluster_log_retention_days = var.cluster_log_retention_days

  # EKS Pod Identity IAM Roles
  vpc_cni_role_arn                  = module.iam.vpc_cni_role_arn
  ebs_csi_role_arn                  = module.iam.ebs_csi_role_arn
  load_balancer_controller_role_arn = module.iam.load_balancer_controller_role_arn

  # EKS Managed Add-on Versions
  vpc_cni_addon_version            = var.vpc_cni_addon_version
  coredns_addon_version            = var.coredns_addon_version
  kube_proxy_addon_version         = var.kube_proxy_addon_version
  ebs_csi_addon_version            = var.ebs_csi_addon_version
  pod_identity_agent_addon_version = var.pod_identity_agent_addon_version

  tags = var.common_tags

  depends_on = [
    module.iam,
    module.network
  ]
}

# Shared PostgreSQL instance, accessible only from EKS worker nodes.
module "rds" {
  source = "../../modules/rds"

  project_name                  = var.project_name
  vpc_id                        = module.network.vpc_id
  private_db_subnet_ids         = module.network.private_db_subnet_ids
  application_security_group_id = module.eks.node_security_group_id

  database_name      = var.database_name
  master_username    = var.database_master_username
  engine_version     = var.rds_engine_version
  instance_class     = var.rds_instance_class
  allocated_storage  = var.rds_allocated_storage
  log_retention_days = var.rds_log_retention_days

  tags = var.common_tags
}

# Three application repositories and one CloudFormation demo repository.
module "ecr" {
  source = "../../modules/ecr"

  project_name          = var.project_name
  environments          = ["dev", "stage", "prod"]
  enable_image_scanning = true

  tags = var.common_tags
}

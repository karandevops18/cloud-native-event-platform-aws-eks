resource "aws_cloudwatch_log_group" "cluster" {
  name              = "/aws/eks/${var.cluster_name}/cluster"
  retention_in_days = var.cluster_log_retention_days

  tags = merge(var.tags, {
    Name = "${var.cluster_name}-control-plane-logs"
  })
}

resource "aws_eks_cluster" "this" {
  name     = var.cluster_name
  role_arn = var.cluster_role_arn
  version  = var.kubernetes_version

  enabled_cluster_log_types = [
    "api",
    "audit",
    "authenticator",
    "controllerManager",
    "scheduler"
  ]

  vpc_config {
    subnet_ids              = var.private_subnet_ids
    endpoint_private_access = true
    endpoint_public_access  = true
    public_access_cidrs     = var.public_access_cidrs
  }

  access_config {
    authentication_mode                         = "API_AND_CONFIG_MAP"
    bootstrap_cluster_creator_admin_permissions = true
  }

  tags = var.tags

  depends_on = [aws_cloudwatch_log_group.cluster]
}

# Dedicated node SG gives the RDS module a precise, explicit source SG.
resource "aws_security_group" "nodes" {
  name_prefix = "${var.cluster_name}-nodes-"
  description = "Security group for EKS managed worker nodes."
  vpc_id      = data.aws_subnet.selected[0].vpc_id

  ingress {
    description = "Node-to-node communication."
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    self        = true
  }

  ingress {
    description     = "Control plane to worker kubelet and control ports."
    from_port       = 1025
    to_port         = 65535
    protocol        = "tcp"
    security_groups = [aws_eks_cluster.this.vpc_config[0].cluster_security_group_id]
  }

  ingress {
    description     = "Control plane to worker HTTPS."
    from_port       = 443
    to_port         = 443
    protocol        = "tcp"
    security_groups = [aws_eks_cluster.this.vpc_config[0].cluster_security_group_id]
  }

  egress {
    description = "Outbound traffic through the private subnet NAT route."
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, {
    Name = "${var.cluster_name}-worker-nodes-sg"
  })
}

data "aws_subnet" "selected" {
  count = length(var.private_subnet_ids)
  id    = var.private_subnet_ids[count.index]
}

resource "aws_launch_template" "workers" {
  name_prefix   = "${var.cluster_name}-workers-"
  image_id      = var.ubuntu_ami_id
  instance_type = var.node_instance_type

  vpc_security_group_ids = [
    aws_security_group.nodes.id,
    aws_eks_cluster.this.vpc_config[0].cluster_security_group_id
  ]

  block_device_mappings {
    device_name = "/dev/sda1"

    ebs {
      volume_size           = var.node_disk_size
      volume_type           = "gp3"
      encrypted             = true
      kms_key_id            = "alias/aws/ebs"
      delete_on_termination = true
    }
  }

  user_data = base64encode(templatefile(
    "${path.module}/ubuntu-bootstrap.sh.tftpl",
    {
      cluster_name     = aws_eks_cluster.this.name
      cluster_endpoint = aws_eks_cluster.this.endpoint
      cluster_ca       = aws_eks_cluster.this.certificate_authority[0].data
    }
  ))

  tag_specifications {
    resource_type = "instance"

    tags = merge(var.tags, {
      Name = "${var.cluster_name}-worker"
    })
  }

  tags = var.tags

  depends_on = [
    aws_eks_cluster.this,
    aws_security_group.nodes
  ]
}

resource "aws_eks_node_group" "this" {
  cluster_name    = aws_eks_cluster.this.name
  node_group_name = "${var.cluster_name}-managed-workers"
  node_role_arn   = var.node_role_arn
  subnet_ids      = var.private_subnet_ids


  scaling_config {
    min_size     = var.node_min_size
    desired_size = var.node_desired_size
    max_size     = var.node_max_size
  }

  update_config {
    max_unavailable = 1
  }

  launch_template {
    id      = aws_launch_template.workers.id
    version = tostring(aws_launch_template.workers.latest_version)
  }

  tags = var.tags

  depends_on = [
    aws_eks_cluster.this,
    aws_launch_template.workers
  ]

  lifecycle {
    ignore_changes = [scaling_config[0].desired_size]
  }
}


# ---------------------------------------------------------
# EKS Add-on: Pod Identity Agent
# ---------------------------------------------------------

resource "aws_eks_addon" "pod_identity_agent" {
  cluster_name  = aws_eks_cluster.this.name
  addon_name    = "eks-pod-identity-agent"
  addon_version = var.pod_identity_agent_addon_version

  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"

  tags = var.tags

  depends_on = [
    aws_eks_node_group.this
  ]
}


# ---------------------------------------------------------
# EKS Add-on: Amazon VPC CNI
# ---------------------------------------------------------

resource "aws_eks_addon" "vpc_cni" {
  cluster_name  = aws_eks_cluster.this.name
  addon_name    = "vpc-cni"
  addon_version = var.vpc_cni_addon_version

  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"

  pod_identity_association {
    role_arn        = var.vpc_cni_role_arn
    service_account = "aws-node"
  }

  tags = var.tags

  depends_on = [
    aws_eks_node_group.this,
    aws_eks_addon.pod_identity_agent
  ]
}


# ---------------------------------------------------------
# EKS Add-on: CoreDNS
# ---------------------------------------------------------

resource "aws_eks_addon" "coredns" {
  cluster_name  = aws_eks_cluster.this.name
  addon_name    = "coredns"
  addon_version = var.coredns_addon_version

  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"

  tags = var.tags

  depends_on = [
    aws_eks_node_group.this
  ]
}


# ---------------------------------------------------------
# EKS Add-on: kube-proxy
# ---------------------------------------------------------

resource "aws_eks_addon" "kube_proxy" {
  cluster_name  = aws_eks_cluster.this.name
  addon_name    = "kube-proxy"
  addon_version = var.kube_proxy_addon_version

  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"

  tags = var.tags

  depends_on = [
    aws_eks_node_group.this
  ]
}


# ---------------------------------------------------------
# EKS Add-on: Amazon EBS CSI Driver
# ---------------------------------------------------------

resource "aws_eks_addon" "ebs_csi" {
  cluster_name  = aws_eks_cluster.this.name
  addon_name    = "aws-ebs-csi-driver"
  addon_version = var.ebs_csi_addon_version

  resolve_conflicts_on_create = "OVERWRITE"
  resolve_conflicts_on_update = "OVERWRITE"

  pod_identity_association {
    role_arn        = var.ebs_csi_role_arn
    service_account = "ebs-csi-controller-sa"
  }

  tags = var.tags

  depends_on = [
    aws_eks_node_group.this,
    aws_eks_addon.pod_identity_agent
  ]
}


# ---------------------------------------------------------
# EKS Pod Identity: AWS Load Balancer Controller
# ---------------------------------------------------------

resource "aws_eks_pod_identity_association" "load_balancer_controller" {
  cluster_name    = aws_eks_cluster.this.name
  namespace       = "kube-system"
  service_account = "aws-load-balancer-controller"

  role_arn = var.load_balancer_controller_role_arn

  tags = var.tags

  depends_on = [
    aws_eks_node_group.this,
    aws_eks_addon.pod_identity_agent
  ]
}
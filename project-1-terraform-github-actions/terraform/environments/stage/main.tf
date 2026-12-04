
# ---------------------------------------------------------
# Shared Infrastructure and GitHub OIDC References
# ---------------------------------------------------------

locals {
  eks_cluster_name = data.terraform_remote_state.shared.outputs.eks_cluster_name

  stage_role_arn = data.terraform_remote_state.github_oidc.outputs.github_actions_role_arns["stage"]

  stage_role_name = data.terraform_remote_state.github_oidc.outputs.github_actions_role_names["stage"]

  stage_ecr_repository_url = data.terraform_remote_state.shared.outputs.ecr_repository_urls["stage"]

  stage_ecr_repository_name = split("/", local.stage_ecr_repository_url)[1]

  stage_ecr_repository_arn = "arn:aws:ecr:${var.aws_region}:${var.aws_account_id}:repository/${local.stage_ecr_repository_name}"

  stage_kubernetes_group = "stage-deployers"
}


# ---------------------------------------------------------
# EKS Cluster Data Source
# ---------------------------------------------------------

data "aws_eks_cluster" "shared" {
  name = local.eks_cluster_name
}


# ---------------------------------------------------------
# Kubernetes Provider
# ---------------------------------------------------------

provider "kubernetes" {
  host = data.aws_eks_cluster.shared.endpoint

  cluster_ca_certificate = base64decode(
    data.aws_eks_cluster.shared.certificate_authority[0].data
  )

  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "aws"

    args = [
      "eks",
      "get-token",
      "--cluster-name",
      local.eks_cluster_name,
      "--region",
      var.aws_region
    ]
  }
}


# ---------------------------------------------------------
# STAGE ECR Repository Permissions
# ---------------------------------------------------------

resource "aws_iam_role_policy" "stage_ecr_push" {
  name = "${var.project_name}-stage-ecr-push"
  role = local.stage_role_name

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Sid    = "ECRAuthorizationToken"
        Effect = "Allow"

        Action = [
          "ecr:GetAuthorizationToken"
        ]

        Resource = "*"
      },
      {
        Sid    = "STAGERepositoryPush"
        Effect = "Allow"

        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload",
          "ecr:PutImage"
        ]

        Resource = local.stage_ecr_repository_arn
      }
    ]
  })
}


# ---------------------------------------------------------
# EKS Access Entry - STAGE GitHub Actions Role
# ---------------------------------------------------------


# STAGE runtime access to shared RDS credentials and EKS metadata.
resource "aws_iam_role_policy" "stage_runtime_access" {
  name = "${var.project_name}-stage-runtime-access"
  role = local.stage_role_name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid      = "ReadSharedRDSMasterSecret"
        Effect   = "Allow"
        Action   = ["secretsmanager:GetSecretValue"]
        Resource = data.terraform_remote_state.shared.outputs.rds_secret_arn
      },
      {
        Sid      = "DescribeSharedEKSCluster"
        Effect   = "Allow"
        Action   = ["eks:DescribeCluster"]
        Resource = data.terraform_remote_state.shared.outputs.eks_cluster_arn
      },
      {
        Sid      = "DescribeSharedRDSInstance"
        Effect   = "Allow"
        Action   = ["rds:DescribeDBInstances"]
        Resource = "*"
      }
    ]
  })
}

resource "aws_eks_access_entry" "stage" {
  cluster_name      = local.eks_cluster_name
  principal_arn     = local.stage_role_arn
  type              = "STANDARD"
  kubernetes_groups = [local.stage_kubernetes_group]

  tags = var.common_tags
}


# ---------------------------------------------------------
# STAGE Kubernetes Namespace
# ---------------------------------------------------------

resource "kubernetes_namespace_v1" "stage" {
  metadata {
    name = "stage"

    labels = {
      environment = "stage"
      project     = var.project_name
      managed-by  = "terraform"
    }
  }
}


# ---------------------------------------------------------
# STAGE Namespace Role
# Namespace-scoped deployment permissions
# ---------------------------------------------------------

resource "kubernetes_role_v1" "stage_deployer" {
  metadata {
    name      = "stage-deployer"
    namespace = kubernetes_namespace_v1.stage.metadata[0].name
  }

  rule {
    api_groups = ["apps"]

    resources = [
      "deployments"
    ]

    verbs = [
      "get",
      "list",
      "watch",
      "create",
      "update",
      "patch",
      "delete"
    ]
  }

  rule {
    api_groups = ["apps"]

    resources = [
      "replicasets"
    ]

    verbs = [
      "get",
      "list",
      "watch"
    ]
  }

  rule {
    api_groups = [""]

    resources = [
      "pods",
      "services",
      "configmaps",
      "events",
      "secrets"
    ]

    verbs = [
      "get",
      "list",
      "watch",
      "create",
      "update",
      "patch",
      "delete"
    ]
  }

  rule {
    api_groups = [""]

    resources = [
      "pods/log"
    ]

    verbs = [
      "get"
    ]
  }

  rule {
    api_groups = ["networking.k8s.io"]

    resources = [
      "ingresses"
    ]

    verbs = [
      "get",
      "list",
      "watch",
      "create",
      "update",
      "patch",
      "delete"
    ]
  }
}


# ---------------------------------------------------------
# STAGE Namespace Role Binding
# ---------------------------------------------------------

resource "kubernetes_role_binding_v1" "stage_deployer" {
  metadata {
    name      = "stage-deployer-binding"
    namespace = kubernetes_namespace_v1.stage.metadata[0].name
  }

  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "Role"
    name      = kubernetes_role_v1.stage_deployer.metadata[0].name
  }

  subject {
    kind      = "Group"
    name      = local.stage_kubernetes_group
    api_group = "rbac.authorization.k8s.io"
  }

  depends_on = [
    aws_eks_access_entry.stage
  ]
}

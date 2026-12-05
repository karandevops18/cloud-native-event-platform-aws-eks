
locals {
  # Environment GitHub Actions roles whose inline permissions are provisioned by
  # the DEV, STAGE and PROD Terraform roots.
  github_environment_role_arns = [
    for environment in ["dev", "stage", "prod"] :
    "arn:aws:iam::${var.aws_account_id}:role/${var.project_name}-github-actions-${environment}"
  ]

  # Exact EKS service role ARNs managed by this policy
  eks_managed_role_arns = [
    "arn:aws:iam::${var.aws_account_id}:role/${var.project_name}-eks-cluster-role",
    "arn:aws:iam::${var.aws_account_id}:role/${var.project_name}-eks-node-role",
    "arn:aws:iam::${var.aws_account_id}:role/${var.project_name}-vpc-cni-pod-identity",
    "arn:aws:iam::${var.aws_account_id}:role/${var.project_name}-ebs-csi-pod-identity",
    "arn:aws:iam::${var.aws_account_id}:role/${var.project_name}-alb-controller-pod-identity",
    "arn:aws:iam::${var.aws_account_id}:role/aws-service-role/eks-nodegroup.amazonaws.com/AWSServiceRoleForAmazonEKSNodegroup"
  ]

  # Exact project-managed IAM role ARNs requiring read access
  eks_project_role_arns = [
    "arn:aws:iam::${var.aws_account_id}:role/${var.project_name}-eks-cluster-role",
    "arn:aws:iam::${var.aws_account_id}:role/${var.project_name}-eks-node-role",
    "arn:aws:iam::${var.aws_account_id}:role/${var.project_name}-vpc-cni-pod-identity",
    "arn:aws:iam::${var.aws_account_id}:role/${var.project_name}-ebs-csi-pod-identity",
    "arn:aws:iam::${var.aws_account_id}:role/${var.project_name}-alb-controller-pod-identity"
  ]

  # Only the ALB Controller customer-managed policy is managed here
  alb_controller_policy_arn = "arn:aws:iam::${var.aws_account_id}:policy/${var.project_name}-alb-controller-v3-6-3"

  # Approved policies attachable to EKS service roles
  approved_role_policy_arns = [
    "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy",
    "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy",
    "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPullOnly",
    "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy",
    "arn:aws:iam::aws:policy/AmazonEBSCSIDriverPolicyV2",
    "arn:aws:iam::${var.aws_account_id}:policy/${var.project_name}-alb-controller-v3-6-3"
  ]

  # Exact roles allowed for iam:PassRole
  eks_cluster_role_arn = "arn:aws:iam::${var.aws_account_id}:role/${var.project_name}-eks-cluster-role"
  eks_node_role_arn    = "arn:aws:iam::${var.aws_account_id}:role/${var.project_name}-eks-node-role"
  vpc_cni_role_arn     = "arn:aws:iam::${var.aws_account_id}:role/${var.project_name}-vpc-cni-pod-identity"
  ebs_csi_role_arn     = "arn:aws:iam::${var.aws_account_id}:role/${var.project_name}-ebs-csi-pod-identity"
  alb_role_arn         = "arn:aws:iam::${var.aws_account_id}:role/${var.project_name}-alb-controller-pod-identity"

  # Exact AWS service-linked role ARNs required by Amazon EKS
  eks_cluster_service_linked_role_arn = "arn:aws:iam::${var.aws_account_id}:role/aws-service-role/eks.amazonaws.com/AWSServiceRoleForAmazonEKS"

  eks_nodegroup_service_linked_role_arn = "arn:aws:iam::${var.aws_account_id}:role/aws-service-role/eks-nodegroup.amazonaws.com/AWSServiceRoleForAmazonEKSNodegroup"
}

data "aws_iam_policy_document" "iam_management" {

  # -------------------------------------------------------
  # EKS SERVICE-LINKED ROLE CREATION
  # -------------------------------------------------------

  statement {
    sid    = "CreateEKSServiceLinkedRoles"
    effect = "Allow"

    actions = [
      "iam:CreateServiceLinkedRole"
    ]

    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "iam:AWSServiceName"

      values = [
        "eks.amazonaws.com",
        "eks-nodegroup.amazonaws.com"
      ]
    }
  }

  # -------------------------------------------------------
  # EKS SERVICE-LINKED ROLE READ ACCESS
  # -------------------------------------------------------

  statement {
    sid    = "ReadEKSServiceLinkedRole"
    effect = "Allow"

    actions = [
      "iam:GetRole"
    ]

    resources = [
      local.eks_cluster_service_linked_role_arn,
      local.eks_nodegroup_service_linked_role_arn
    ]
  }

  # -------------------------------------------------------
  # PROJECT IAM ROLE READ ACCESS
  # -------------------------------------------------------

  statement {
    sid    = "ReadProjectIAMRoles"
    effect = "Allow"

    actions = [
      "iam:GetRole"
    ]

    resources = local.eks_project_role_arns
  }

  # -------------------------------------------------------
  # PROJECT IAM ROLE MANAGEMENT
  # -------------------------------------------------------

  statement {
    sid    = "ManageProjectIAMRoles"
    effect = "Allow"

    actions = [
      "iam:CreateRole",
      "iam:DeleteRole",
      "iam:UpdateRole",
      "iam:UpdateAssumeRolePolicy",
      "iam:TagRole",
      "iam:UntagRole",
      "iam:ListAttachedRolePolicies",
      "iam:ListRolePolicies",
      "iam:GetRolePolicy"
    ]

    resources = local.eks_managed_role_arns
  }

  # -------------------------------------------------------
  # ENVIRONMENT ROLE INLINE POLICIES
  # -------------------------------------------------------

  statement {
    sid    = "ManageEnvironmentRoleInlinePolicies"
    effect = "Allow"

    actions = [
      "iam:PutRolePolicy",
      "iam:DeleteRolePolicy",
      "iam:GetRolePolicy",
      "iam:ListRolePolicies"
    ]

    resources = local.github_environment_role_arns
  }

  # -------------------------------------------------------
  # ATTACH ONLY APPROVED POLICIES TO PROJECT ROLES
  # -------------------------------------------------------

  statement {
    sid    = "AttachApprovedPoliciesToProjectRoles"
    effect = "Allow"

    actions = [
      "iam:AttachRolePolicy",
      "iam:DetachRolePolicy"
    ]

    resources = local.eks_managed_role_arns

    condition {
      test     = "ArnEquals"
      variable = "iam:PolicyARN"
      values   = local.approved_role_policy_arns
    }
  }

  # -------------------------------------------------------
  # PROJECT MANAGED IAM POLICIES
  # -------------------------------------------------------

  statement {
    sid    = "ManageProjectIAMPolicies"
    effect = "Allow"

    actions = [
      "iam:CreatePolicy",
      "iam:DeletePolicy",
      "iam:GetPolicy",
      "iam:GetPolicyVersion",
      "iam:ListPolicyVersions",
      "iam:CreatePolicyVersion",
      "iam:DeletePolicyVersion",
      "iam:TagPolicy",
      "iam:UntagPolicy"
    ]

    resources = [
      local.alb_controller_policy_arn
    ]
  }

  # -------------------------------------------------------
  # GITHUB OIDC PROVIDER MANAGEMENT
  # -------------------------------------------------------

  # OIDC provider is bootstrapped locally.
  # No GitHub Actions permission is granted here.

  # -------------------------------------------------------
  # OIDC PROVIDER DISCOVERY
  # -------------------------------------------------------

  # OIDC provider discovery is not required by this policy.

  # -------------------------------------------------------
  # EKS CONTROL PLANE ROLE PASS
  # -------------------------------------------------------

  statement {
    sid    = "PassEKSClusterRole"
    effect = "Allow"

    actions = [
      "iam:PassRole"
    ]

    resources = [
      local.eks_cluster_role_arn
    ]

    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"

      values = [
        "eks.amazonaws.com"
      ]
    }
  }

  # -------------------------------------------------------
  # EKS NODE GROUP ROLE PASS
  # -------------------------------------------------------

  statement {
    sid    = "PassEKSNodeRole"
    effect = "Allow"

    actions = [
      "iam:PassRole"
    ]

    resources = [
      local.eks_node_role_arn
    ]

    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["eks.amazonaws.com"]
    }
  }

  # -------------------------------------------------------
  # EKS ADD-ON POD IDENTITY ROLE PASS
  # -------------------------------------------------------

  statement {
    sid    = "PassEKSAddonRoles"
    effect = "Allow"

    actions = [
      "iam:PassRole"
    ]

    resources = [
      local.vpc_cni_role_arn,
      local.ebs_csi_role_arn
    ]

    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["eks.amazonaws.com"]
    }
  }

  # -------------------------------------------------------
  # EKS POD IDENTITY ASSOCIATION ROLE PASS
  # -------------------------------------------------------

  statement {
    sid    = "PassEKSWorkloadIdentityRoles"
    effect = "Allow"

    actions = [
      "iam:PassRole"
    ]

    resources = [
      local.vpc_cni_role_arn,
      local.ebs_csi_role_arn,
      local.alb_role_arn
    ]

    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["pods.eks.amazonaws.com"]
    }
  }
}

resource "aws_iam_policy" "iam_management" {
  name        = "${var.project_name}-iam-management"
  description = "Restricted IAM management permissions for the Cloud Native Event Platform."

  policy = data.aws_iam_policy_document.iam_management.json

  tags = merge(var.tags, {
    Name      = "${var.project_name}-iam-management"
    ManagedBy = "Terraform"
  })
}

resource "aws_iam_role_policy_attachment" "infra_iam_management" {
  role       = aws_iam_role.github_actions["infra"].name
  policy_arn = aws_iam_policy.iam_management.arn
}

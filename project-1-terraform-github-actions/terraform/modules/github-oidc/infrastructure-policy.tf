
locals {
  eks_cluster_arn      = "arn:aws:eks:us-east-2:${var.aws_account_id}:cluster/cloud-native-event-eks"
  eks_nodegroup_arn    = "arn:aws:eks:us-east-2:${var.aws_account_id}:nodegroup/cloud-native-event-eks/*/*"
  eks_addon_arn        = "arn:aws:eks:us-east-2:${var.aws_account_id}:addon/cloud-native-event-eks/*/*"
  eks_pod_identity_arn = "arn:aws:eks:us-east-2:${var.aws_account_id}:podidentityassociation/cloud-native-event-eks/*"
  eks_access_entry_arn = "arn:aws:eks:us-east-2:${var.aws_account_id}:access-entry/cloud-native-event-eks/*"

  rds_instance_arn     = "arn:aws:rds:us-east-2:${var.aws_account_id}:db:cloud-native-event-platform-postgres"
  rds_subnet_group_arn = "arn:aws:rds:us-east-2:${var.aws_account_id}:subgrp:cloud-native-event-platform-db-subnets"

  # CloudWatch log group ARNs.
  # Base ARNs are used for tagging operations.
  # Wildcard ARNs are used for log group operations.
  eks_log_group_arn              = "arn:aws:logs:us-east-2:${var.aws_account_id}:log-group:/aws/eks/cloud-native-event-eks/cluster"
  eks_log_group_arn_with_streams = "${local.eks_log_group_arn}:*"

  rds_log_group_arn              = "arn:aws:logs:us-east-2:${var.aws_account_id}:log-group:/aws/rds/instance/cloud-native-event-platform-postgres/postgresql"
  rds_log_group_arn_with_streams = "${local.rds_log_group_arn}:*"

  ecr_repository_arns = [
    for repository in [
      "event-management-dev",
      "event-management-stage",
      "event-management-prod",
      "event-management-cfn-demo"
    ] :
    "arn:aws:ecr:us-east-2:${var.aws_account_id}:repository/${repository}"
  ]
}

data "aws_iam_policy_document" "network_management" {
  # EC2 DISCOVERY
  # -------------------------------------------------------

  statement {
    sid    = "InfrastructureDiscovery"
    effect = "Allow"

    actions = [
      "ec2:DescribeAddresses",
      "ec2:DescribeAddressesAttribute",
      "ec2:DescribeAvailabilityZones",
      "ec2:DescribeImages",
      "ec2:DescribeInstances",
      "ec2:DescribeInternetGateways",
      "ec2:DescribeLaunchTemplateVersions",
      "ec2:DescribeLaunchTemplates",
      "ec2:DescribeNatGateways",
      "ec2:DescribeNetworkInterfaces",
      "ec2:DescribeRouteTables",
      "ec2:DescribeSecurityGroups",
      "ec2:DescribeSubnets",
      "ec2:DescribeTags",
      "ec2:DescribeVpcAttribute",
      "ec2:DescribeVpcEndpoints",
      "ec2:DescribeVpcs",
      "ec2:DescribeVolumes"
    ]

    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }

  # -------------------------------------------------------
  # EC2 NETWORK AND LAUNCH TEMPLATE MANAGEMENT
  # Resource-level support varies by EC2 API.
  # -------------------------------------------------------

  statement {
    sid    = "ManageProjectNetworkAndLaunchTemplates"
    effect = "Allow"

    actions = [
      "ec2:AllocateAddress",
      "ec2:AssociateAddress",
      "ec2:AssociateRouteTable",
      "ec2:AttachInternetGateway",
      "ec2:AuthorizeSecurityGroupEgress",
      "ec2:AuthorizeSecurityGroupIngress",
      "ec2:CreateInternetGateway",
      "ec2:CreateLaunchTemplate",
      "ec2:CreateLaunchTemplateVersion",
      "ec2:CreateNatGateway",
      "ec2:CreateRoute",
      "ec2:CreateRouteTable",
      "ec2:CreateSecurityGroup",
      "ec2:CreateSubnet",
      "ec2:CreateVpc",
      "ec2:CreateVpcEndpoint",
      "ec2:DeleteInternetGateway",
      "ec2:DeleteLaunchTemplate",
      "ec2:DeleteLaunchTemplateVersions",
      "ec2:DeleteNatGateway",
      "ec2:DeleteRoute",
      "ec2:DeleteRouteTable",
      "ec2:DeleteSecurityGroup",
      "ec2:DeleteSubnet",
      "ec2:DeleteVpc",
      "ec2:DeleteVpcEndpoints",
      "ec2:DetachInternetGateway",
      "ec2:DisassociateAddress",
      "ec2:DisassociateRouteTable",
      "ec2:ModifyLaunchTemplate",
      "ec2:ModifySubnetAttribute",
      "ec2:ModifyVpcAttribute",
      "ec2:ModifyVpcEndpoint",
      "ec2:ReleaseAddress",
      "ec2:ReplaceRoute",
      "ec2:RevokeSecurityGroupEgress",
      "ec2:RevokeSecurityGroupIngress",
      "ec2:RunInstances"
    ]

    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }

  # -------------------------------------------------------
  # EC2 TAGGING DURING APPROVED RESOURCE CREATION
  # -------------------------------------------------------

  statement {
    sid    = "TagProjectResourcesDuringCreation"
    effect = "Allow"

    actions = [
      "ec2:CreateTags"
    ]

    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "ec2:CreateAction"

      values = [
        "AllocateAddress",
        "CreateInternetGateway",
        "CreateLaunchTemplate",
        "CreateNatGateway",
        "CreateRouteTable",
        "CreateSecurityGroup",
        "CreateSubnet",
        "CreateVpc",
        "CreateVpcEndpoint",
        "RunInstances"
      ]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/Project"
      values   = ["cloud-native-event-platform"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }

  # -------------------------------------------------------
  # EC2 TAGGING ON EXISTING PROJECT RESOURCES
  # Project ownership tag cannot be changed by this statement.
  # -------------------------------------------------------

  statement {
    sid    = "TagExistingProjectResources"
    effect = "Allow"

    actions = [
      "ec2:CreateTags"
    ]

    resources = [
      "arn:aws:ec2:us-east-2:${var.aws_account_id}:*/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Project"
      values   = ["cloud-native-event-platform"]
    }

    condition {
      test     = "Null"
      variable = "aws:TagKeys"
      values   = ["false"]
    }

    condition {
      test     = "ForAllValues:StringNotEquals"
      variable = "aws:TagKeys"
      values   = ["Project"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }

  # Permit the Project tag only when its value remains unchanged.
  # This supports Terraform tag reconciliation without allowing
  # the resource to be reassigned to another project.

  statement {
    sid    = "PreserveProjectOwnershipTag"
    effect = "Allow"

    actions = [
      "ec2:CreateTags"
    ]

    resources = [
      "arn:aws:ec2:us-east-2:${var.aws_account_id}:*/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Project"
      values   = ["cloud-native-event-platform"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:RequestTag/Project"
      values   = ["cloud-native-event-platform"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }

  # Allow deletion of ordinary tags from project resources.
  # The Project ownership tag is explicitly excluded.

  statement {
    sid    = "DeleteNonOwnershipTagsFromProjectResources"
    effect = "Allow"

    actions = [
      "ec2:DeleteTags"
    ]

    resources = [
      "arn:aws:ec2:us-east-2:${var.aws_account_id}:*/*"
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:ResourceTag/Project"
      values   = ["cloud-native-event-platform"]
    }

    condition {
      test     = "Null"
      variable = "aws:TagKeys"
      values   = ["false"]
    }

    condition {
      test     = "ForAllValues:StringNotEquals"
      variable = "aws:TagKeys"
      values   = ["Project"]
    }

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }
}

resource "aws_iam_policy" "network_management" {
  name        = "${var.project_name}-network-management"
  description = "Network and EC2 resource management for the Cloud Native Event Platform in us-east-2."

  policy = data.aws_iam_policy_document.network_management.json

  tags = merge(var.tags, {
    Name      = "${var.project_name}-network-management"
    ManagedBy = "Terraform"
  })
}

resource "aws_iam_role_policy_attachment" "infra_network_management" {
  role       = aws_iam_role.github_actions["infra"].name
  policy_arn = aws_iam_policy.network_management.arn
}

data "aws_iam_policy_document" "eks_management" {
  # EKS CLUSTER
  # -------------------------------------------------------

  statement {
    sid    = "CreateProjectEKSCluster"
    effect = "Allow"

    actions = [
      "eks:CreateCluster"
    ]

    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }

  statement {
    sid    = "ManageProjectEKSCluster"
    effect = "Allow"

    actions = [
      "eks:DeleteCluster",
      "eks:DescribeCluster",
      "eks:DescribeUpdate",
      "eks:UpdateClusterConfig",
      "eks:UpdateClusterVersion",
      "eks:TagResource",
      "eks:UntagResource"
    ]

    resources = [
      local.eks_cluster_arn
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }

  # -------------------------------------------------------
  # EKS NODE GROUPS
  # Creation is authorized against the parent cluster.
  # -------------------------------------------------------

  statement {
    sid    = "CreateProjectEKSNodeGroups"
    effect = "Allow"

    actions = [
      "eks:CreateNodegroup"
    ]

    resources = [
      local.eks_cluster_arn
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }

  # -------------------------------------------------------
  # PASS EKS NODE ROLE TO EKS
  # -------------------------------------------------------

  statement {
    sid    = "PassProjectEKSNodeRole"
    effect = "Allow"

    actions = [
      "iam:PassRole"
    ]

    resources = [
      "arn:aws:iam::637131561898:role/cloud-native-event-platform-eks-node-role"
    ]

    condition {
      test     = "StringEquals"
      variable = "iam:PassedToService"
      values   = ["eks.amazonaws.com"]
    }
  }

  statement {
    sid    = "ManageProjectEKSNodeGroups"
    effect = "Allow"

    actions = [
      "eks:DeleteNodegroup",
      "eks:DescribeNodegroup",
      "eks:UpdateNodegroupConfig",
      "eks:UpdateNodegroupVersion",
      "eks:TagResource",
      "eks:UntagResource"
    ]

    resources = [
      local.eks_nodegroup_arn
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }

  # -------------------------------------------------------
  # EKS ADD-ONS
  # -------------------------------------------------------

  statement {
    sid    = "CreateProjectEKSAddons"
    effect = "Allow"

    actions = [
      "eks:CreateAddon"
    ]

    resources = [
      local.eks_cluster_arn
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }

  statement {
    sid    = "ManageProjectEKSAddons"
    effect = "Allow"

    actions = [
      "eks:DeleteAddon",
      "eks:DescribeAddon",
      "eks:UpdateAddon",
      "eks:TagResource",
      "eks:UntagResource"
    ]

    resources = [
      local.eks_addon_arn
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }

  # -------------------------------------------------------
  # EKS ACCESS ENTRIES FOR DEV / STAGE / PROD DEPLOYER ROLES
  # -------------------------------------------------------

  statement {
    sid    = "CreateProjectEnvironmentAccessEntries"
    effect = "Allow"

    actions = [
      "eks:CreateAccessEntry"
    ]

    resources = [
      local.eks_cluster_arn
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }

  statement {
    sid    = "ManageProjectEnvironmentAccessEntries"
    effect = "Allow"

    actions = [
      "eks:DeleteAccessEntry",
      "eks:DescribeAccessEntry",
      "eks:UpdateAccessEntry",
      "eks:TagResource",
      "eks:UntagResource"
    ]

    resources = [
      local.eks_access_entry_arn
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }

  statement {
    sid    = "ListProjectEnvironmentAccessEntries"
    effect = "Allow"

    actions = [
      "eks:ListAccessEntries"
    ]

    resources = [
      local.eks_cluster_arn
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }

  # -------------------------------------------------------
  # EKS POD IDENTITY ASSOCIATIONS
  # -------------------------------------------------------

  statement {
    sid    = "CreateProjectPodIdentityAssociations"
    effect = "Allow"

    actions = [
      "eks:CreatePodIdentityAssociation"
    ]

    resources = [
      local.eks_cluster_arn
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }

  statement {
    sid    = "ManageProjectPodIdentityAssociations"
    effect = "Allow"

    actions = [
      "eks:DeletePodIdentityAssociation",
      "eks:DescribePodIdentityAssociation",
      "eks:TagResource",
      "eks:UntagResource"
    ]

    resources = [
      local.eks_pod_identity_arn,
      local.eks_access_entry_arn
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }

  # -------------------------------------------------------
  # EKS DISCOVERY
  # -------------------------------------------------------

  statement {
    sid    = "DiscoverEKSResources"
    effect = "Allow"

    actions = [
      "eks:DescribeAddonVersions",
      "eks:ListAddons",
      "eks:ListClusters",
      "eks:ListNodegroups",
      "eks:ListPodIdentityAssociations"
    ]

    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }

  # -------------------------------------------------------
  # EKS RESOURCE TAG DISCOVERY
  # -------------------------------------------------------

  statement {
    sid    = "ListTagsForProjectEKSResources"
    effect = "Allow"

    actions = [
      "eks:ListTagsForResource"
    ]

    resources = [
      local.eks_cluster_arn,
      local.eks_nodegroup_arn,
      local.eks_addon_arn,
      local.eks_pod_identity_arn
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }
}

resource "aws_iam_policy" "eks_management" {
  name        = "${var.project_name}-eks-management"
  description = "Amazon EKS cluster, node group, add-on and Pod Identity management for the Cloud Native Event Platform in us-east-2."

  policy = data.aws_iam_policy_document.eks_management.json

  tags = merge(var.tags, {
    Name      = "${var.project_name}-eks-management"
    ManagedBy = "Terraform"
  })
}

resource "aws_iam_role_policy_attachment" "infra_eks_management" {
  role       = aws_iam_role.github_actions["infra"].name
  policy_arn = aws_iam_policy.eks_management.arn
}

data "aws_iam_policy_document" "data_services_management" {
  # RDS INSTANCE
  # -------------------------------------------------------

  statement {
    sid    = "ManageProjectRDSInstance"
    effect = "Allow"

    actions = [
      "rds:AddTagsToResource",
      "rds:CreateDBInstance",
      "rds:DeleteDBInstance",
      "rds:ModifyDBInstance",
      "rds:RemoveTagsFromResource"
    ]

    resources = [
      local.rds_instance_arn,
      local.rds_subnet_group_arn
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }

  # -------------------------------------------------------
  # RDS SUBNET GROUP
  # -------------------------------------------------------

  statement {
    sid    = "ManageProjectRDSSubnetGroup"
    effect = "Allow"

    actions = [
      "rds:AddTagsToResource",
      "rds:CreateDBSubnetGroup",
      "rds:DeleteDBSubnetGroup",
      "rds:ModifyDBSubnetGroup",
      "rds:RemoveTagsFromResource"
    ]

    resources = [
      local.rds_subnet_group_arn
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }

  # -------------------------------------------------------
  # RDS MANAGED MASTER PASSWORD - SECRETS MANAGER
  # Required when ManageMasterUserPassword is enabled.
  # -------------------------------------------------------

  statement {
    sid    = "CreateRDSManagedMasterSecret"
    effect = "Allow"

    actions = [
      "secretsmanager:CreateSecret"
    ]

    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }

  statement {
    sid    = "TagRDSManagedMasterSecret"
    effect = "Allow"

    actions = [
      "secretsmanager:TagResource"
    ]

    resources = [
      "arn:aws:secretsmanager:us-east-2:${var.aws_account_id}:secret:rds!db-*"
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }

  statement {
    sid    = "DescribeSecretsManagerEncryptionKey"
    effect = "Allow"

    actions = [
      "kms:DescribeKey"
    ]

    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }

  # -------------------------------------------------------
  # RDS DISCOVERY
  # -------------------------------------------------------

  statement {
    sid    = "DiscoverProjectRDSResources"
    effect = "Allow"

    actions = [
      "rds:DescribeDBEngineVersions",
      "rds:DescribeDBInstances",
      "rds:DescribeDBSubnetGroups",
      "rds:ListTagsForResource"
    ]

    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }

  # -------------------------------------------------------
  # ECR REPOSITORIES
  # -------------------------------------------------------

  statement {
    sid    = "ManageProjectECRRepositories"
    effect = "Allow"

    actions = [
      "ecr:CreateRepository",
      "ecr:DeleteLifecyclePolicy",
      "ecr:DeleteRepository",
      "ecr:PutLifecyclePolicy",
      "ecr:TagResource",
      "ecr:UntagResource"
    ]

    resources = local.ecr_repository_arns

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }

  statement {
    sid    = "DiscoverProjectECRRepositories"
    effect = "Allow"

    actions = [
      "ecr:DescribeRepositories",
      "ecr:GetLifecyclePolicy",
      "ecr:ListTagsForResource"
    ]

    resources = local.ecr_repository_arns

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }

  # -------------------------------------------------------
  # CLOUDWATCH LOG GROUP MANAGEMENT
  # -------------------------------------------------------

  statement {
    sid    = "ManageProjectCloudWatchLogGroups"
    effect = "Allow"

    actions = [
      "logs:CreateLogGroup",
      "logs:DeleteLogGroup",
      "logs:DeleteRetentionPolicy",
      "logs:PutRetentionPolicy"
    ]

    resources = [
      local.eks_log_group_arn_with_streams,
      local.rds_log_group_arn_with_streams
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }

  # -------------------------------------------------------
  # CLOUDWATCH LOG GROUP TAGGING
  # -------------------------------------------------------

  statement {
    sid    = "TagProjectCloudWatchLogGroups"
    effect = "Allow"

    actions = [
      "logs:TagResource",
      "logs:UntagResource"
    ]

    resources = [
      local.eks_log_group_arn,
      local.eks_log_group_arn_with_streams,
      local.rds_log_group_arn,
      local.rds_log_group_arn_with_streams
    ]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }

  statement {
    sid    = "DiscoverProjectCloudWatchLogGroups"
    effect = "Allow"

    actions = [
      "logs:DescribeLogGroups",
      "logs:ListTagsForResource"
    ]

    resources = ["*"]

    condition {
      test     = "StringEquals"
      variable = "aws:RequestedRegion"
      values   = ["us-east-2"]
    }
  }
}

resource "aws_iam_policy" "data_services_management" {
  name        = "${var.project_name}-data-services-management"
  description = "RDS, ECR and CloudWatch Logs management for the Cloud Native Event Platform in us-east-2."

  policy = data.aws_iam_policy_document.data_services_management.json

  tags = merge(var.tags, {
    Name      = "${var.project_name}-data-services-management"
    ManagedBy = "Terraform"
  })
}

resource "aws_iam_role_policy_attachment" "infra_data_services_management" {
  role       = aws_iam_role.github_actions["infra"].name
  policy_arn = aws_iam_policy.data_services_management.arn
}

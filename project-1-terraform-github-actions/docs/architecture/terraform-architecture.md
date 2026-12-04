# Terraform Implementation – Cloud Native Event Management Platform

## 1. Overview

This document describes the Terraform implementation for **Project 1 – Terraform and GitHub Actions** of the Cloud Native Event Management Platform.

The objective is to provision and manage the AWS infrastructure using reusable Terraform modules, environment-independent configurations, remote state management, and GitHub Actions-based CI/CD.

**AWS Region:** `us-east-2`  
**Terraform Version:** `1.17.2`  
**AWS Provider Version:** `6.74.0`

## 2. Implementation Scope

Terraform is responsible for provisioning and managing:

- AWS VPC and networking components
- Internet Gateway and NAT Gateway
- Public, private application, and database subnets
- Amazon EKS cluster
- EKS managed node group
- EKS IAM roles and Pod Identity associations
- Amazon RDS for PostgreSQL
- Amazon ECR repositories
- Supporting IAM roles and policies

The CloudFormation and CodePipeline implementation is maintained separately under Project 2. Both implementations must not manage the same AWS resources.

## 3. Repository Structure

```text
project-1-terraform-github-actions/
│
├── README.md
│
├── docs/
│   ├── architecture/
│   │   ├── terraform-implementation.md
│   │   └── github-actions-oidc.md
│   │
│   └── practicals/
│       ├── 01-terraform-bootstrap-and-state.md
│       ├── 02-github-oidc-implementation.md
│       └── 03-shared-infrastructure-deployment.md
│
└── terraform/
    ├── bootstrap/
    │
    ├── environments/
    │   ├── github-oidc/
    │   ├── shared/
    │   ├── dev/
    │   ├── stage/
    │   └── prod/
    │
    └── modules/
        ├── ecr/
        ├── eks/
        ├── github-oidc/
        ├── iam/
        ├── network/
        └── rds/
```

## 4. Terraform Root Configurations

### 4.1 Bootstrap

Location: `terraform/bootstrap/`

Responsible for preparing the Terraform remote-state foundation.

The S3 bucket used for remote state:

`cloud-native-event-platform-tfstate-637131561898-us-east-2`

### 4.2 GitHub OIDC Environment

Location: `terraform/environments/github-oidc/`

Responsible for configuring GitHub Actions authentication with AWS using OpenID Connect.

It manages the identity integration and deployment roles for the required GitHub environments.

### 4.3 Shared Infrastructure Environment

Location: `terraform/environments/shared/`

This is the primary infrastructure deployment root.

It combines reusable modules to provision shared AWS infrastructure, including networking, EKS, RDS, ECR, and supporting IAM resources.

### 4.4 Future Environment Configurations

The following directories are reserved for future environment-specific configurations:

- `terraform/environments/dev/`
- `terraform/environments/stage/`
- `terraform/environments/prod/`

The current implementation uses a shared EKS cluster and shared infrastructure. These directories must not independently create duplicate shared resources.

## 5. Reusable Terraform Modules

| Module | Responsibility |
|---|---|
| `network` | VPC, subnets, routing, IGW, NAT Gateway |
| `eks` | EKS cluster, managed node group, add-ons |
| `iam` | EKS roles, node roles, runtime policies and Pod Identity roles |
| `rds` | PostgreSQL database infrastructure |
| `ecr` | Container image repositories and lifecycle policies |
| `github-oidc` | GitHub OIDC provider and IAM role integration |

Each module is designed to separate resource definitions from environment-level configuration.

## 6. AWS Infrastructure Design

### 6.1 Networking

- VPC CIDR: `10.20.0.0/16`
- Two Availability Zones
- Two public subnets
- Two private application subnets
- Two private database subnets
- One Internet Gateway
- One NAT Gateway with an Elastic IP
- Private application subnets use the NAT Gateway for outbound connectivity.

### 6.2 Amazon EKS

The planned EKS configuration includes:

| Configuration | Value |
|---|---|
| Kubernetes version | `1.37` |
| Endpoint access | Public and private |
| Node management | Managed node group |
| Instance type | `t3.medium` |
| Minimum nodes | 2 |
| Desired nodes | 2 |
| Maximum nodes | 3 |
| Operating system | Ubuntu 24.04 |
| Architecture | AMD64 |
| Root volume | 30 GiB gp3 |
| Encryption | Enabled |

Public Kubernetes API access is restricted through an operator IP allowlist.

### 6.3 EKS Add-ons

The planned add-ons are:

- Amazon VPC CNI
- CoreDNS
- kube-proxy
- Amazon EBS CSI Driver
- EKS Pod Identity Agent

AWS Load Balancer Controller will be installed separately using Helm and authenticated through EKS Pod Identity.

### 6.4 Amazon RDS

| Configuration | Value |
|---|---|
| Engine | PostgreSQL |
| Engine version | `17.12` |
| Instance class | `db.t4g.micro` |
| Storage | 20 GiB gp3 |
| Availability | Single-AZ |
| Network | Private subnets |
| Backup retention | 1 day |
| Credentials | Managed by RDS |

The database is intended to be shared by DEV, STAGE, and PROD application environments, with logical separation.

### 6.5 Amazon ECR

Four repositories are planned:

- `event-management-dev`
- `event-management-stage`
- `event-management-prod`
- `event-management-cfn-demo`

Image configuration includes immutable tags, image scanning on push, encryption, and lifecycle policies.

## 7. Terraform Dependency Flow

The intended shared infrastructure dependency sequence is:

```text
Network Module
      |
      v
IAM Module
      |
      v
EKS Module
      |
      v
RDS Module

ECR Module
(Independent)
```

The shared root configuration wires module outputs and inputs together.

Terraform automatically determines resource dependencies from references between resources and modules.

## 8. Remote State Management

Terraform state is stored remotely in Amazon S3.

State configuration is separated by root:

| Root | State key |
|---|---|
| GitHub OIDC | `cloud-native-event-platform/github-oidc/terraform.tfstate` |
| Shared | `cloud-native-event-platform/shared/terraform.tfstate` |

The remote state bucket is retained even when temporary infrastructure is destroyed.

State files and Terraform plan files must never be committed to GitHub.

## 9. GitHub Actions Integration

GitHub Actions is used for Terraform automation.

The CI workflow performs:

1. Terraform formatting checks
2. Terraform initialization
3. Terraform validation
4. Validation across configured Terraform roots

AWS authentication uses GitHub Actions OIDC rather than long-lived IAM access keys.

The deployment workflow must use the appropriate GitHub environment and IAM role.

## 10. Security Controls

The implementation incorporates the following controls:

- GitHub Actions OIDC authentication
- Least-privilege IAM roles
- Restricted EKS public API access
- Private application and database subnets
- Encrypted EKS node volumes
- Encrypted RDS storage
- ECR image scanning
- Immutable ECR tags
- RDS-managed master credentials
- Kubernetes Pod Identity for supported workloads
- Separate Terraform state keys for independent roots

## 11. Cost Management

The infrastructure is designed for temporary hands-on deployment and testing.

Important cost considerations:

- NAT Gateway charges apply while it exists.
- EKS cluster charges continue while the cluster exists.
- EC2 managed worker nodes incur compute charges.
- RDS incurs instance and storage charges.
- EBS volumes and ECR storage may continue to incur charges.

The infrastructure should be destroyed after the practical session.

The remote-state bucket, OIDC foundation, IAM roles, and AWS Budget are intended to remain available.

## 12. Deployment Lifecycle

The implementation follows this sequence:

1. Complete Terraform module development.
2. Validate formatting and syntax.
3. Initialize Terraform roots.
4. Configure remote state.
5. Verify GitHub OIDC authentication.
6. Review Terraform execution plans.
7. Deploy shared infrastructure after approval.
8. Validate AWS resources.
9. Perform application and integration testing.
10. Destroy temporary infrastructure.
11. Verify that persistent foundation resources remain intact.

## 13. Current Implementation Status

| Component | Status |
|---|---|
| Terraform repository structure | Created |
| Terraform modules | Created |
| Terraform formatting | Validated |
| Terraform module validation | Passed |
| Remote state foundation | Configured |
| GitHub OIDC foundation | Implemented and tested |
| GitHub Actions Terraform CI | Created and validated |
| Shared infrastructure plan | Generated |
| Shared AWS infrastructure | Not yet deployed |
| End-to-end application testing | Pending |

## 14. Important Implementation Rules

- Terraform is the owner of the shared AWS infrastructure.
- Project 2 must not manage Terraform-owned resources.
- GitHub Actions must authenticate using OIDC.
- Do not commit `.tfstate`, `.tfplan`, or secret files.
- Review every Terraform plan before applying.
- Delete ECR images before destroying repositories because `force_delete` is disabled.
- Destroy temporary infrastructure after testing.
- Preserve the remote-state foundation and OIDC resources.

---

**Document scope:** Project 1 – Terraform and GitHub Actions  
**AWS Region:** `us-east-2`  
**Last updated:** December 2026

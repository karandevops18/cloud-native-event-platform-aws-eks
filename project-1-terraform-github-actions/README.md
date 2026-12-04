# Project 1 – AWS Infrastructure Automation using Terraform & GitHub Actions

A hands-on AWS infrastructure automation project demonstrating Infrastructure as Code (IaC), Amazon EKS, secure CI/CD automation, and cloud infrastructure management using Terraform and GitHub Actions.

This project is part of the **Cloud Native Event Management Platform** and focuses on building a reusable, secure, and cost-conscious AWS infrastructure foundation.

---

## 1. Project Overview

Project 1 implements the AWS infrastructure required to host the Cloud Native Event Management Platform.

Infrastructure provisioning is performed using Terraform, while GitHub Actions automates Terraform formatting, validation, and AWS authentication through OpenID Connect (OIDC).

The implementation follows a shared infrastructure architecture to reduce resource duplication and control practical learning costs.

### Key Objectives

- Provision AWS infrastructure using reusable Terraform modules.
- Build a VPC with public and private networking.
- Deploy a shared Amazon EKS cluster.
- Configure EKS managed node groups.
- Provision Amazon RDS PostgreSQL.
- Create environment-specific Amazon ECR repositories.
- Implement secure GitHub Actions authentication using OIDC.
- Automate Terraform validation through CI workflows.
- Implement environment-aware infrastructure deployment controls.
- Document deployment, validation, troubleshooting, and cleanup.

---

## 2. Technology Stack

| Category | Technology |
|---|---|
| Cloud Provider | AWS |
| Region | us-east-2 (US East – Ohio) |
| Infrastructure as Code | Terraform |
| Terraform Backend | Amazon S3 |
| Container Orchestration | Amazon EKS |
| Container Registry | Amazon ECR |
| Database | Amazon RDS – PostgreSQL |
| Networking | Amazon VPC |
| Identity and Access Management | AWS IAM |
| CI/CD | GitHub Actions |
| Authentication | GitHub Actions OIDC |
| Version Control | Git and GitHub |
| Operating System | Ubuntu 24.04 LTS for EKS worker nodes |

---

## 3. AWS Architecture Overview

The initial implementation uses shared AWS infrastructure.

### Shared Infrastructure

The following resources are provisioned through the shared Terraform environment:

- Amazon VPC.
- Public and private application subnets.
- Private database subnets.
- Internet Gateway.
- NAT Gateway.
- Route Tables.
- Security Groups.
- Amazon EKS cluster.
- EKS managed node group.
- Amazon RDS PostgreSQL.
- Amazon ECR repositories.
- Common IAM roles and policies.

### Application Environments

DEV, STAGE, and PROD will operate as separate Kubernetes namespaces within the shared EKS cluster.

| Environment | Namespace | ECR Repository |
|---|---|---|
| Development | `dev` | `event-management-dev` |
| Staging | `stage` | `event-management-stage` |
| Production | `prod` | `event-management-prod` |

A separate ECR repository, `event-management-cfn-demo`, is reserved for Project 2.

The initial infrastructure shares the EKS control plane, worker nodes, VPC, RDS instance, and ingress architecture.

---

## 4. Terraform Architecture

Terraform code is organized into reusable modules and separate root configurations.

### Directory Structure

```text
project-1-terraform-github-actions/
│
├── docs/
│   ├── architecture/
│   └── practicals/
│
└── terraform/
    │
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

### Terraform Modules

| Module | Responsibility |
|---|---|
| `network` | VPC, subnets, Internet Gateway, NAT Gateway, routes and networking |
| `eks` | EKS cluster, managed node groups and cluster add-ons |
| `ecr` | Container repositories, image scanning, tag immutability and lifecycle policies |
| `rds` | PostgreSQL database infrastructure |
| `iam` | EKS roles, node roles, workload identity and IAM policies |
| `github-oidc` | GitHub OIDC provider integration, trust policies and GitHub Actions IAM roles |

### Terraform Root Configurations

| Directory | Responsibility |
|---|---|
| `bootstrap` | Initial Terraform remote-state infrastructure |
| `environments/github-oidc` | GitHub Actions OIDC foundation |
| `environments/shared` | Shared AWS infrastructure |
| `environments/dev` | Reserved for future DEV-specific Terraform resources |
| `environments/stage` | Reserved for future STAGE-specific Terraform resources |
| `environments/prod` | Reserved for future PROD-specific Terraform resources |

The initial implementation uses the shared root for common AWS infrastructure. Empty environment roots are reserved for future requirements and will not duplicate shared resources.

---

## 5. AWS Networking Design

The VPC uses the following planned configuration:

| Component | Configuration |
|---|---|
| VPC CIDR | `10.20.0.0/16` |
| Availability Zones | 2 |
| Public Subnets | 2 |
| Private Application Subnets | 2 |
| Private Database Subnets | 2 |
| Internet Gateway | 1 |
| NAT Gateway | 1 |
| DNS Support | Enabled |
| DNS Hostnames | Enabled |

### Subnet Allocation

| Subnet | CIDR | Purpose |
|---|---|---|
| Public-A | `10.20.0.0/24` | Internet-facing resources and NAT |
| Public-B | `10.20.1.0/24` | Internet-facing resources |
| Private-App-A | `10.20.16.0/20` | EKS worker and pod networking |
| Private-App-B | `10.20.32.0/20` | EKS worker and pod networking |
| Private-DB-A | `10.20.48.0/24` | Database subnet group |
| Private-DB-B | `10.20.49.0/24` | Database subnet group |

A single NAT Gateway is used for private application subnet outbound connectivity to reduce infrastructure costs.

This is a cost-conscious design for temporary practical environments, not a highly available production NAT architecture.

---

## 6. Amazon EKS Configuration

The project uses one shared Amazon EKS cluster.

| Setting | Configuration |
|---|---|
| Kubernetes Version | 1.37 |
| AWS Region | us-east-2 |
| API Endpoint | Public and Private |
| Public API Access | Restricted to authorized IP CIDR |
| Private API Access | Enabled |
| Worker Management | Managed Node Group |
| Operating System | Ubuntu 24.04 LTS |
| Architecture | AMD64 |
| Instance Type | t3.medium |
| Minimum Nodes | 2 |
| Desired Nodes | 2 |
| Maximum Nodes | 3 |
| Root Volume | 30 GiB gp3 |
| Volume Encryption | Enabled |

### EKS Add-ons

The implementation includes:

- Amazon VPC CNI.
- CoreDNS.
- kube-proxy.
- Amazon EBS CSI Driver.
- Amazon EKS Pod Identity Agent.

AWS Load Balancer Controller will provide Kubernetes ingress integration with AWS Application Load Balancers.

Workload IAM permissions will use the configured Pod Identity approach.

---

## 7. Amazon RDS PostgreSQL

A shared PostgreSQL database instance will support the application environments.

| Setting | Configuration |
|---|---|
| Engine | PostgreSQL |
| Engine Version | 17.12 |
| Instance Class | db.t4g.micro |
| Storage | 20 GiB gp3 |
| Deployment | Single-AZ |
| Public Accessibility | Disabled |
| Storage Encryption | Enabled |
| Backup Retention | 1 day |
| Deletion Protection | Disabled for temporary practical infrastructure |

DEV, STAGE, and PROD will use separate logical databases and environment-specific credentials.

Database credentials must not be hardcoded in Terraform source files, application manifests, or GitHub repositories.

---

## 8. Amazon ECR

Four repositories are planned:

| Repository | Purpose |
|---|---|
| `event-management-dev` | DEV application images |
| `event-management-stage` | STAGE application images |
| `event-management-prod` | PROD application images |
| `event-management-cfn-demo` | Project 2 demonstration images |

### Repository Security

- Image scanning on push.
- Immutable image tags.
- Encryption at rest.
- Lifecycle policies.
- Retention of recent tagged images.
- Cleanup of untagged images.

The ECR repositories are configured to prevent forced deletion. Images must be removed before destroying repositories.

---

## 9. Terraform Remote State Management

Terraform state is stored remotely in Amazon S3.

### Backend Configuration

- Dedicated S3 bucket.
- S3 bucket versioning.
- Encryption.
- Public access blocking.
- TLS-only access.
- Native S3 state locking using Terraform's `use_lockfile` capability.
- Separate state keys for independent Terraform roots.

### State Ownership

| Terraform Root | State Ownership |
|---|---|
| Bootstrap | Remote state infrastructure |
| GitHub OIDC | OIDC provider and GitHub Actions IAM foundation |
| Shared | VPC, EKS, RDS, ECR and shared infrastructure |

Shared AWS resources must have one Terraform state owner.

The DEV, STAGE, and PROD directories are reserved for future environment-specific infrastructure rather than duplicating the shared resources.

---

## 10. GitHub Actions CI/CD

The project uses GitHub Actions for Terraform automation.

### Current Workflows

| Workflow | Purpose |
|---|---|
| `terraform-ci.yml` | Terraform formatting and validation |
| `aws-oidc-test.yml` | AWS authentication verification through OIDC |

### Terraform CI Workflow

The Terraform CI workflow performs:

1. Terraform formatting checks.
2. Terraform initialization without a remote backend.
3. Terraform validation.
4. Validation of bootstrap, environment, and module configurations.

The validation matrix includes the following nine Terraform roots:

- Bootstrap.
- GitHub OIDC environment.
- Shared infrastructure.
- Network module.
- IAM module.
- EKS module.
- RDS module.
- ECR module.
- GitHub OIDC module.

### AWS OIDC Authentication Workflow

GitHub Actions authenticates to AWS using an IAM role through OpenID Connect.

The workflow:

1. Requests an OIDC identity token.
2. Assumes the configured AWS IAM role.
3. Obtains temporary AWS credentials.
4. Verifies AWS identity using STS.

Long-lived AWS access keys are not required for this workflow.

---

## 11. GitHub Environments and IAM Roles

GitHub Environments provide deployment protection and environment-specific access controls.

The project uses the following environments:

| GitHub Environment | Purpose |
|---|---|
| `infra` | Shared infrastructure operations |
| `dev` | DEV deployment operations |
| `stage` | STAGE deployment operations |
| `prod` | Production deployment operations |

Production deployment protection includes a required reviewer and prevention of self-review.

### IAM Roles

The OIDC foundation includes separate roles for infrastructure and application environment access.

- `cloud-native-event-platform-github-actions-infra`
- `cloud-native-event-platform-github-actions-dev`
- `cloud-native-event-platform-github-actions-stage`
- `cloud-native-event-platform-github-actions-prod`

The trust policies restrict access to the intended GitHub repository and approved identity claims.

---

## 12. Security Practices

Security is incorporated throughout the infrastructure and deployment process.

Key controls include:

- GitHub Actions OIDC authentication.
- IAM least-privilege permissions.
- Restricted EKS API endpoint access.
- Private worker nodes.
- Private RDS connectivity.
- Encrypted storage.
- Container image scanning.
- Immutable image tags.
- Kubernetes RBAC.
- Namespace isolation.
- NetworkPolicies.
- ResourceQuota and LimitRange.
- Controlled production deployment approvals.

---

## 13. Implementation and Deployment Workflow

The project follows three major implementation phases.

### Phase 1 – Codebase Completion

- Complete Terraform modules and root configurations.
- Complete GitHub Actions workflows.
- Complete project documentation.
- Validate Terraform formatting and syntax.
- Verify Git repository hygiene.
- Review infrastructure plans.

### Phase 2 – AWS Deployment and Validation

- Deploy shared AWS infrastructure.
- Validate VPC and networking.
- Validate EKS cluster and worker nodes.
- Validate RDS connectivity.
- Validate ECR repositories.
- Verify IAM and workload identity configuration.

### Phase 3 – End-to-End Testing and Cleanup

- Test CI/CD workflows.
- Validate application deployment prerequisites.
- Verify environment-specific access controls.
- Perform practical validation.
- Document results and troubleshooting.
- Destroy temporary infrastructure.
- Verify cleanup of billable resources.

AWS infrastructure deployment and destructive operations require explicit authorization before execution.

---

## 14. Cost Management

The infrastructure is intended for temporary practical exercises.

Cost-conscious decisions include:

- Shared EKS infrastructure.
- Single NAT Gateway.
- Single-AZ RDS.
- Controlled deployment windows.
- Resource cleanup after testing.
- Retention of only the required persistent foundation.

The temporary infrastructure is expected to be deployed, tested, and destroyed after practical sessions.

The Terraform state bucket, OIDC foundation, IAM roles and policies, and AWS Budget are intended to remain.

Refer to the repository's AWS cost analysis documentation for pricing estimates.

---

## 15. Cleanup Strategy

Cleanup will follow Terraform resource dependencies and ownership boundaries.

Important cleanup considerations:

- Remove application workloads before infrastructure teardown.
- Remove Kubernetes resources created by controllers.
- Delete ECR images before repository destruction.
- Destroy RDS and EKS infrastructure in dependency-aware order.
- Remove NAT Gateway and associated Elastic IP.
- Verify load balancers, ENIs, volumes, and other temporary resources.
- Retain Terraform remote-state infrastructure and approved IAM/OIDC foundation resources.

A deployment is not considered cleaned up until the AWS resources have been verified.

---

## 16. Documentation

Implementation documentation will be maintained under the project documentation directory.

Documentation will cover:

- Architecture and design decisions.
- Terraform modules and configurations.
- Infrastructure provisioning procedures.
- GitHub Actions workflows.
- AWS authentication.
- Practical exercises.
- Commands and validation.
- Troubleshooting scenarios.
- Cost considerations.
- Cleanup procedures.

---

## 17. Project Status

| Component | Status |
|---|---|
| Terraform Module Structure | Created |
| Terraform Module Validation | Passed |
| Terraform Root Validation | Passed |
| Terraform Formatting | Passed |
| GitHub OIDC Foundation | Configured |
| GitHub OIDC Authentication | Previously tested successfully |
| Terraform CI Workflow | Configured |
| AWS Shared Infrastructure Plan | Generated |
| AWS Infrastructure Deployment | Pending |
| EKS Application Deployment | Pending |
| End-to-End Testing | Pending |
| Cleanup Validation | Pending |

The infrastructure plan previously generated reported 55 resources to add, 0 to change, and 0 to destroy. This is a historical plan result, not a guarantee of the current AWS deployment plan.

---

## 18. Related Project

**Project 2 – CloudFormation & AWS CodePipeline**

An independent implementation using AWS CloudFormation, CodePipeline, and CodeBuild.

Project 2 will be developed after Project 1's infrastructure and pipeline testing is complete.

---

## Repository

[Cloud Native Event Management Platform – AWS & EKS](https://github.com/karandevops18/cloud-native-event-platform-aws-eks)

---

*Part of a practical cloud-native engineering project focused on AWS infrastructure automation, Kubernetes, CI/CD, security, and operational excellence.*

# Cloud Native Event Management Platform – AWS & EKS

A hands-on cloud-native engineering project demonstrating modern application deployment, AWS infrastructure automation, Kubernetes orchestration, CI/CD, GitOps, and observability.

The project is designed to explore real-world DevOps and cloud engineering practices through practical implementation, infrastructure automation, security controls, validation, and documentation.

---

## Project Overview

The Cloud Native Event Management Platform is a multi-phase project that evolves from a local Kubernetes application into an AWS-hosted cloud-native platform.

The project focuses on:

- Cloud infrastructure provisioning using Infrastructure as Code (IaC).
- Containerization and Kubernetes orchestration.
- AWS infrastructure automation.
- Secure CI/CD pipelines.
- GitOps-based application delivery.
- Infrastructure and application observability.
- Security, cost management, and operational best practices.

The AWS implementation is divided into two independent sub-projects to demonstrate different infrastructure automation and CI/CD approaches.

## Project Structure

### Project 1 – Terraform & GitHub Actions

Infrastructure provisioning and automation using Terraform and GitHub Actions.

**Key components:**

- AWS VPC and networking.
- Amazon EKS and managed node groups.
- Amazon ECR.
- Amazon RDS for PostgreSQL.
- IAM roles and policies.
- GitHub Actions CI/CD workflows.
- AWS authentication using GitHub Actions OpenID Connect (OIDC).

**Objective:** Build and manage AWS infrastructure using reusable Terraform modules and automate infrastructure workflows through GitHub Actions.

### Project 2 – CloudFormation & AWS CodePipeline

An independent AWS-native infrastructure and CI/CD implementation.

**Key components:**

- AWS CloudFormation.
- AWS CodePipeline.
- AWS CodeBuild.
- Amazon ECR integration.
- Kubernetes application deployment.

**Objective:** Demonstrate infrastructure provisioning and automated application delivery using native AWS services.

**Resource ownership principle:** Terraform and CloudFormation will manage separate resources. Neither implementation will take ownership of resources managed by the other.

---

## Architecture Overview

The initial AWS architecture follows a shared infrastructure model to reduce resource duplication and practical learning costs.

### Shared AWS Infrastructure

Common AWS resources include:

- Amazon VPC and networking.
- Public and private subnets across two Availability Zones.
- Internet Gateway and NAT Gateway.
- One shared Amazon EKS cluster.
- Shared managed node group.
- Shared Amazon RDS PostgreSQL instance.
- Separate Amazon ECR repositories.
- Common IAM roles and policies.

### Application Environments

DEV, STAGE, and PROD will operate as separate Kubernetes namespaces within the shared EKS cluster.

| Environment | Kubernetes Namespace | Purpose |
|---|---|---|
| Development | `dev` | Development and testing |
| Staging | `stage` | Pre-production validation |
| Production | `prod` | Production application deployment |
| CloudFormation Demo | `cfn-demo` | Independent Project 2 deployment |

Each environment will have its own application configuration, deployment permissions, and Kubernetes security controls.

For the detailed architecture, networking, resource ownership, IAM, CI/CD, security, cost management, and cleanup strategy, refer to:

**[Phase 2 – AWS Cloud Architecture](docs/architecture/phase-2-aws-architecture.md)**

---

## Technology Stack

| Category | Technologies |
|---|---|
| Cloud Platform | Amazon Web Services |
| Infrastructure as Code | Terraform, AWS CloudFormation |
| Containerization | Docker |
| Container Orchestration | Kubernetes, Amazon EKS |
| Container Registry | Amazon ECR |
| Database | Amazon RDS – PostgreSQL |
| CI/CD | GitHub Actions, AWS CodePipeline, AWS CodeBuild |
| Authentication | GitHub Actions OIDC, AWS IAM |
| GitOps | Argo CD |
| Package Management | Helm |
| Monitoring | Prometheus, Grafana |
| Version Control | Git, GitHub |

---

## Project Roadmap

The project is organized into four implementation phases.

### Phase 1 – Local Kubernetes Foundation

<details>
<summary>Completed scope</summary>

- Local Kubernetes cluster using KIND.
- Application deployment.
- PostgreSQL integration.
- Kubernetes Gateway API.
- Application testing.
- Practical documentation.

</details>

### Phase 2 – AWS Cloud Infrastructure

<details>
<summary>Current implementation scope</summary>

**Project 1 – Terraform & GitHub Actions**

- AWS VPC and networking.
- Amazon EKS and managed node groups.
- Amazon ECR.
- Amazon RDS PostgreSQL.
- IAM and security configuration.
- Terraform modules and remote state.
- GitHub Actions workflows.
- OIDC-based AWS authentication.

**Project 2 – CloudFormation & AWS CodePipeline**

- CloudFormation templates.
- AWS CodeBuild projects.
- AWS CodePipeline.
- ECR integration.
- Kubernetes application deployment.

The two implementations will be developed and validated independently.

</details>

### Phase 3 – GitOps Implementation

<details>
<summary>Planned scope</summary>

- Argo CD installation and configuration.
- Kubernetes manifests and Helm charts.
- GitOps-based application deployment.
- Environment-specific application deployments.
- Multi-node Kubernetes environment.

</details>

### Phase 4 – Observability

<details>
<summary>Planned scope</summary>

- Prometheus deployment.
- Grafana dashboards.
- Kubernetes metrics.
- Application monitoring.
- Alerting and observability.

</details>

---

## Security Practices

Security will be integrated throughout the infrastructure and application delivery lifecycle.

Key practices include:

- GitHub Actions OIDC authentication instead of long-lived AWS access keys.
- IAM least-privilege permissions.
- Private application and database subnets.
- Restricted EKS API access.
- Kubernetes RBAC and namespace isolation.
- NetworkPolicies and resource controls.
- Encryption at rest.
- AWS Secrets Manager for sensitive credentials.
- Container image scanning.
- Controlled production deployments.

---

## Cost Management

The project uses a personal AWS account for practical implementation and testing.

Cost-conscious architecture decisions include:

- Shared infrastructure instead of duplicating EKS clusters.
- Single NAT Gateway topology.
- Single-AZ RDS for temporary practical environments.
- Controlled deployment and testing windows.
- Infrastructure cleanup after practical sessions.

Temporary infrastructure will be deployed, tested, validated, documented, and destroyed after practical exercises.

Persistent foundation resources, including Terraform remote state infrastructure and selected IAM/OIDC components, will be retained.

AWS costs and resource availability will be checked before provisioning.

---

## Repository Structure

```text
cloud-native-event-platform-aws-eks/
│
├── .github/
│   └── workflows/
│       ├── aws-oidc-test.yml
│       └── terraform-ci.yml
│
├── docs/
│   ├── architecture/
│   │   ├── phase-2-aws-architecture.md
│   │   └── phase-2-aws-architecture.png
│   │
│   └── cost-analysis/
│       └── aws-pricing-discovery-phase2.md
│
├── project-1-terraform-github-actions/
│   ├── docs/
│   │   ├── architecture/
│   │   └── practicals/
│   │
│   └── terraform/
│       ├── bootstrap/
│       ├── environments/
│       │   ├── github-oidc/
│       │   ├── shared/
│       │   ├── dev/
│       │   ├── stage/
│       │   └── prod/
│       │
│       └── modules/
│           ├── ecr/
│           ├── eks/
│           ├── github-oidc/
│           ├── iam/
│           ├── network/
│           └── rds/
│
├── project-2-cloudformation-codepipeline/
│   ├── cloudformation/
│   ├── codebuild/
│   └── docs/
│
├── .gitattributes
├── .gitignore
└── README.md
```

*The repository structure will evolve as implementation and documentation progress.*

---

## Documentation

Detailed technical documentation is maintained separately from this overview.

| Document | Description |
|---|---|
| [Phase 2 AWS Architecture](docs/architecture/phase-2-aws-architecture.md) | Detailed AWS architecture and design decisions |
| [AWS Pricing Discovery – Phase 2](docs/cost-analysis/aws-pricing-discovery-phase2.md) | AWS resource pricing and cost analysis |

Additional implementation guides, practical notes, validation results, and troubleshooting documentation will be maintained within the respective sub-project directories.

---

## Prerequisites

Tools and services used throughout the project:

- AWS account with appropriate permissions.
- AWS CLI.
- Terraform.
- Git and GitHub.
- Docker.
- kubectl.
- Helm.
- Basic understanding of Linux, networking, AWS, containers, and Kubernetes.

Specific versions and configuration requirements will be documented within the implementation guides.

---

## Project Status

| Phase | Status |
|---|---|
| Phase 1 – Local Kubernetes Foundation | Completed |
| Phase 2 – AWS Cloud Infrastructure | In Progress |
| Phase 3 – GitOps Implementation | Planned |
| Phase 4 – Observability | Planned |

The project is being implemented incrementally. Infrastructure components will only be marked complete after successful provisioning and validation.

---

## Learning Objectives

This project demonstrates practical experience in:

1. Designing cloud-native application infrastructure.
2. Automating AWS infrastructure using Terraform and CloudFormation.
3. Building secure CI/CD workflows.
4. Deploying containerized applications on Amazon EKS.
5. Implementing GitOps using Argo CD.
6. Monitoring cloud infrastructure and Kubernetes workloads.
7. Applying security and cost-management practices.
8. Documenting infrastructure operations and troubleshooting.

---

## Repository

**GitHub:** [Cloud Native Event Management Platform – AWS & EKS](https://github.com/karandevops18/cloud-native-event-platform-aws-eks)

---

*Built as a practical cloud-native engineering project focused on AWS, Kubernetes, Infrastructure as Code, CI/CD, GitOps, security, and observability.*

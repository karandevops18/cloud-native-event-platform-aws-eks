
# Phase 2 – AWS Cloud Architecture

![Phase 2 AWS Cloud Architecture](./phase-2-aws-architecture.png)

## 1. Project Overview

The Cloud Native Event Management Platform is a multi-phase project designed to demonstrate the deployment, automation, security, and operation of a cloud-native application.

Phase 1 established the local Kubernetes foundation using KIND, the application, PostgreSQL, and Gateway API.

Phase 2 extends this platform to AWS by introducing Amazon EKS, AWS networking, Amazon RDS, Amazon ECR, Infrastructure as Code, and automated CI/CD pipelines.

Two independent implementation approaches will be demonstrated:

1. Terraform with GitHub Actions.
2. AWS CloudFormation with CodePipeline and CodeBuild.

Both approaches will use clearly defined resource ownership boundaries. They must never manage the same AWS resources.

**Current status:** Architecture proposed and approved for implementation planning. No Phase 2 AWS infrastructure has been provisioned yet.

---

## 2. Project Objectives

The objectives of Phase 2 are:

- Deploy the existing application on Amazon EKS.
- Build AWS infrastructure using Terraform.
- Implement automated infrastructure workflows using GitHub Actions.
- Authenticate GitHub Actions to AWS using OpenID Connect (OIDC).
- Build and store container images in Amazon ECR.
- Integrate the application with Amazon RDS PostgreSQL.
- Configure shared Application Load Balancer infrastructure.
- Implement DEV, STAGE, and PROD environment support.
- Demonstrate an independent AWS-native CI/CD approach using CloudFormation, CodePipeline, and CodeBuild.
- Implement security controls across AWS infrastructure, Kubernetes, and CI/CD.
- Document infrastructure provisioning, validation, troubleshooting, and cleanup.

---

## 3. Architecture Principles

The architecture follows these principles:

### 3.1 Multi-Environment Support

The solution supports three environments:

- DEV
- STAGE
- PROD

All three environments will have their own configurations, deployment permissions, and Terraform state boundaries.

Only one environment will normally be deployed at a time during practical exercises.

The infrastructure will be provisioned, tested, documented, and destroyed after each practical session.

### 3.2 Shared Infrastructure

The initial implementation uses a shared AWS infrastructure model:

- One VPC.
- One EKS cluster.
- One shared Managed Node Group.
- One shared RDS PostgreSQL instance.
- One shared Application Load Balancer.
- Separate ECR repositories for each environment.

This approach reduces infrastructure duplication and keeps learning costs manageable.

### 3.3 Security by Design

Security controls will be implemented from the beginning.

The design includes:

- GitHub OIDC authentication.
- IAM least privilege.
- Private worker nodes.
- Private database connectivity.
- Kubernetes RBAC.
- Namespace isolation.
- NetworkPolicies.
- ResourceQuota and LimitRange.
- Encryption at rest.
- Secrets Manager.
- Container image scanning.

### 3.4 Temporary Infrastructure

AWS infrastructure is intended for short practical sessions, generally lasting approximately 3–4 hours.

The deployment lifecycle is:

Deploy → Test → Validate → Document → Destroy → Verify Cleanup.

Terraform state infrastructure and selected repository artifacts will be retained.

---

## 4. AWS Regional Architecture

| Setting | Configuration |
|---|---|
| Cloud Provider | Amazon Web Services |
| AWS Region | us-east-2 |
| Region Name | US East (Ohio) |
| Availability Zones | Two |
| Infrastructure as Code | Terraform and CloudFormation |
| Primary CI/CD | GitHub Actions |
| Secondary CI/CD | AWS CodePipeline and CodeBuild |
| Container Registry | Amazon ECR |
| Kubernetes Platform | Amazon EKS |
| Database | Amazon RDS PostgreSQL |

All region-specific service availability, AMI compatibility, instance availability, and pricing must be verified before provisioning.

---

## 5. VPC and Networking Architecture

### 5.1 VPC Configuration

| Component | Proposed Configuration |
|---|---|
| VPC CIDR | 10.20.0.0/16 |
| Availability Zones | Two |
| Public Subnets | Two |
| Private Application Subnets | Two |
| Private Database Subnets | Two |
| Internet Gateway | One |
| NAT Gateway | One |
| DNS Support | Enabled |
| DNS Hostnames | Enabled |

### 5.2 Subnet Allocation

| Subnet | Availability Zone | CIDR | Purpose |
|---|---|---|---|
| Public-A | AZ-A | 10.20.0.0/24 | Internet-facing ALB and NAT |
| Public-B | AZ-B | 10.20.1.0/24 | Internet-facing ALB |
| Private-App-A | AZ-A | 10.20.16.0/20 | EKS worker and pod networking |
| Private-App-B | AZ-B | 10.20.32.0/20 | EKS worker and pod networking |
| Private-DB-A | AZ-A | 10.20.48.0/24 | RDS subnet group |
| Private-DB-B | AZ-B | 10.20.49.0/24 | RDS subnet group |

The exact Availability Zone identifiers will be selected during deployment.

### 5.3 Internet Connectivity

The VPC will contain one Internet Gateway.

Public subnets will use the Internet Gateway for internet connectivity.

Private application subnets will use one shared NAT Gateway located in AZ-A for outbound internet access.

The database subnets will not have a direct internet route.

### 5.4 NAT Gateway Design

One NAT Gateway will be deployed in AZ-A.

Both private application subnets will use this NAT Gateway.

This is a cost-conscious design for temporary practical environments.

Limitations:

- AZ-B traffic will traverse the NAT Gateway in AZ-A.
- Cross-AZ data transfer may incur additional charges.
- NAT Gateway failure or AZ-A failure can affect outbound connectivity from both application subnets.
- This is not a highly available production NAT architecture.

### 5.5 Network Traffic Flow

Internet users
    |
    v
Internet Gateway
    |
    v
Public Application Load Balancer
    |
    v
Private EKS Worker Nodes
    |
    +------> RDS PostgreSQL through private networking
    |
    +------> NAT Gateway for outbound connectivity

---

## 6. Amazon EKS Architecture

### 6.1 EKS Cluster Configuration

| Setting | Proposed Configuration |
|---|---|
| Cluster Type | Shared EKS Cluster |
| Kubernetes Version | Latest EKS-supported version at deployment time |
| AWS Region | us-east-2 |
| API Endpoint | Public and Private |
| Public API Access | Restricted to authorized IP /32 |
| Private API Access | Enabled |
| Worker Management | EKS Managed Node Group |
| Availability Zones | Two |
| Control Plane Logging | All five log types |
| CloudWatch Retention | One day |

The Kubernetes version will be checked against the versions currently supported by EKS in us-east-2 before cluster creation.

### 6.2 Worker Node Configuration

| Setting | Proposed Configuration |
|---|---|
| Node Group | One shared Managed Node Group |
| Operating System | Ubuntu 24.04 LTS |
| Architecture | x86_64 / AMD64 |
| Instance Type | t3.medium |
| Minimum Capacity | 2 |
| Desired Capacity | 2 |
| Maximum Capacity | 3 |
| Root Volume | 30 GiB |
| Volume Type | gp3 |
| Encryption | Enabled |
| KMS Key | AWS-managed aws/ebs key |

Ubuntu worker nodes will use a compatible EKS-optimized Ubuntu AMI through an appropriate Launch Template and bootstrap configuration.

AMI compatibility, bootstrap configuration, Kubernetes version compatibility, and managed node group requirements will be validated before provisioning.

The t3.medium instance type is burstable. CPU credit behaviour and workload performance will be observed during practical exercises.

### 6.3 EKS Control Plane Logging

The following control plane logs will be enabled:

| Log Type | Purpose |
|---|---|
| API | Kubernetes API requests |
| Audit | Kubernetes API activity and user actions |
| Authenticator | Authentication activity |
| Controller Manager | Controller operations |
| Scheduler | Pod scheduling activity |

Logs will be sent to Amazon CloudWatch Logs.

Retention will be configured for one day.

CloudWatch log groups will be explicitly handled during cleanup.

---

## 7. EKS Networking and Add-ons

### 7.1 Networking

Amazon VPC CNI will provide Kubernetes pod networking.

Worker nodes will run in private application subnets.

Pod IP allocation and subnet capacity will be monitored to avoid IP exhaustion.

The cluster will use the following networking components:

- Amazon VPC CNI.
- CoreDNS.
- kube-proxy.

### 7.2 Additional EKS Add-ons

| Component | Purpose |
|---|---|
| VPC CNI | Pod networking |
| CoreDNS | Kubernetes DNS |
| kube-proxy | Kubernetes service networking |
| EBS CSI Driver | EBS persistent volume integration |
| AWS Load Balancer Controller | ALB and Kubernetes Ingress integration |
| Metrics Server | Kubernetes resource metrics |
| Pod Identity Agent | Evaluate AWS workload identity support |

The AWS Load Balancer Controller will initially use an appropriately scoped IAM role through IRSA.

Required IAM permissions and add-on compatibility will be validated during implementation.

Argo CD, Prometheus, and Grafana are intentionally excluded from Phase 2.

They belong to later project phases.

---

## 8. Kubernetes Environment Architecture

The shared EKS cluster will contain separate namespaces.

| Environment | Namespace |
|---|---|
| Development | dev |
| Staging | stage |
| Production | prod |
| CloudFormation Demo | cfn-demo |

### 8.1 Environment Isolation

Each application environment will have:

- Dedicated Kubernetes namespace.
- Dedicated ServiceAccount.
- Namespace-specific RBAC.
- ResourceQuota.
- LimitRange.
- NetworkPolicies.
- Environment-specific ConfigMaps.
- Environment-specific Secrets.
- Separate Deployment and Service resources.

### 8.2 Security Boundaries

Namespaces provide logical isolation, not physical infrastructure isolation.

All three application environments share:

- EKS control plane.
- Worker node capacity.
- VPC networking.
- Shared ALB infrastructure.
- Shared RDS infrastructure.

A failure affecting shared infrastructure may affect all environments.

Dedicated production infrastructure may be introduced as a future extension.

### 8.3 Network Policies

Default-deny policies will be used where supported.

Only required communication paths will be allowed.

For example:

- Application pods to approved database connectivity.
- Ingress traffic to application services.
- DNS traffic to cluster DNS.
- Required inter-service communication.

NetworkPolicy enforcement must be validated against the selected CNI configuration or compatible policy engine.

---

## 9. Amazon RDS PostgreSQL Architecture

### 9.1 Database Configuration

| Setting | Proposed Configuration |
|---|---|
| Database Engine | PostgreSQL |
| Instance Class | db.t4g.micro, subject to availability |
| Deployment | Single-AZ |
| Storage | 20 GiB gp3 |
| Storage Autoscaling | Disabled initially |
| Encryption | Enabled |
| KMS Key | AWS-managed key |
| Public Access | Disabled |
| Port | 5432 |
| Backup Retention | One day |
| Deletion Protection | Disabled for disposable practical infrastructure |

### 9.2 Logical Database Separation

One shared RDS instance will host three logical databases.

| Environment | Database | Database User |
|---|---|---|
| DEV | event_dev | event_dev_user |
| STAGE | event_stage | event_stage_user |
| PROD | event_prod | event_prod_user |

Each environment will have separate credentials.

### 9.3 Secrets Manager

The following secret naming convention is proposed:

- cloud-native/dev/postgres
- cloud-native/stage/postgres
- cloud-native/prod/postgres

Credentials will not be hardcoded in application manifests, GitHub repositories, or Docker images.

### 9.4 Database Network Security

- RDS will use private database subnets.
- Public accessibility will remain disabled.
- PostgreSQL port 5432 will only accept approved application traffic.
- Database connections will use TLS.
- Database users will have environment-specific permissions.

### 9.5 Limitations

All three databases share the same RDS instance, storage, and failure domain.

A dedicated production database and Multi-AZ deployment may be introduced later.

---

## 10. Application Load Balancer Architecture

A shared internet-facing Application Load Balancer will provide application ingress.

The AWS Load Balancer Controller will manage ALB resources based on Kubernetes Ingress definitions.

### 10.1 Host-Based Routing

| Hostname | Kubernetes Namespace |
|---|---|
| dev.example.com | dev |
| stage.example.com | stage |
| app.example.com | prod |

These are illustrative hostnames.

Actual domain names and DNS records will depend on domain ownership and availability.

### 10.2 Traffic Flow

Internet
    |
    v
Application Load Balancer
    |
    +------> DEV Target Group
    |
    +------> STAGE Target Group
    |
    +------> PROD Target Group

Each target group will route traffic to the corresponding Kubernetes application service.

### 10.3 TLS and DNS

The proposed HTTPS implementation includes:

- AWS Certificate Manager.
- HTTPS listener.
- Route 53 DNS records, if a domain is available.
- HTTP-based temporary testing only when HTTPS prerequisites are unavailable.

### 10.4 ALB Ownership

Terraform will manage:

- Required VPC and subnet infrastructure.
- Security group prerequisites where applicable.
- AWS Load Balancer Controller installation and IAM configuration.

The AWS Load Balancer Controller will create and manage the ALB and associated resources generated from Kubernetes Ingress definitions.

The controller-managed ALB resources must not be independently managed by CloudFormation.

A shared ALB creates a shared ingress failure domain. IngressGroup permissions and configuration must be restricted.

---

## 11. Amazon ECR Architecture

Three separate ECR repositories will be maintained for the primary application.

| Environment | ECR Repository |
|---|---|
| DEV | event-management-dev |
| STAGE | event-management-stage |
| PROD | event-management-prod |

A separate repository will be created for the CloudFormation demonstration:

event-management-cfn-demo

### 11.1 ECR Security

Proposed controls:

- Image scanning on push, where supported.
- Image tag immutability.
- Commit SHA-based image tags.
- Lifecycle policies.
- Environment-specific IAM permissions.
- Limited retention of unused images.

### 11.2 Image Promotion

The same tested image digest will be promoted across environments.

DEV → STAGE → PROD

Image digest verification will be performed after cross-repository copying.

A different image will not be rebuilt merely to promote an already tested artifact.

---

## 12. Project 1 – Terraform and GitHub Actions

Project 1 is the primary infrastructure and application delivery implementation.

### 12.1 Terraform Responsibilities

Terraform will provision and manage:

- VPC.
- Subnets.
- Internet Gateway.
- NAT Gateway.
- Route Tables.
- Security Groups.
- EKS Cluster.
- Managed Node Group.
- RDS PostgreSQL.
- Primary ECR repositories.
- IAM infrastructure.
- Required controller prerequisites.
- Environment-specific infrastructure resources.

### 12.2 Proposed Terraform Directory Structure

```text
project-1-terraform-github-actions/
│
├── terraform/
│   ├── bootstrap/
│   │   └── remote-state/
│   │
│   ├── modules/
│   │   ├── network/
│   │   ├── eks/
│   │   ├── ecr/
│   │   ├── rds/
│   │   └── iam/
│   │
│   └── environments/
│       ├── shared/
│       ├── dev/
│       ├── stage/
│       └── prod/
│
└── .github/workflows/
```

### 12.3 Remote State Architecture

Terraform state will use an Amazon S3 backend.

Proposed controls:

- S3 bucket versioning.
- Encryption.
- Public access blocking.
- TLS-only access policy.
- Native S3 state locking using use_lockfile, subject to Terraform version support.
- Separate state keys.
- Restricted IAM access.

Proposed state ownership:

| State | Resource Ownership |
|---|---|
| Bootstrap | Remote state bucket and supporting bootstrap resources |
| Shared | VPC, EKS, node group, shared RDS and common infrastructure |
| DEV | DEV-specific resources |
| STAGE | STAGE-specific resources |
| PROD | PROD-specific resources |

Shared infrastructure must never be duplicated across environment states.

### 12.4 GitHub Actions Infrastructure Pipeline

GitHub
  |
  v
Pull Request / Push
  |
  v
Terraform Format
  |
  v
Terraform Validate
  |
  v
Terraform Plan
  |
  v
Environment Approval
  |
  v
GitHub OIDC
  |
  v
AWS IAM Role
  |
  v
Terraform Apply

Infrastructure workflows will be environment-aware.

### 12.5 GitHub Actions Application Pipeline

Application Source
  |
  v
GitHub Actions
  |
  v
Build and Unit Tests
  |
  v
Container Image Scan
  |
  v
Docker Image Build
  |
  v
Amazon ECR
  |
  v
GitHub OIDC
  |
  v
EKS Deployment
  |
  v
Application Validation

Production deployment will require an approval gate.

---

## 13. IAM and GitHub OIDC Security

GitHub Actions will authenticate to AWS through OpenID Connect.

Long-lived AWS access keys will not be stored in GitHub repository secrets.

### 13.1 Proposed IAM Roles

| IAM Role | Responsibility |
|---|---|
| github-terraform-shared-role | Shared infrastructure provisioning |
| github-terraform-dev-role | DEV infrastructure |
| github-terraform-stage-role | STAGE infrastructure |
| github-terraform-prod-role | PROD infrastructure |
| github-app-deploy-dev-role | DEV application deployment |
| github-app-deploy-stage-role | STAGE application deployment |
| github-app-deploy-prod-role | PROD application deployment |
| eks-cluster-role | EKS control plane |
| eks-node-role | Worker nodes |

Additional controller-specific roles will be configured where required.

### 13.2 OIDC Security Controls

- Restrict the OIDC trust policy to the intended GitHub repository.
- Restrict permitted branches and GitHub Environments.
- Use separate roles for infrastructure and application deployment.
- Apply least-privilege IAM permissions.
- Require manual approval for PROD.
- Configure EKS access entries and Kubernetes RBAC.

### 13.3 Future Multi-Account Integration

The design will initially use the available personal AWS account.

After the separate AWS Multi-Account Foundation project is implemented, DEV, STAGE, and PROD can be mapped to separate AWS accounts.

---

## 14. Project 2 – CloudFormation, CodePipeline and CodeBuild

Project 2 demonstrates an independent AWS-native IaC and CI/CD approach.

### 14.1 CloudFormation Responsibilities

CloudFormation will manage its own dedicated resources:

- Demo ECR repository.
- CodePipeline.
- CodeBuild projects.
- S3 artifact bucket.
- Pipeline IAM roles.
- Supporting demo resources.

### 14.2 Proposed Deployment Flow

GitHub Source
    |
    v
AWS CodePipeline
    |
    v
AWS CodeBuild
    |
    +------> Application Tests
    |
    +------> Docker Image Build
    |
    +------> Demo ECR Repository
    |
    v
CloudFormation-managed Pipeline Resources
    |
    v
Dedicated cfn-demo Namespace
    |
    v
Application Validation

### 14.3 EKS Access

CodeBuild will use an appropriately restricted IAM role.

EKS access entries and Kubernetes RBAC will grant access only to the dedicated cfn-demo namespace.

The pipeline must not modify Terraform-owned infrastructure.

### 14.4 Resource Ownership Boundary

Terraform owns the shared AWS platform infrastructure.

CloudFormation owns the independent demo delivery infrastructure.

Both approaches may use the existing EKS cluster as a target, but neither IaC implementation may take ownership of the other's resources.

---

## 15. Environment Mapping

| Component | DEV | STAGE | PROD |
|---|---|---|---|
| Kubernetes Namespace | dev | stage | prod |
| ECR Repository | event-management-dev | event-management-stage | event-management-prod |
| RDS Database | event_dev | event_stage | event_prod |
| Secret | cloud-native/dev/postgres | cloud-native/stage/postgres | cloud-native/prod/postgres |
| GitHub Environment | dev | stage | prod |
| IAM Deployment Role | DEV role | STAGE role | PROD role |
| Terraform State | dev | stage | prod |
| ALB Hostname | dev.example.com | stage.example.com | app.example.com |

All three environments share the initial EKS cluster, worker node group, RDS instance, VPC, and ALB infrastructure.

Only one environment will normally be deployed during an individual practical session.

---

## 16. Security Architecture

Security controls will be implemented across multiple layers.

| Layer | Security Control |
|---|---|
| GitHub | Protected environments and OIDC |
| AWS IAM | Least privilege |
| VPC | Private application and database subnets |
| EKS API | Authorized IP restriction and private endpoint |
| EKS | IAM access entries |
| Kubernetes | RBAC |
| Namespace | NetworkPolicies |
| Pod | Pod Security Standards |
| Resource Management | ResourceQuota and LimitRange |
| RDS | Private access, TLS, encryption |
| ECR | Image scanning and immutable tags |
| Secrets | AWS Secrets Manager |
| EBS | Encryption |
| CloudWatch | Control plane logging |

Security validation scenarios will include:

- Unauthorized EKS API access.
- Unauthorized IAM access.
- Cross-namespace access restrictions.
- Database connection restrictions.
- Invalid container image deployment.
- Missing GitHub OIDC permissions.
- PROD deployment approval enforcement.
- Kubernetes resource quota enforcement.

---

## 17. Cost Management

All infrastructure will be provisioned in us-east-2.

Before provisioning, a resource-level cost estimate will be prepared.

The estimate will consider:

- EKS control plane charges.
- EC2 worker instances.
- EBS storage.
- NAT Gateway hourly charges and data processing.
- ALB hourly charges and LCU usage.
- RDS instance and storage.
- CloudWatch log ingestion and retention.
- ECR image storage.
- Secrets Manager.
- Public IPv4 charges.
- Cross-AZ and internet data transfer.

Actual rates and service availability will be verified before each practical.

The estimated cost will be calculated for both:

1. A complete 3–4-hour practical session.
2. A full month of continuous operation for comparison.

---

## 18. Infrastructure Cleanup Strategy

Infrastructure is temporary unless explicitly marked for retention.

### 18.1 Cleanup Sequence

1. Stop application traffic and deployments.
2. Remove application resources.
3. Remove environment-specific Kubernetes resources.
4. Remove CloudFormation demo stacks and pipeline resources.
5. Destroy temporary RDS and EKS infrastructure in dependency-aware order.
6. Remove NAT Gateway and associated Elastic IP.
7. Remove ALB resources created by the AWS Load Balancer Controller.
8. Remove temporary Secrets Manager secrets.
9. Remove CloudWatch log groups.
10. Verify all temporary billable resources have been removed.

The exact Terraform destroy sequence will follow the dependency graph and state ownership.

### 18.2 Resources to Retain

- GitHub repository.
- Architecture documentation.
- Terraform remote state bucket.
- Terraform state history.
- Selected ECR images.
- Practical screenshots and validation records.

### 18.3 Cleanup Verification

After every practical, verify:

- EC2 instances.
- EKS clusters and node groups.
- RDS instances.
- NAT Gateways.
- Elastic IPs.
- ALBs and target groups.
- EBS volumes.
- ENIs.
- CloudWatch log groups.
- Secrets Manager secrets.
- CloudFormation stacks.
- CodePipeline and CodeBuild resources.

No cleanup operation will be considered complete until resource verification is performed.

---

## 19. Architecture Limitations and Trade-offs

The initial architecture is designed for learning, practical implementation, and cost-conscious experimentation.

The following limitations are accepted:

1. A single EKS cluster creates a shared control-plane failure domain.
2. One shared node group does not provide dedicated production compute isolation.
3. One RDS instance creates a shared database failure domain.
4. Single-AZ RDS does not provide Multi-AZ database availability.
5. One NAT Gateway creates an outbound connectivity dependency on AZ-A.
6. One shared ALB creates a common ingress failure domain.
7. Kubernetes namespaces provide logical isolation rather than physical isolation.
8. Shared infrastructure is not equivalent to a fully isolated enterprise multi-account architecture.

These limitations will be documented and considered during future enhancements.

---

## 20. Future Enhancements

The following capabilities are intentionally outside the current Phase 2 implementation.

### Phase 3 – GitOps

- Argo CD.
- Kubernetes manifests.
- Helm.
- Automated GitOps deployment.
- Multi-node Kubernetes deployment workflow.

### Phase 4 – Observability

- Prometheus.
- Grafana.
- Kubernetes metrics.
- Application monitoring.
- Dashboards.
- Alerting.

### Advanced Disaster Recovery

- RTO and RPO definition.
- Database backup and restore testing.
- ECR replication.
- Secondary-region infrastructure.
- Kubernetes workload recovery.
- DR runbook.

---

## 21. Implementation Readiness and Validation

Before provisioning, the following must be verified:

- AWS Region and service availability.
- EKS Kubernetes version.
- Ubuntu EKS-optimized AMI compatibility.
- EC2 instance availability.
- RDS instance class availability.
- VPC subnet capacity.
- EKS and Kubernetes networking configuration.
- GitHub OIDC trust policies.
- Terraform backend and locking.
- AWS Load Balancer Controller configuration.
- CloudFormation and CodeBuild EKS permissions.
- Resource ownership boundaries.
- Estimated AWS cost.

No infrastructure component will be marked as completed until it has been provisioned and successfully validated.

---

## 22. Current Project Status

| Component | Status |
|---|---|
| Overall Phase 2 Architecture | Approved Proposal |
| VPC Design | Proposed |
| EKS Design | Proposed |
| RDS Design | Proposed |
| ALB Design | Proposed |
| ECR Design | Proposed |
| Terraform Architecture | Proposed |
| GitHub Actions | Proposed |
| CloudFormation Pipeline | Proposed |
| IAM and OIDC | Proposed |
| Cost Estimation | Pending |
| AWS Provisioning | Not Started |
| Deployment Validation | Not Started |

**Next Activity:** Complete the architecture documentation and diagram, audit the existing Phase 1 application, and prepare the detailed AWS cost estimate before provisioning.

---

## 23. Important Architecture Rule

Terraform and CloudFormation must never manage the same AWS resources.

Shared infrastructure must have one clearly defined owner.

DEV, STAGE, and PROD must have separate environment configurations and isolated state boundaries.

Every practical must include:

- Resource inventory.
- Setup instructions.
- Validation.
- Troubleshooting.
- Screenshots.
- Documentation.
- Cleanup and teardown.

All infrastructure deployment and cleanup activities must be performed incrementally, with verification after every important step.

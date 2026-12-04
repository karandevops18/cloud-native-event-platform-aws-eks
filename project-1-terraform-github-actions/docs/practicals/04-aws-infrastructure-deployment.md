# Practical 03 – AWS Shared Infrastructure Deployment Using Terraform

## 1. Practical Overview

This practical documents the deployment and validation of shared AWS infrastructure for the Cloud Native Event Management Platform using Terraform.

The infrastructure is managed through reusable Terraform modules and deployed using the shared Terraform root configuration.

The objective is to provision a secure, scalable, and cost-conscious AWS foundation for the application.

### Environment Details

| Parameter | Value |
|---|---|
| Cloud Provider | AWS |
| AWS Account ID | `637131561898` |
| AWS Region | `us-east-2` |
| Terraform Version | `1.17.2` |
| AWS Provider Version | `6.74.0` |
| Kubernetes Version | `1.37` |
| Deployment Method | Terraform |
| Authentication | AWS IAM / GitHub OIDC |
| Infrastructure Root | `terraform/environments/shared/` |

## 2. Objectives

- Understand the shared AWS infrastructure architecture.
- Deploy networking components using Terraform.
- Provision an Amazon EKS cluster.
- Configure EKS managed node groups.
- Configure EKS managed add-ons and Pod Identity.
- Deploy Amazon RDS for PostgreSQL.
- Create Amazon ECR repositories.
- Understand Terraform module dependencies.
- Review and execute Terraform plans.
- Validate AWS resources after deployment.
- Test Kubernetes API connectivity and worker nodes.
- Monitor AWS costs.
- Destroy temporary infrastructure safely.

## 3. Infrastructure Architecture

### High-Level Architecture

```text
                         GitHub
                           |
                           |
                  GitHub Actions CI/CD
                           |
                     AWS OIDC
                           |
                           v
                    AWS IAM Roles
                           |
                           v
                 Terraform Shared Root
                           |
          +----------------+----------------+
          |                |                |
          v                v                v
       Network            IAM              ECR
          |
          v
       Amazon EKS
          |
     Managed Nodes
          |
    +-----+-------------------+
    |             |           |
    v             v           v
  DEV Namespace STAGE       PROD
                Namespace  Namespace
    |             |           |
    +-------------+-----------+
                  |
                  v
           Amazon RDS
            PostgreSQL
```

### AWS Infrastructure Components

| Component | Responsibility |
|---|---|
| Amazon VPC | Isolated AWS networking |
| Public Subnets | Internet-facing resources and NAT Gateway |
| Private App Subnets | EKS worker nodes and application workloads |
| Private DB Subnets | RDS database networking |
| Internet Gateway | Internet connectivity for public subnets |
| NAT Gateway | Outbound internet access from private application subnets |
| Amazon EKS | Managed Kubernetes control plane |
| Managed Node Group | Kubernetes worker nodes |
| Amazon RDS | PostgreSQL database |
| Amazon ECR | Container image storage |
| AWS IAM | Infrastructure and workload permissions |

## 4. Terraform Project Structure

The shared infrastructure is deployed from:

```text
terraform/environments/shared/
```

Reusable modules:

```text
terraform/modules/
├── ecr/
├── eks/
├── github-oidc/
├── iam/
├── network/
└── rds/
```

### Module Responsibilities

| Module | Resources |
|---|---|
| Network | VPC, subnets, IGW, NAT Gateway, route tables |
| IAM | EKS roles, node roles, runtime policies, Pod Identity roles |
| EKS | Cluster, managed node group, add-ons and Pod Identity associations |
| RDS | PostgreSQL DB instance and supporting resources |
| ECR | Container image repositories and lifecycle policies |

### Module Dependency Flow

```text
                 Network
                    |
                    v
                   IAM
                    |
                    v
                   EKS
                    |
                    v
                   RDS

                   ECR
              (Independent)
```

The shared root configuration connects module outputs and inputs to establish the required dependencies.

## 5. Infrastructure Configuration

### 5.1 VPC and Networking

The project uses a dedicated VPC.

| Configuration | Value |
|---|---|
| VPC CIDR | `10.20.0.0/16` |
| Availability Zones | 2 |
| Public Subnets | 2 |
| Private Application Subnets | 2 |
| Private Database Subnets | 2 |
| Internet Gateway | 1 |
| NAT Gateway | 1 |
| NAT Topology | Single NAT Gateway |

#### Subnet CIDR Allocation

| Subnet | CIDR |
|---|---|
| Public AZ-A | `10.20.0.0/24` |
| Public AZ-B | `10.20.1.0/24` |
| Private App AZ-A | `10.20.16.0/20` |
| Private App AZ-B | `10.20.32.0/20` |
| Private DB AZ-A | `10.20.48.0/24` |
| Private DB AZ-B | `10.20.49.0/24` |

#### Network Traffic Flow

- Public subnets use the Internet Gateway for internet connectivity.
- The NAT Gateway is deployed in a public subnet.
- Private application subnets use the NAT Gateway for outbound internet connectivity.
- Database subnets remain private.
- EKS worker nodes are deployed in private application subnets.

### 5.2 Amazon EKS

The project uses an Amazon EKS managed Kubernetes control plane.

| Configuration | Value |
|---|---|
| Kubernetes Version | `1.37` |
| Endpoint Access | Public and Private |
| Node Management | Managed Node Group |
| Instance Type | `t3.medium` |
| Minimum Capacity | 2 |
| Desired Capacity | 2 |
| Maximum Capacity | 3 |
| Operating System | Ubuntu 24.04 |
| Architecture | AMD64 |
| Root Volume | 30 GiB gp3 |
| Volume Encryption | Enabled |
| Subnet Placement | Private Application Subnets |

#### EKS API Access

The Kubernetes API endpoint is configured for public and private access.

Public access is restricted using the operator's public IP address in CIDR `/32` format.

Example:

```text
106.214.3.244/32
```

This is the previously used operator IP and must be checked again before deployment if it has changed.

GitHub-hosted runners do not automatically use this operator IP. A separate runner access strategy is required for future automated Terraform or Kubernetes operations.

### 5.3 EKS Add-ons

The planned EKS add-ons include:

| Add-on | Purpose |
|---|---|
| VPC CNI | Kubernetes pod networking |
| CoreDNS | Cluster DNS resolution |
| kube-proxy | Kubernetes service networking |
| EBS CSI Driver | Persistent EBS volume provisioning |
| Pod Identity Agent | Workload identity integration |

AWS Load Balancer Controller will be installed separately using Helm and integrated with EKS Pod Identity.

### 5.4 IAM and Pod Identity

The IAM module manages:

- EKS cluster IAM role.
- EKS node IAM role.
- Required EKS permissions.
- VPC CNI workload role.
- EBS CSI workload role.
- AWS Load Balancer Controller workload role.

The workload roles use EKS Pod Identity associations.

This avoids relying on long-lived AWS credentials inside Kubernetes workloads.

### 5.5 Amazon RDS PostgreSQL

| Configuration | Value |
|---|---|
| Engine | PostgreSQL |
| Engine Version | `17.12` |
| Instance Class | `db.t4g.micro` |
| Allocated Storage | 20 GiB |
| Storage Type | gp3 |
| Availability | Single-AZ |
| Network | Private DB Subnets |
| Backup Retention | 1 day |
| Deletion Protection | Disabled |
| Final Snapshot | Skipped |
| Master Credentials | Managed by RDS |

The database is intended to be shared across DEV, STAGE, and PROD application environments with logical separation.

Database credentials must be retrieved securely and must never be committed to GitHub.

### 5.6 Amazon ECR

Four ECR repositories are planned:

| Repository | Purpose |
|---|---|
| `event-management-dev` | Development images |
| `event-management-stage` | Staging images |
| `event-management-prod` | Production images |
| `event-management-cfn-demo` | Project 2 demonstration images |

Repository configuration:

- Immutable image tags.
- Image scanning on push.
- AES256 encryption.
- Lifecycle policy for untagged images.
- Retention of the latest 10 tagged images.
- `force_delete = false`.

Before repository deletion, required images must be removed.

## 6. Pre-Deployment Checks

Before running Terraform operations, verify the following.

### Step 1 – Navigate to the Repository

```bash
cd ~/cloud-native-event-platform-aws-eks/project-1-terraform-github-actions
```

### Step 2 – Navigate to the Shared Root

```bash
cd terraform/environments/shared
```

### Step 3 – Verify AWS Identity

```bash
aws sts get-caller-identity
```

Confirm the intended AWS account.

### Step 4 – Verify AWS Region

```bash
aws configure get region
```

The deployment region is:

```text
us-east-2
```

### Step 5 – Verify Terraform

```bash
terraform version
```

### Step 6 – Verify Configuration Formatting

```bash
terraform fmt -check -recursive ../../
```

### Step 7 – Validate Terraform Configuration

```bash
terraform validate
```

### Step 8 – Initialize Terraform

```bash
terraform init
```

The shared root should use its configured S3 remote backend.

### Step 9 – Review Local Variables

The local `terraform.tfvars` file contains environment-specific configuration and must not be committed.

The previously used values include:

```hcl
aws_region             = "us-east-2"
kubernetes_version     = "1.37"
ubuntu_ami_id          = "ami-0627bd856a7dba7de"
rds_engine_version     = "17.12"
rds_instance_class     = "db.t4g.micro"
rds_allocated_storage  = 20
```

Verify that the AMI is still valid for the selected region, architecture, and Kubernetes version before deployment.

## 7. Terraform Execution Plan

### Step 1 – Generate the Plan

The previously executed command was:

```bash
terraform plan \
  -var='eks_public_access_cidrs=["106.214.3.244/32"]' \
  -out=tfplan
```

This generated a saved Terraform execution plan.

### Step 2 – Review the Plan

```bash
terraform show tfplan
```

Review:

- Resources to be created.
- Resources to be modified.
- Resources to be destroyed.
- IAM policies and trust relationships.
- Network security rules.
- EKS endpoint access.
- RDS configuration.
- ECR repository configuration.

### Previously Recorded Plan Result

| Operation | Count |
|---|---:|
| Add | 55 |
| Change | 0 |
| Destroy | 0 |

This is the historical plan result, not confirmation that the infrastructure was deployed.

### Step 3 – Apply the Reviewed Plan

Only after reviewing the saved plan, checking current costs and obtaining explicit approval:

```bash
terraform apply tfplan
```

Terraform applies the actions recorded in the saved plan.

If the configuration or relevant infrastructure changes after plan generation, generate and review a fresh plan instead.

## 8. AWS Infrastructure Validation

After successful deployment, validate each infrastructure component.

### 8.1 VPC Validation

```bash
aws ec2 describe-vpcs \
  --region us-east-2 \
  --filters "Name=cidr-block,Values=10.20.0.0/16"
```

Verify:

- VPC exists.
- CIDR is correct.
- DNS support and DNS hostnames are configured as intended.

### 8.2 Subnet Validation

```bash
aws ec2 describe-subnets \
  --region us-east-2 \
  --filters "Name=vpc-id,Values=<VPC_ID>"
```

Verify all six subnets and their CIDR allocations.

### 8.3 NAT Gateway Validation

```bash
aws ec2 describe-nat-gateways \
  --region us-east-2
```

Verify:

- NAT Gateway state is `available`.
- NAT Gateway is associated with the expected public subnet.
- Elastic IP association exists.

### 8.4 Route Table Validation

```bash
aws ec2 describe-route-tables \
  --region us-east-2 \
  --filters "Name=vpc-id,Values=<VPC_ID>"
```

Verify:

- Public routes use the Internet Gateway.
- Private application routes use the NAT Gateway.
- Database subnets do not have unintended direct internet routes.

### 8.5 EKS Cluster Validation

```bash
aws eks describe-cluster \
  --name <CLUSTER_NAME> \
  --region us-east-2
```

Verify:

- Cluster status is `ACTIVE`.
- Kubernetes version is correct.
- Endpoint configuration is correct.
- Cluster VPC configuration is correct.

### 8.6 Managed Node Group Validation

```bash
aws eks list-nodegroups \
  --cluster-name <CLUSTER_NAME> \
  --region us-east-2
```

Inspect the node group:

```bash
aws eks describe-nodegroup \
  --cluster-name <CLUSTER_NAME> \
  --nodegroup-name <NODEGROUP_NAME> \
  --region us-east-2
```

Verify:

- Node group status is `ACTIVE`.
- Desired capacity is 2.
- Minimum capacity is 2.
- Maximum capacity is 3.
- Instance type is `t3.medium`.

### 8.7 EKS Add-on Validation

```bash
aws eks list-addons \
  --cluster-name <CLUSTER_NAME> \
  --region us-east-2
```

Inspect an individual add-on:

```bash
aws eks describe-addon \
  --cluster-name <CLUSTER_NAME> \
  --addon-name vpc-cni \
  --region us-east-2
```

Verify that the required add-ons are in the `ACTIVE` state.

### 8.8 RDS Validation

```bash
aws rds describe-db-instances \
  --region us-east-2
```

Verify:

- DB instance status is `available`.
- Engine is PostgreSQL.
- Instance class is `db.t4g.micro`.
- Storage is 20 GiB.
- Multi-AZ is disabled.
- Public accessibility is disabled.

Do not expose database credentials in command output or screenshots.

### 8.9 ECR Validation

```bash
aws ecr describe-repositories \
  --region us-east-2
```

Verify the four expected repositories and their configuration.

## 9. Kubernetes Connectivity Validation

Once the EKS cluster is active and the operator's IP is permitted by the API endpoint access configuration, configure local kubectl access.

### Step 1 – Update kubeconfig

```bash
aws eks update-kubeconfig \
  --region us-east-2 \
  --name <CLUSTER_NAME>
```

### Step 2 – Verify Cluster Connectivity

```bash
kubectl cluster-info
```

### Step 3 – Verify Worker Nodes

```bash
kubectl get nodes -o wide
```

Expected initial worker capacity:

```text
2 Ready worker nodes
```

### Step 4 – Verify System Pods

```bash
kubectl get pods -n kube-system
```

Verify that the required system components are running.

### Step 5 – Verify Node Details

```bash
kubectl describe nodes
```

Inspect:

- Node labels.
- Allocatable CPU and memory.
- Node conditions.
- Container runtime.
- Kubernetes version.

## 10. Pod Identity Validation

Verify the EKS Pod Identity associations:

```bash
aws eks list-pod-identity-associations \
  --cluster-name <CLUSTER_NAME> \
  --region us-east-2
```

Verify that the intended workload identities are associated with the correct Kubernetes namespaces and service accounts.

The VPC CNI, EBS CSI Driver, and AWS Load Balancer Controller must use their intended workload roles.

## 11. Application Namespace Preparation

The shared EKS architecture reserves the following namespaces:

```text
dev
stage
prod
cfn-demo
```

Create or validate the namespaces:

```bash
kubectl get namespaces
```

If the namespaces are not yet created, create them through the designated Kubernetes deployment configuration.

Do not treat namespace creation as completed merely because the EKS cluster is active.

## 12. Cost Monitoring

The project is intended for temporary practical sessions.

Important cost-bearing resources include:

| Resource | Cost Consideration |
|---|---|
| EKS Cluster | Cluster hourly charges |
| EC2 Worker Nodes | Instance runtime |
| NAT Gateway | Hourly and data processing charges |
| Elastic IP | Applicable public IPv4 charges |
| RDS | Instance runtime and storage |
| EBS | Provisioned storage |
| Load Balancer | Hourly and usage charges |
| ECR | Image storage |

### Cost Control Strategy

- Use a single NAT Gateway.
- Avoid unnecessary interface VPC endpoints.
- Use a small RDS instance.
- Keep EKS node capacity limited.
- Avoid leaving infrastructure running overnight.
- Monitor AWS Budgets.
- Destroy temporary resources after testing.

The configured AWS Budget notification is a monitoring alert, not a hard spending cap.

## 13. Cleanup and Infrastructure Destruction

The infrastructure is designed for temporary deployment and testing.

### Step 1 – Verify the Active Terraform Root

```bash
pwd
```

Expected directory:

```text
terraform/environments/shared
```

### Step 2 – Review Destruction Plan

```bash
terraform plan -destroy
```

Review every resource that Terraform proposes to destroy.

### Step 3 – Destroy Shared Infrastructure

Only after explicit approval:

```bash
terraform destroy
```

Do not execute this command against the bootstrap or GitHub OIDC Terraform roots.

### Step 4 – Verify AWS Resources

Verify that temporary infrastructure has been removed:

- EKS cluster.
- Managed node group.
- RDS database.
- NAT Gateway.
- Elastic IP association.
- VPC networking components.
- ECR repositories, after required images are removed.

### Step 5 – Verify Persistent Foundation

The following resources should remain:

- Terraform state S3 bucket.
- GitHub OIDC provider.
- GitHub Actions IAM roles and policies.
- AWS Budget.

### Important Cleanup Considerations

- ECR repositories have `force_delete = false`; delete images before destroying repositories.
- Ensure RDS deletion and snapshot behavior matches the configured policy.
- Check for leftover EBS volumes and load balancers.
- Confirm that NAT Gateway and associated Elastic IP resources have been removed.
- Verify the final AWS account resource inventory.

## 14. Troubleshooting Scenarios

### Scenario 1 – EKS Cluster Creation Failure

Possible causes:

- Incorrect subnet tags.
- Insufficient IAM permissions.
- Unsupported Kubernetes version.
- Incorrect cluster role configuration.
- Invalid subnet configuration.

Troubleshooting:

```bash
aws eks describe-cluster \
  --name <CLUSTER_NAME> \
  --region us-east-2
```

Inspect the EKS cluster status and associated error information.

### Scenario 2 – Managed Node Group Failure

Possible causes:

- Incorrect node IAM role.
- Invalid AMI.
- Incorrect bootstrap configuration.
- Private subnet connectivity problems.
- Insufficient EC2 capacity.

Troubleshooting:

```bash
aws eks describe-nodegroup \
  --cluster-name <CLUSTER_NAME> \
  --nodegroup-name <NODEGROUP_NAME> \
  --region us-east-2
```

Review the node group health issues and underlying EC2 instance status.

### Scenario 3 – Worker Nodes Not Joining the Cluster

Possible causes:

- Node bootstrap configuration errors.
- Security group restrictions.
- Missing node IAM permissions.
- DNS or networking issues.
- Incorrect cluster endpoint connectivity.

Troubleshooting:

- Inspect EC2 instance status.
- Review EKS node group health.
- Inspect node bootstrap logs where accessible.
- Verify cluster and node security groups.
- Verify private subnet connectivity.

### Scenario 4 – kubectl Access Denied

Possible causes:

- Operator IP is not in the EKS public access allowlist.
- Incorrect AWS identity.
- Missing EKS access permissions.
- Incorrect kubeconfig context.

Troubleshooting:

```bash
aws sts get-caller-identity
kubectl config current-context
kubectl get nodes
```

Verify the endpoint access configuration and authorized cluster access.

### Scenario 5 – RDS Creation Failure

Possible causes:

- Incorrect DB subnet group.
- Invalid engine version.
- Unsupported instance class.
- IAM or KMS permission problems.
- Invalid parameter configuration.

Troubleshooting:

```bash
aws rds describe-db-instances \
  --region us-east-2
```

Review the DB instance status and relevant events.

### Scenario 6 – Terraform State Lock

Possible causes:

- Concurrent Terraform operation.
- Interrupted deployment.
- Stale state lock.

Resolution:

- Identify active Terraform processes.
- Confirm that no operation is running.
- Inspect lock information.
- Release a stale lock only when safe.

### Scenario 7 – NAT Gateway Connectivity Failure

Possible causes:

- Missing route table association.
- Incorrect default route.
- NAT Gateway not available.
- Elastic IP or Internet Gateway issue.

Verify:

```bash
aws ec2 describe-nat-gateways \
  --region us-east-2
```

Then inspect VPC route tables.

### Scenario 8 – ECR Repository Deletion Failure

Possible cause:

The repository contains images and `force_delete` is disabled.

Verify images:

```bash
aws ecr list-images \
  --repository-name event-management-dev \
  --region us-east-2
```

Delete required images before destroying the repository.

## 15. Security Best Practices

- Use private subnets for EKS worker nodes.
- Keep RDS private.
- Restrict EKS public API access.
- Use IAM least privilege.
- Use Pod Identity for supported workloads.
- Encrypt EKS node volumes.
- Encrypt RDS storage.
- Enable ECR image scanning.
- Use immutable ECR tags.
- Protect Terraform state.
- Authenticate GitHub Actions using OIDC.
- Never commit secrets or state files.
- Review Terraform plans before applying.

## 16. Validation Checklist

| Validation | Expected Result |
|---|---|
| Terraform initialization | Successful |
| Terraform formatting | Passed |
| Terraform validation | Passed |
| Terraform plan | Reviewed |
| VPC | Available |
| Public subnets | 2 |
| Private application subnets | 2 |
| Private database subnets | 2 |
| NAT Gateway | Available |
| EKS cluster | ACTIVE |
| Managed node group | ACTIVE |
| Worker nodes | Ready |
| EKS add-ons | ACTIVE |
| Pod Identity associations | Configured |
| RDS | Available |
| RDS public accessibility | Disabled |
| ECR repositories | Available |
| kubectl connectivity | Successful |
| Cost monitoring | Active |
| Cleanup | Verified |

## 17. Practical Execution Status

| Activity | Status |
|---|---|
| Terraform module development | Completed |
| Terraform formatting | Passed |
| Terraform validation | Passed |
| Remote-state configuration | Completed |
| Historical Terraform plan | 55 additions, 0 changes, 0 destructions |
| AWS shared infrastructure deployment | Pending |
| AWS resource validation | Pending |
| Kubernetes connectivity testing | Pending |
| Application testing | Pending |
| Infrastructure cleanup | Pending |

Update this table only after the corresponding activity has actually been performed and verified.

## 18. Final Outcome

Upon successful completion, this practical will establish the AWS infrastructure foundation required for the Cloud Native Event Management Platform.

The resulting environment will provide:

- Secure AWS networking.
- Managed Kubernetes infrastructure.
- PostgreSQL database services.
- Container image repositories.
- Workload identity integration.
- Terraform-managed infrastructure lifecycle.

This foundation will support the next project stages, including GitOps deployment with Argo CD and observability using Prometheus and Grafana.

---

**Project:** Cloud Native Event Management Platform  
**Phase:** Phase 2 – AWS Cloud Infrastructure  
**Sub-project:** Project 1 – Terraform and GitHub Actions  
**Practical:** 03 – AWS Shared Infrastructure Deployment Using Terraform  
**AWS Region:** `us-east-2`  
**Last updated:** December 2026
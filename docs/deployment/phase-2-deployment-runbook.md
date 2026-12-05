# Phase 2 – AWS EKS Deployment Runbook

## Deployment target

- AWS account: 637131561898
- Region: us-east-2
- One shared VPC, EKS cluster and private PostgreSQL RDS instance
- Three namespaces: dev, stage, prod
- Three ECR repositories: event-management-dev, event-management-stage, event-management-prod
- GitHub Actions authentication: OIDC only; no static AWS access keys
- Infrastructure is temporary and must be destroyed after validation.

## Required GitHub configuration

Repository Variables in the `infra` environment:

- `UBUNTU_AMI_ID`: region-specific Ubuntu 24.04 EKS-optimized AMD64 AMI compatible with Kubernetes 1.37 and containing `/etc/eks/bootstrap.sh`
- `RDS_ENGINE_VERSION`: PostgreSQL engine version available in us-east-2
- `EKS_PUBLIC_ACCESS_CIDRS`: operator public IPv4 address in /32 notation

The GitHub Environments `infra`, `dev`, `stage`, and `prod` must exist. The OIDC trust policy permits deployments from `main` only.

## Ordered deployment procedure

### 0. Refresh the existing GitHub OIDC foundation once

The infra role's restricted Terraform state policy must include the GitHub OIDC state object as well as shared, DEV, STAGE and PROD. This PR updates that allow-list and the infra role's IAM/EKS permissions.

Because the current infra role policy may not yet permit reading its own GitHub OIDC state object, perform this one-time policy refresh using the same already-configured AWS administrator CLI identity that originally bootstrapped GitHub OIDC:

```bash
aws sts get-caller-identity
cd project-1-terraform-github-actions/terraform/environments/github-oidc
terraform init
terraform plan
terraform apply
```

Review the plan carefully. This step updates the existing OIDC role/policy foundation and state-access permissions; it does not create the VPC, EKS cluster, RDS, NAT Gateway or ALB. After it succeeds, subsequent Terraform workflows can use the restricted `infra` OIDC role to read the OIDC state.

### 1. Merge readiness PR

Merge the reviewed `deployment-readiness` branch into `main` after CI passes. Do not start shared AWS infrastructure before the OIDC foundation refresh succeeds.

### 2. Deploy shared infrastructure

Run **Deploy Shared AWS Infrastructure** from GitHub Actions with `apply=true`.

This creates the VPC/networking, IAM roles, EKS cluster and managed node group, EKS add-ons, RDS PostgreSQL, ECR repositories, and the AWS Load Balancer Controller.

The workflow installs AWS Load Balancer Controller Helm chart 3.6.3 after Terraform creates the cluster. Confirm its deployment is Ready.

### 3. Provision DEV, STAGE and PROD namespaces

Run **Provision DEV STAGE PROD EKS Environments** with `apply=true`.

The matrix is sequential. Each environment root creates its namespace, namespace-scoped deployer RBAC, EKS access entry, ECR push permissions, RDS Secrets Manager read permission, EKS describe permission, and RDS discovery permission.

### 4. Build, scan and push application images

Run **Application CI - Build, Scan and Push to ECR** three times, selecting one environment per run:

- dev
- stage
- prod

Record the full 40-character source commit SHA. Backend and frontend images are pushed with immutable tags `backend-<SHA>` and `frontend-<SHA>`.

A failed Trivy HIGH/CRITICAL gate blocks the push.

### 5. Deploy application to each environment

Run **Deploy Application to Amazon EKS** three times:

- environment: dev; image_tag: full 40-character SHA
- environment: stage; image_tag: same full SHA
- environment: prod; image_tag: same full SHA

The workflow uses the selected environment's OIDC role, obtains the RDS-managed master secret from Secrets Manager, creates/updates the namespace-scoped `rds-credentials` Kubernetes Secret, applies AWS manifests, waits for backend/frontend rollouts, and checks the frontend LoadBalancer hostname.

### 6. Validate

For each namespace verify:

- frontend and backend Deployments are available
- Pods are Ready
- `rds-credentials` exists without printing its values
- backend `/health` responds
- backend logs show successful database connection
- frontend LoadBalancer hostname is assigned
- application registration/login/events/bookings flows work

Use the frontend LoadBalancer hostname to test the app. Do not print or commit database passwords.

## Cost and cleanup

This is a temporary learning environment. RDS, NAT Gateway, EKS control plane, EC2 worker nodes, EBS volumes, load balancers, ECR images, and CloudWatch logs may incur charges.

After capturing evidence and test results:

1. Delete application Kubernetes resources and wait for frontend LoadBalancer deletion.
2. Run Terraform destroy for DEV, STAGE and PROD environment roots.
3. Run Terraform destroy for shared infrastructure.
4. Retain the Terraform state bucket and GitHub OIDC foundation unless explicitly approved for deletion.
5. Verify no EKS cluster, RDS instance, NAT Gateway, load balancer, or unattached EBS volume remains.

Do not destroy the shared infrastructure before deleting the environment roots.

## Important limitations / preflight gates

- The custom Ubuntu AMI must be verified against the selected EKS Kubernetes version and bootstrap script before apply.
- Confirm the shared GitHub Actions role has the required Terraform state S3 access and permissions to create EKS, VPC, IAM, RDS and ECR resources.
- Confirm the `infra` role is the EKS cluster creator/admin identity; the shared workflow uses it to install the cluster-scoped AWS Load Balancer Controller.
- The three environment Ingress resources join one shared ALB group and route by host: dev.event-platform.local, stage.event-platform.local, and prod.event-platform.local. Use the returned ALB hostname with the matching Host header until a real DNS zone is configured.
- Application deployment uses the RDS master credentials for this learning deployment. For production, create a least-privilege application database user and store its credentials separately.
- A successful Terraform plan does not prove AWS quota, AMI, add-on or service availability. Check these before apply.

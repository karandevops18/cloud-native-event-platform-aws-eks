# Practical 05 – End-to-End Validation and Infrastructure Cleanup

## 1. Practical Overview

This practical documents end-to-end infrastructure validation, Kubernetes and application integration testing, cost review, and cleanup of the AWS infrastructure deployed for the Cloud Native Event Management Platform.

The objective is to verify that the AWS components work together correctly and that temporary infrastructure can be safely removed after testing.

This practical follows Practical 04 – AWS Infrastructure Deployment.

**Important:** The procedures below describe the intended execution and verification process. Activities must only be marked completed after actual testing.

## 2. Objectives

- Verify AWS infrastructure health.
- Validate the EKS cluster and worker nodes.
- Verify Kubernetes system components.
- Validate Pod Identity associations.
- Test application-to-database connectivity.
- Verify ECR image availability.
- Validate application access through the load balancer.
- Review AWS costs.
- Destroy temporary infrastructure safely.
- Preserve the persistent Terraform and OIDC foundation.

## 3. Prerequisites

The following infrastructure should be deployed before this practical:

- VPC and networking.
- NAT Gateway.
- EKS cluster.
- Managed node group.
- EKS add-ons.
- RDS PostgreSQL.
- ECR repositories.
- IAM roles and Pod Identity associations.

### Required Tools

- AWS CLI v2.
- kubectl.
- Terraform.
- Helm, if required by application deployment.
- Docker, if required for image testing.

## 4. End-to-End Validation Architecture

```text
+-------------------------------+
| AWS Infrastructure            |
|                               |
| VPC / NAT / EKS / RDS / ECR   |
+---------------+---------------+
                |
                v
+-------------------------------+
| Kubernetes Validation         |
|                               |
| Cluster / Nodes / Add-ons     |
+---------------+---------------+
                |
                v
+-------------------------------+
| Application Deployment        |
|                               |
| DEV / STAGE / PROD            |
+---------------+---------------+
                |
                v
+-------------------------------+
| Integration Testing           |
|                               |
| Application / Database        |
+---------------+---------------+
                |
                v
+-------------------------------+
| External Access Testing       |
|                               |
| Load Balancer / HTTP          |
+---------------+---------------+
                |
                v
+-------------------------------+
| Cost Review and Cleanup       |
+-------------------------------+
```

## 5. AWS Infrastructure Health Checks

### Verify AWS Identity

```bash
aws sts get-caller-identity
```

Confirm that the correct AWS account and authorized identity are being used.

### Verify VPC

```bash
aws ec2 describe-vpcs \
  --region us-east-2 \
  --filters "Name=cidr-block,Values=10.20.0.0/16"
```

### Verify Subnets

```bash
aws ec2 describe-subnets \
  --region us-east-2 \
  --filters "Name=vpc-id,Values=<VPC_ID>"
```

### Verify NAT Gateway

```bash
aws ec2 describe-nat-gateways \
  --region us-east-2
```

Verify that the NAT Gateway is available and that the private application route tables use it.

## 6. EKS Cluster Validation

### Verify Cluster Status

```bash
aws eks describe-cluster \
  --name <CLUSTER_NAME> \
  --region us-east-2
```

Expected status:

```text
ACTIVE
```

### Configure kubectl

```bash
aws eks update-kubeconfig \
  --region us-east-2 \
  --name <CLUSTER_NAME>
```

### Verify Cluster Connectivity

```bash
kubectl cluster-info
```

### Verify Worker Nodes

```bash
kubectl get nodes -o wide
```

Expected initial capacity:

- 2 worker nodes.
- Both nodes in `Ready` status.

### Verify Namespaces

```bash
kubectl get namespaces
```

The planned application namespaces are:

- `dev`
- `stage`
- `prod`
- `cfn-demo`

### Verify System Pods

```bash
kubectl get pods -n kube-system
```

Inspect system components and investigate pods that are not ready.

### Verify EKS Add-ons

```bash
aws eks list-addons \
  --cluster-name <CLUSTER_NAME> \
  --region us-east-2
```

Confirm that required add-ons are active.

## 7. Pod Identity Validation

List Pod Identity associations:

```bash
aws eks list-pod-identity-associations \
  --cluster-name <CLUSTER_NAME> \
  --region us-east-2
```

Verify the intended workload associations:

- VPC CNI.
- EBS CSI Driver.
- AWS Load Balancer Controller.

Check the namespace, Kubernetes service account, and IAM role for each association.

## 8. ECR Validation

List repositories:

```bash
aws ecr describe-repositories \
  --region us-east-2
```

Expected repositories:

```text
event-management-dev
event-management-stage
event-management-prod
event-management-cfn-demo
```

List images:

```bash
aws ecr list-images \
  --repository-name event-management-dev \
  --region us-east-2
```

Verify that the expected application image tags or digests exist.

## 9. RDS Validation

Verify database status:

```bash
aws rds describe-db-instances \
  --region us-east-2
```

Validate:

- Database status is `available`.
- PostgreSQL engine version is correct.
- Instance class is `db.t4g.micro`.
- Allocated storage is 20 GiB.
- Public accessibility is disabled.
- The DB subnet group uses the intended private subnets.

### Database Connectivity

Application workloads should connect to RDS using the database endpoint and credentials retrieved securely.

Validate:

1. DNS resolution from the application environment.
2. Network connectivity on TCP port `5432`.
3. Database authentication.
4. Successful application database operations.

Never expose database passwords in terminal output, Kubernetes manifests, GitHub Actions logs, or screenshots.

## 10. Application Deployment Validation

Deploy the application using the Kubernetes configuration prepared for the project.

### Inspect Deployments

```bash
kubectl get deployments -A
```

### Inspect Pods

```bash
kubectl get pods -A -o wide
```

### Inspect Services

```bash
kubectl get services -A
```

### Inspect Events

```bash
kubectl get events -A \
  --sort-by=.metadata.creationTimestamp
```

### Inspect Application Logs

```bash
kubectl logs <POD_NAME> -n <NAMESPACE>
```

Validate:

- Deployment availability.
- Pod readiness.
- Service endpoints.
- Application startup logs.
- Database connection status.
- Application health endpoints.

## 11. Load Balancer and External Access Testing

If the AWS Load Balancer Controller and application ingress resources have been deployed, verify load balancer provisioning.

### Verify Ingress

```bash
kubectl get ingress -A
```

### Inspect Ingress Details

```bash
kubectl describe ingress <INGRESS_NAME> \
  -n <NAMESPACE>
```

### Verify AWS Load Balancers

```bash
aws elbv2 describe-load-balancers \
  --region us-east-2
```

Validate:

- Load balancer provisioning.
- Listener configuration.
- Target groups.
- Target health.
- Routing rules.
- Security group restrictions.

### HTTP Testing

After the application endpoint is provisioned:

```bash
curl -I https://<APPLICATION_DOMAIN>
```

The expected response depends on the application's configured health endpoint.

Do not mark external access as successful until the response has been verified.

## 12. End-to-End Application Test Cases

| Test ID | Test | Validation |
|---|---|---|
| E2E-01 | AWS infrastructure | Required resources available |
| E2E-02 | EKS cluster | Cluster ACTIVE |
| E2E-03 | Worker nodes | All expected nodes Ready |
| E2E-04 | EKS add-ons | Required add-ons active |
| E2E-05 | Pod Identity | Associations correct |
| E2E-06 | Application deployment | Pods Ready |
| E2E-07 | Database integration | PostgreSQL connectivity successful |
| E2E-08 | Application health | Health endpoint responds |
| E2E-09 | Load balancer | Targets healthy |
| E2E-10 | External access | Application reachable |
| E2E-11 | ECR | Required images accessible |
| E2E-12 | Application operations | Expected operations successful |

Record actual results and evidence for every test.

## 13. Troubleshooting Scenarios

### Scenario 1 – Worker Nodes Not Ready

Possible causes:

- Node bootstrap failure.
- Incorrect IAM role.
- Networking restrictions.
- Insufficient EC2 capacity.

Inspect:

```bash
kubectl describe nodes
```

Also inspect EKS node group health information.

### Scenario 2 – Pods in ImagePullBackOff

Possible causes:

- Incorrect image URI.
- Missing ECR image.
- Registry authentication issue.
- Node connectivity problem.

Inspect:

```bash
kubectl describe pod <POD_NAME> \
  -n <NAMESPACE>
```

### Scenario 3 – Application Cannot Connect to RDS

Possible causes:

- Incorrect database endpoint.
- Security group restrictions.
- Incorrect credentials.
- Database not ready.
- DNS or routing issue.

Verify database connectivity and security group rules.

### Scenario 4 – Load Balancer Provisioning Failure

Possible causes:

- AWS Load Balancer Controller failure.
- Missing Pod Identity permissions.
- Incorrect ingress configuration.
- Incorrect subnet tagging.

Inspect controller logs and Kubernetes events.

### Scenario 5 – Application Health Check Failure

Possible causes:

- Incorrect health endpoint.
- Application startup failure.
- Database connectivity issue.
- Incorrect target group health check.

Inspect application logs and target group health.

## 14. Cost Monitoring

This project uses temporary AWS infrastructure for hands-on practical sessions.

Review these cost-bearing resources:

- EKS cluster.
- EC2 worker nodes.
- NAT Gateway.
- Elastic IP.
- RDS instance.
- EBS volumes.
- Load balancers.
- ECR storage.

### Cost Review Procedure

1. Open AWS Billing and Cost Management.
2. Review current and estimated charges.
3. Inspect AWS Budget notifications.
4. Identify temporary resources that should be destroyed.
5. Ensure persistent foundation resources are excluded from cleanup.

The configured AWS Budget is a notification mechanism, not a hard spending limit.

## 15. Cleanup Preparation

Before destroying infrastructure:

1. Stop application traffic.
2. Collect required logs and screenshots.
3. Record test results.
4. Identify images that need retention.
5. Confirm the correct Terraform root.
6. Review the destruction plan.

### ECR Image Verification

```bash
aws ecr list-images \
  --repository-name event-management-dev \
  --region us-east-2
```

Delete only images that are no longer required.

Repeat for the other temporary repositories.

The repositories use `force_delete = false`, so they must be empty before Terraform can destroy them.

## 16. Terraform Infrastructure Destruction

Navigate to the shared Terraform root:

```bash
cd terraform/environments/shared
```

Verify the active directory:

```bash
pwd
```

Generate the destruction plan:

```bash
terraform plan -destroy
```

Review the complete plan.

Confirm that only the intended temporary infrastructure is included.

After explicit approval:

```bash
terraform destroy
```

**Never execute this cleanup against the bootstrap or GitHub OIDC roots.**

## 17. Post-Cleanup Validation

Verify that temporary resources have been removed.

### EKS

```bash
aws eks list-clusters \
  --region us-east-2
```

### RDS

```bash
aws rds describe-db-instances \
  --region us-east-2
```

### NAT Gateways

```bash
aws ec2 describe-nat-gateways \
  --region us-east-2
```

### ECR

```bash
aws ecr describe-repositories \
  --region us-east-2
```

Inspect remaining:

- EBS volumes.
- Elastic IP allocations.
- Load balancers.
- Target groups.
- Security groups.
- Network interfaces.
- Unused snapshots.
- Other billable resources.

Investigate unexpected remaining resources.

## 18. Persistent Foundation Verification

The following resources must remain intact:

| Resource | Expected State |
|---|---|
| Terraform S3 state bucket | Retained |
| GitHub OIDC provider | Retained |
| INFRA IAM role | Retained |
| DEV IAM role | Retained |
| STAGE IAM role | Retained |
| PROD IAM role | Retained |
| AWS Budget | Retained |

Verify that remote-state objects remain accessible.

Do not delete the state bucket or its state objects during routine shared infrastructure cleanup.

## 19. Final Validation Checklist

| Validation | Expected Result |
|---|---|
| EKS cluster | ACTIVE before cleanup |
| Worker nodes | Ready before cleanup |
| EKS add-ons | Healthy |
| Application deployment | Successful |
| Database connectivity | Successful |
| Load balancer health | Healthy |
| Application endpoint | Accessible |
| Integration tests | Passed |
| Cost review | Completed |
| Shared infrastructure destroy | Completed |
| Temporary AWS resources | Removed |
| Remote-state bucket | Retained |
| OIDC provider and roles | Retained |
| Unexpected billable resources | None |

## 20. Practical Execution Record

Update this table after performing the actual tests.

| Activity | Status | Evidence |
|---|---|---|
| AWS infrastructure validation | Pending | AWS CLI outputs |
| EKS cluster validation | Pending | Cluster details |
| Worker node validation | Pending | kubectl output |
| Application deployment | Pending | Deployment output |
| Database connectivity | Pending | Application test |
| Load balancer validation | Pending | Target health |
| End-to-end testing | Pending | Test results |
| Cost review | Pending | Billing evidence |
| Terraform destroy | Pending | Terraform output |
| Persistent resource verification | Pending | AWS CLI outputs |

## 21. Final Outcome

Successful completion of this practical confirms that:

- AWS infrastructure was validated.
- Kubernetes workloads were tested.
- Application and database integration was verified.
- External application access was tested.
- Temporary infrastructure was safely destroyed.
- Persistent Terraform and OIDC foundations were retained.

This completes the Project 1 AWS infrastructure deployment and validation lifecycle.

---

**Project:** Cloud Native Event Management Platform  
**Phase:** Phase 2 – AWS Cloud Infrastructure  
**Sub-project:** Project 1 – Terraform and GitHub Actions  
**Practical:** 05 – End-to-End Validation and Cleanup  
**AWS Region:** `us-east-2`  
**Last updated:** December 2026
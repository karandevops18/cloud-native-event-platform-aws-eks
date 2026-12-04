# Practical 01 – Terraform Bootstrap and Remote State Management

## 1. Practical Overview

This practical documents the Terraform bootstrap process and remote-state management for the Cloud Native Event Management Platform – Project 1.

The objective is to establish a centralized and persistent remote backend using Amazon S3 so that Terraform state can be securely stored and accessed by authorized Terraform execution environments.

### Environment Details

| Parameter | Value |
|---|---|
| Cloud Provider | AWS |
| AWS Region | `us-east-2` |
| Terraform Version | `1.17.2` |
| AWS Provider Version | `6.74.0` |
| State Storage | Amazon S3 |
| AWS Account ID | `637131561898` |
| State Bucket | `cloud-native-event-platform-tfstate-637131561898-us-east-2` |

## 2. Objectives

- Understand Terraform bootstrap architecture.
- Create and configure the remote-state foundation.
- Store Terraform state in an Amazon S3 bucket.
- Configure independent state keys for Terraform roots.
- Initialize Terraform with the remote backend.
- Validate remote-state access.
- Understand state security and recovery considerations.
- Document cleanup and operational best practices.

## 3. Architecture

### Remote-State Architecture

```text
+----------------------------------+
|       Terraform Execution       |
|                                  |
|  Local Ubuntu VM                 |
|  GitHub Actions (future use)     |
+----------------+-----------------+
                 |
                 | Terraform Commands
                 |
                 v
+----------------------------------+
|       Terraform Backend          |
|                                  |
|  Amazon S3                       |
|                                  |
|  Bucket:                         |
|  cloud-native-event-platform-     |
|  tfstate-637131561898-us-east-2  |
+----------------+-----------------+
                 |
                 | State Storage
                 |
        +--------+---------+
        |                  |
        v                  v
+---------------+  +----------------+
| GitHub OIDC   |  | Shared Infra    |
| State         |  | State           |
+---------------+  +----------------+
```

### State Key Design

The project maintains separate state files for independent Terraform roots.

| Terraform Root | State Key |
|---|---|
| GitHub OIDC | `cloud-native-event-platform/github-oidc/terraform.tfstate` |
| Shared Infrastructure | `cloud-native-event-platform/shared/terraform.tfstate` |

This separation prevents independent Terraform configurations from unintentionally managing the same state file.

## 4. Prerequisites

Before starting, ensure the following tools and configurations are available.

### Required Tools

- Ubuntu Linux environment
- Terraform CLI
- AWS CLI v2
- AWS account access
- IAM permissions for the required bootstrap and state operations

### Verify Terraform

```bash
terraform version
```

Expected version:

```text
Terraform v1.17.2
```

### Verify AWS CLI

```bash
aws --version
```

### Verify AWS Identity

```bash
aws sts get-caller-identity
```

Expected account:

```text
637131561898
```

Verify the active AWS region:

```bash
aws configure get region
```

Expected region:

```text
us-east-2
```

If the CLI is not configured for the project region, specify the region explicitly in AWS commands or configure the intended default region.

## 5. Terraform Bootstrap Structure

Location:

```text
terraform/
└── bootstrap/
```

The bootstrap configuration is responsible for provisioning the remote-state foundation.

The bootstrap Terraform configuration should be executed using local state initially because the remote backend does not exist until the bootstrap resources have been created.

### Important Concept

Terraform cannot initialize an S3 backend that does not exist yet.

Therefore, the bootstrap root is initialized locally first. After the S3 bucket is created, the other Terraform roots can use it as their remote backend.

## 6. Remote-State S3 Configuration

### S3 Bucket Details

| Configuration | Value |
|---|---|
| Bucket name | `cloud-native-event-platform-tfstate-637131561898-us-east-2` |
| Region | `us-east-2` |
| Purpose | Terraform remote-state storage |
| Lifecycle | Persistent |
| Access | Authorized IAM principals only |

### Recommended Security Controls

The remote-state bucket should use:

- S3 Block Public Access.
- Bucket versioning.
- Server-side encryption.
- Restricted IAM access.
- TLS-only access.
- No public bucket policy.
- No state files committed to GitHub.

These controls should be verified against the actual bucket configuration.

## 7. Terraform Backend Configuration

The S3 backend is configured independently in each Terraform root.

### GitHub OIDC Backend

State key:

```hcl
key = "cloud-native-event-platform/github-oidc/terraform.tfstate"
```

Example backend configuration:

```hcl
terraform {
  backend "s3" {
    bucket       = "cloud-native-event-platform-tfstate-637131561898-us-east-2"
    key          = "cloud-native-event-platform/github-oidc/terraform.tfstate"
    region       = "us-east-2"
    encrypt      = true
    use_lockfile = true
  }
}
```

### Shared Infrastructure Backend

State key:

```hcl
key = "cloud-native-event-platform/shared/terraform.tfstate"
```

Example backend configuration:

```hcl
terraform {
  backend "s3" {
    bucket       = "cloud-native-event-platform-tfstate-637131561898-us-east-2"
    key          = "cloud-native-event-platform/shared/terraform.tfstate"
    region       = "us-east-2"
    encrypt      = true
    use_lockfile = true
  }
}
```

**Configuration note:** These are reference examples. Preserve the backend configuration already present in the repository. The `use_lockfile` setting uses S3-native state locking and must match the Terraform version and backend implementation being used.

## 8. Terraform Initialization

### Step 1 – Navigate to Bootstrap

```bash
cd terraform/bootstrap
```

### Step 2 – Initialize Terraform

```bash
terraform init
```

The bootstrap root should use local state during initial creation.

### Step 3 – Validate Configuration

```bash
terraform fmt -check
terraform validate
```

### Step 4 – Review Execution Plan

```bash
terraform plan
```

Review the proposed resources before creating the remote-state foundation.

### Step 5 – Apply Bootstrap Configuration

Only after reviewing the plan and receiving explicit approval:

```bash
terraform apply
```

The bootstrap configuration should create the S3 state bucket and its required security settings.

**Operational note:** Do not run this command again if the bootstrap resources already exist and are managed by the current configuration. Verify the existing state and infrastructure first.

## 9. Verify the S3 State Bucket

Set the bucket name:

```bash
BUCKET="cloud-native-event-platform-tfstate-637131561898-us-east-2"
REGION="us-east-2"
```

### Verify Bucket Access

```bash
aws s3api head-bucket \
  --bucket "$BUCKET" \
  --region "$REGION"
```

A successful command returns no output and exits with status code zero.

### Verify Bucket Region

```bash
aws s3api get-bucket-location \
  --bucket "$BUCKET"
```

### Verify Versioning

```bash
aws s3api get-bucket-versioning \
  --bucket "$BUCKET"
```

Expected configuration:

```json
{
  "Status": "Enabled"
}
```

### Verify Encryption

```bash
aws s3api get-bucket-encryption \
  --bucket "$BUCKET"
```

### Verify Public Access Block

```bash
aws s3api get-public-access-block \
  --bucket "$BUCKET"
```

### Verify Bucket Contents

```bash
aws s3 ls "s3://$BUCKET/" --recursive
```

The command lists objects stored in the remote-state bucket.

Do not display or share actual Terraform state contents in public logs or screenshots.

## 10. Initialize Terraform Roots with Remote State

After the S3 backend is available, initialize the independent Terraform roots.

### GitHub OIDC Root

```bash
cd terraform/environments/github-oidc
terraform init
terraform validate
```

### Shared Infrastructure Root

```bash
cd terraform/environments/shared
terraform init
terraform validate
```

If backend configuration has changed, Terraform may ask whether to migrate or reconfigure state.

Use `terraform init -migrate-state` only when an intentional state migration is required and the existing state has been backed up and reviewed.

Use `terraform init -reconfigure` only when the backend configuration should be reinitialized without migrating existing state.

Never choose either option blindly.

## 11. Verify Remote-State Objects

After the Terraform roots have written state, inspect the expected object keys:

```bash
aws s3 ls \
  "s3://$BUCKET/cloud-native-event-platform/" \
  --recursive
```

Expected state key paths:

```text
cloud-native-event-platform/github-oidc/terraform.tfstate
cloud-native-event-platform/shared/terraform.tfstate
```

S3-native lock files may also appear during Terraform operations using S3 lockfile support. They are operational lock objects and should not be manually deleted while Terraform operations may be active.

## 12. State Management Commands

| Command | Purpose |
|---|---|
| `terraform state list` | Lists managed resources |
| `terraform state show RESOURCE` | Displays a resource from state |
| `terraform state pull` | Reads current state |
| `terraform state mv` | Moves resource addresses |
| `terraform state rm` | Removes a resource from state without destroying it |
| `terraform refresh` | Legacy refresh command; prefer planning with refresh |
| `terraform plan -refresh-only` | Reviews state refresh changes |
| `terraform force-unlock` | Manually releases a lock when safe |

### Important State Safety Rules

- Never manually edit a state file.
- Never delete a state object to resolve a Terraform error.
- Never use `terraform state rm` as a substitute for resource destruction.
- Back up state before performing state surgery.
- Verify the correct backend and workspace before running state commands.
- Do not force-unlock a state unless you have confirmed that no active Terraform operation owns the lock.

## 13. Troubleshooting Scenarios

### Scenario 1 – S3 Bucket Not Found

**Error example:**

```text
NoSuchBucket
```

**Possible causes:**

- Incorrect bucket name.
- Incorrect AWS account.
- Wrong region.
- Bootstrap was not completed.

**Troubleshooting:**

```bash
aws sts get-caller-identity
aws s3api head-bucket --bucket "$BUCKET"
```

Verify the account, bucket name, and region.

### Scenario 2 – Access Denied

**Error example:**

```text
AccessDenied
```

**Possible causes:**

- Missing S3 permissions.
- Incorrect IAM role.
- Bucket policy restriction.
- KMS permissions missing when using a customer-managed KMS key.

**Resolution:**

Review the IAM identity policies, bucket policy, and encryption configuration.

### Scenario 3 – Terraform Backend Initialization Failure

**Possible causes:**

- Incorrect backend configuration.
- S3 bucket unavailable.
- Missing S3 permissions.
- Incorrect state key.
- Lockfile permission problems.

**Resolution:**

```bash
terraform init
```

Verify the backend settings and IAM permissions before attempting reinitialization.

### Scenario 4 – State Lock Error

**Error example:**

```text
Error acquiring the state lock
```

**Possible causes:**

- Another Terraform process is running.
- An earlier operation terminated unexpectedly.
- A stale lock exists.

**Resolution:**

1. Identify the active Terraform process.
2. Confirm whether another deployment is running.
3. Inspect the lock information.
4. Release a stale lock only after verifying that no operation is active.

### Scenario 5 – State Object Missing

**Possible causes:**

- Incorrect state key.
- Wrong backend configuration.
- State migration was incomplete.
- State object was removed.

**Resolution:**

Inspect the S3 bucket and object versions. Recover state only after determining which version is authoritative.

Do not create a replacement state by running an apply against infrastructure that may already be managed elsewhere.

## 14. Security Best Practices

- Keep the S3 bucket private.
- Enable versioning.
- Enable server-side encryption.
- Restrict access to authorized IAM principals.
- Enforce TLS for S3 requests.
- Do not store AWS credentials in Terraform files.
- Do not commit state files to GitHub.
- Protect state access through least-privilege IAM policies.
- Use GitHub OIDC for CI/CD authentication.
- Avoid exposing state outputs in workflow logs.

Terraform state can contain sensitive values even when variables are marked sensitive.

## 15. Cost Considerations

The remote-state S3 bucket is retained as a persistent foundation.

Potential charges include:

- S3 storage.
- S3 requests.
- Versioned object storage.
- Additional backup or replication services, if configured.

The bucket itself is generally inexpensive for a small Terraform project, but old state versions can accumulate over time.

Review storage and version-retention requirements periodically.

## 16. Cleanup and Retention

### Temporary Infrastructure

The following resources belong to the temporary deployment lifecycle and may be destroyed after project testing:

- EKS cluster and managed nodes.
- VPC and networking components.
- NAT Gateway and Elastic IP.
- RDS instance.
- ECR repositories, after required images are removed.
- Other temporary application infrastructure.

### Persistent Foundation

The following resources are intended to remain:

- Terraform remote-state S3 bucket.
- GitHub OIDC identity provider.
- GitHub Actions IAM roles and required policies.
- AWS Budget.

**Never destroy the remote-state bucket as part of routine application infrastructure cleanup.**

The bootstrap root must be handled separately from the temporary shared-infrastructure root.

## 17. Validation Checklist

| Validation | Expected Result |
|---|---|
| Terraform CLI | Version 1.17.2 |
| AWS CLI | Version 2 |
| AWS identity | Correct account |
| AWS region | us-east-2 |
| S3 bucket | Available |
| Bucket versioning | Enabled |
| Bucket encryption | Configured |
| Public access block | Enabled |
| GitHub OIDC state key | Correct path |
| Shared state key | Correct path |
| Terraform initialization | Successful |
| Terraform validation | Successful |
| State separation | Independent keys |

## 18. Practical Completion Status

| Activity | Status |
|---|---|
| Bootstrap configuration | Implemented |
| S3 remote-state bucket | Configured |
| GitHub OIDC state key | Configured |
| Shared infrastructure state key | Configured |
| Terraform initialization | Previously completed |
| Terraform validation | Previously passed |
| Remote-state verification | To be recorded from final verification |

Record the actual command outputs and execution date before marking any pending validation as completed.

---

**Project:** Cloud Native Event Management Platform  
**Phase:** Phase 2 – AWS Cloud Infrastructure  
**Sub-project:** Project 1 – Terraform and GitHub Actions  
**Practical:** 01 – Terraform Bootstrap and Remote State Management  
**AWS Region:** `us-east-2`  
**Last updated:** December 2026
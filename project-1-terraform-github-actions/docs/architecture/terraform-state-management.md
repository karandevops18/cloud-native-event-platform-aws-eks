# Terraform State Management Architecture

## 1. Overview

This document describes the remote-state architecture and state management strategy used by the Cloud Native Event Management Platform – Project 1.

Terraform state maintains the mapping between Terraform configuration and actual AWS resources.

The project uses Amazon S3 as the remote backend to maintain Terraform state independently for different Terraform root configurations.

## 2. Objectives

- Understand Terraform state and its purpose.
- Implement centralized remote-state storage.
- Maintain independent state files for Terraform roots.
- Protect state files against accidental loss.
- Understand state locking and concurrent execution.
- Establish state security and recovery practices.

## 3. Remote-State Architecture

### Architecture Diagram

```text
+-----------------------------------+
| Terraform Execution Environments |
|                                   |
| Ubuntu VM / GitHub Actions        |
+----------------+------------------+
                 |
                 v
+-----------------------------------+
| Terraform S3 Backend              |
|                                   |
| cloud-native-event-platform-      |
| tfstate-637131561898-us-east-2    |
+----------------+------------------+
                 |
          +------+------+
          |             |
          v             v
+----------------+  +----------------+
| GitHub OIDC    |  | Shared Infra    |
| State          |  | State           |
+----------------+  +----------------+
```

## 4. S3 Remote-State Configuration

| Parameter | Value |
|---|---|
| Backend | Amazon S3 |
| Bucket | `cloud-native-event-platform-tfstate-637131561898-us-east-2` |
| Region | `us-east-2` |
| Encryption | Enabled through backend configuration |
| State Storage | Remote |
| Bucket Lifecycle | Persistent |

The bucket is retained independently of temporary application infrastructure.

## 5. Terraform State Separation

The project uses independent Terraform roots.

| Terraform Root | State Key |
|---|---|
| Bootstrap | Local state during initial bootstrap |
| GitHub OIDC | `cloud-native-event-platform/github-oidc/terraform.tfstate` |
| Shared Infrastructure | `cloud-native-event-platform/shared/terraform.tfstate` |

Separate state keys ensure that independent Terraform configurations do not unintentionally manage the same state.

## 6. Backend Configuration

### GitHub OIDC Backend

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

These are reference configurations. The backend blocks present in the repository are authoritative.

`use_lockfile = true` enables S3-native state locking when configured and supported by the Terraform backend.

## 7. State Locking

State locking prevents multiple Terraform operations from modifying the same state simultaneously.

With S3-native locking enabled, Terraform uses a lock object associated with the state key.

Benefits:

- Prevents concurrent state modifications.
- Reduces the risk of state corruption.
- Protects deployments from conflicting Terraform operations.

Never manually delete a lock object while an active Terraform operation may be using it.

## 8. State Versioning and Recovery

S3 bucket versioning provides historical object versions.

Benefits include:

- Recovery from accidental state overwrites.
- Protection against accidental deletion.
- Historical state inspection.

Recovery must be performed carefully because restoring an old state version may cause Terraform state to become inconsistent with actual AWS infrastructure.

Before restoring state:

1. Stop concurrent Terraform operations.
2. Identify the correct state key.
3. Inspect available S3 object versions.
4. Back up the current state.
5. Determine the correct recovery version.
6. Validate the recovered state against actual infrastructure.

## 9. State Security

Terraform state may contain sensitive information.

Required security practices:

- Enable S3 Block Public Access.
- Enable bucket versioning.
- Enable server-side encryption.
- Restrict S3 permissions through IAM.
- Enforce TLS for S3 access.
- Never commit state files to GitHub.
- Never expose state contents in CI/CD logs.
- Restrict access to authorized Terraform execution roles.

Sensitive Terraform outputs should also be protected.

## 10. Terraform State Commands

| Command | Purpose |
|---|---|
| `terraform state list` | Lists resources tracked in state |
| `terraform state show RESOURCE` | Inspects a resource |
| `terraform state pull` | Retrieves current state |
| `terraform state mv` | Moves resource addresses |
| `terraform state rm` | Removes a resource from state |
| `terraform plan -refresh-only` | Reviews state refresh changes |
| `terraform force-unlock` | Releases a stale lock when safe |

State modification commands should only be used after understanding their impact.

## 11. Backend Initialization

GitHub OIDC root:

```bash
cd terraform/environments/github-oidc
terraform init
```

Shared infrastructure root:

```bash
cd terraform/environments/shared
terraform init
```

Verify state access:

```bash
terraform state list
```

The output should represent resources tracked by the selected Terraform root.

## 12. State Ownership

| Resource Category | Owner |
|---|---|
| Remote-state S3 bucket | Bootstrap |
| GitHub OIDC provider and roles | GitHub OIDC root |
| VPC and networking | Shared root |
| EKS and managed nodes | Shared root |
| RDS | Shared root |
| ECR repositories | Shared root |

Project 2 CloudFormation must not manage Terraform-owned infrastructure.

## 13. Persistent and Temporary Resources

### Persistent Foundation

- S3 remote-state bucket.
- GitHub OIDC provider.
- GitHub Actions IAM roles and policies.
- AWS Budget.

### Temporary Infrastructure

- VPC and networking.
- NAT Gateway.
- EKS cluster.
- Managed node group.
- RDS instance.
- ECR repositories.
- Other temporary application resources.

The shared infrastructure state must be preserved until its associated AWS resources have been safely destroyed and the state has been verified.

## 14. Operational Best Practices

- Use separate state keys for independent roots.
- Always initialize the correct Terraform root.
- Review execution plans before applying.
- Avoid concurrent Terraform operations on the same state.
- Back up state before manual modifications.
- Keep remote-state infrastructure persistent.
- Use least-privilege IAM access.
- Never delete state as a cleanup shortcut.

## 15. Validation Checklist

| Validation | Expected Result |
|---|---|
| S3 backend bucket | Available |
| Backend region | `us-east-2` |
| GitHub OIDC state key | Correct |
| Shared state key | Correct |
| State versioning | Enabled |
| Encryption | Configured |
| Public access block | Enabled |
| State locking | Configured as intended |
| IAM access | Restricted |
| State files in Git | Not present |

---

**Project:** Cloud Native Event Management Platform  
**Phase:** Phase 2 – AWS Cloud Infrastructure  
**Document:** Terraform State Management Architecture  
**Last updated:** December 2026
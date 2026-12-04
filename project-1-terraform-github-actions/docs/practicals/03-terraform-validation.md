# Practical 03 – Terraform Validation, Planning and CI

## 1. Practical Overview

This practical documents Terraform code formatting, initialization, validation, execution planning, and automated CI checks for the Cloud Native Event Management Platform.

The objective is to ensure that Terraform configurations are correctly formatted, syntactically valid, and ready for controlled AWS infrastructure deployment.

The project uses GitHub Actions to automate Terraform formatting and validation across configured Terraform roots.

### Environment Details

| Parameter | Value |
|---|---|
| Terraform Version | `1.17.2` |
| AWS Provider Version | `6.74.0` |
| AWS Region | `us-east-2` |
| CI Platform | GitHub Actions |
| Repository | `cloud-native-event-platform-aws-eks` |
| Validation Workflow | `terraform-ci.yml` |

## 2. Objectives

- Understand Terraform formatting.
- Initialize Terraform configurations.
- Validate Terraform root configurations and reusable modules.
- Understand Terraform execution plans.
- Automate validation through GitHub Actions.
- Identify common Terraform validation errors.
- Establish a repeatable pre-deployment validation process.

## 3. Terraform Project Structure

The project contains three primary Terraform roots:

```text
terraform/
├── bootstrap/
│
├── environments/
│   ├── github-oidc/
│   └── shared/
│
└── modules/
    ├── ecr/
    ├── eks/
    ├── github-oidc/
    ├── iam/
    ├── network/
    └── rds/
```

### Terraform Root Responsibilities

| Root | Responsibility |
|---|---|
| Bootstrap | Remote-state foundation |
| GitHub OIDC | OIDC provider and IAM deployment roles |
| Shared | VPC, EKS, RDS, ECR and supporting IAM |

### Reusable Modules

Each module encapsulates a specific infrastructure responsibility and is validated independently.

## 4. Terraform Formatting

Terraform formatting ensures consistent HCL structure across the repository.

### Check Formatting

Run from the Project 1 directory:

```bash
terraform fmt -check -recursive terraform/
```

Expected result:

- No formatting errors.
- Exit status `0`.

### Automatically Format Files

If formatting corrections are required:

```bash
terraform fmt -recursive terraform/
```

Then inspect the changes:

```bash
git diff -- terraform/
```

Re-run the formatting check after corrections.

## 5. Terraform Initialization

Terraform initialization downloads required providers and prepares the working directory.

### Bootstrap Root

```bash
cd terraform/bootstrap
terraform init
```

### GitHub OIDC Root

```bash
cd terraform/environments/github-oidc
terraform init
```

### Shared Infrastructure Root

```bash
cd terraform/environments/shared
terraform init
```

### Module Initialization

Reusable modules can be initialized independently without configuring a remote backend:

```bash
cd terraform/modules/network
terraform init -backend=false
```

Repeat for:

- `terraform/modules/iam`
- `terraform/modules/eks`
- `terraform/modules/rds`
- `terraform/modules/ecr`
- `terraform/modules/github-oidc`

**Note:** Backend initialization differs between the bootstrap root and remote-backend roots. Preserve the existing backend configuration and state ownership.

## 6. Terraform Validation

Terraform validation checks configuration syntax and internal consistency.

Run from each Terraform root or initialized module directory:

```bash
terraform validate
```

Example:

```bash
cd terraform/environments/shared
terraform validate
```

For an individual module:

```bash
cd terraform/modules/network
terraform init -backend=false
terraform validate
```

Repeat validation for all configured roots and modules.

### Important Distinction

`terraform validate` does not confirm:

- That AWS resources can actually be created.
- That the executing IAM identity has sufficient permissions.
- That an AMI or instance type is currently available.
- That AWS service quotas are sufficient.
- That a Terraform plan is safe to apply.

These require additional checks and an execution plan.

## 7. Terraform Provider and Lock File Validation

The project uses `.terraform.lock.hcl` files to record selected provider versions and checksums.

Inspect the lock files:

```bash
find terraform -name ".terraform.lock.hcl" -print
```

The lock files should be tracked in Git.

Verify Git tracking:

```bash
git status --short
```

Do not delete lock files as a routine troubleshooting measure.

Provider upgrades should be intentional and validated across affected Terraform roots.

## 8. Terraform Execution Plan

Terraform plan previews proposed infrastructure changes without applying them.

Navigate to the shared root:

```bash
cd terraform/environments/shared
```

Generate a plan:

```bash
terraform plan
```

### Previous Project Plan

The project previously generated a saved plan using:

```bash
terraform plan \
  -var='eks_public_access_cidrs=["106.214.3.244/32"]' \
  -out=tfplan
```

Previously recorded result:

| Operation | Count |
|---|---:|
| Add | 55 |
| Change | 0 |
| Destroy | 0 |

This is a historical plan result. It does not confirm that the resources were deployed.

### Inspect a Saved Plan

```bash
terraform show tfplan
```

### Review the Plan

Pay particular attention to:

- VPC and subnet creation.
- NAT Gateway and Elastic IP.
- IAM roles and policies.
- EKS cluster and node group.
- RDS instance and subnet group.
- ECR repositories.
- Security group rules.
- Encryption and public access settings.
- Resource destruction or replacement.

### Apply a Saved Plan

Only after reviewing the plan and receiving explicit approval:

```bash
terraform apply tfplan
```

Do not apply an old plan after material configuration or infrastructure changes. Generate and review a fresh plan instead.

## 9. GitHub Actions Terraform CI

Workflow location:

```text
.github/workflows/terraform-ci.yml
```

The workflow automates formatting and validation.

### Workflow Responsibilities

1. Checkout repository.
2. Set up Terraform.
3. Check Terraform formatting.
4. Initialize configured Terraform roots.
5. Validate Terraform configurations.
6. Report job results.

### Workflow Triggers

The workflow is configured for:

- Pull requests affecting Terraform files or workflow files.
- Pushes affecting Terraform files or workflow files.
- Manual execution through `workflow_dispatch`.

### Terraform Formatting Job

The formatting job runs:

```bash
terraform fmt -check -recursive project-1-terraform-github-actions/terraform
```

### Terraform Validation Job

The validation job uses a matrix of configured Terraform roots.

For each root, it runs:

```bash
terraform init -backend=false -input=false
terraform validate
```

This permits syntax and configuration validation without requiring AWS resource deployment.

The exact matrix entries and paths in the workflow are authoritative.

## 10. GitHub Actions Permissions

The Terraform validation workflow uses:

```yaml
permissions:
  contents: read
```

Read-only repository permissions are sufficient for formatting and backend-disabled validation.

AWS deployment credentials are not required for these validation jobs.

The separate AWS OIDC workflow uses `id-token: write` because it requests an OIDC token to authenticate with AWS.

## 11. Execute Terraform CI

Open the GitHub repository:

`https://github.com/karandevops18/cloud-native-event-platform-aws-eks`

Navigate to:

`Actions → Terraform CI`

Inspect:

- Workflow trigger.
- Formatting job.
- Terraform validation matrix.
- Initialization output.
- Validation output.
- Final workflow status.

A successful workflow confirms that the configured formatting and validation jobs have passed.

## 12. YAML Validation

Workflow YAML should be checked for valid syntax.

If PyYAML is installed:

```bash
python3 -c "import yaml; print('PyYAML available')"
```

A YAML parser can identify syntax errors, but it does not fully validate GitHub Actions expressions, workflow semantics, or execution behavior.

The actual GitHub Actions run remains an important validation step.

## 13. Git Repository Validation

Before committing changes, inspect the working tree.

### Check Working Tree

```bash
git status --short
```

### Check Whitespace Errors

```bash
git diff --check
```

### Inspect Changes

```bash
git diff
```

### Inspect Staged Changes

```bash
git diff --cached --check
git diff --cached --stat
```

Ensure that no sensitive files are staged.

Files that must not be committed include:

- Terraform state files.
- Saved Terraform plans.
- Local secret files.
- Real `terraform.tfvars` files containing private configuration.

The example variables file should remain available as `terraform.tfvars.example`.

## 14. Previously Recorded Validation Results

The following checks were previously completed successfully:

| Validation | Recorded Result |
|---|---|
| Terraform formatting | Passed |
| Terraform module initialization | Passed |
| Terraform module validation | Passed |
| Terraform root validation | Passed |
| Terraform CI YAML syntax | Passed |
| Git whitespace checks | Passed |
| Historical shared infrastructure plan | 55 additions, 0 changes, 0 destructions |

These are historical results. Repeat the relevant checks after subsequent code changes.

## 15. Troubleshooting Scenarios

### Scenario 1 – Terraform Formatting Failure

Possible error:

```text
Terraform files are not properly formatted
```

Resolution:

```bash
terraform fmt -recursive terraform/
```

Review the changes and rerun the formatting check.

### Scenario 2 – Terraform Initialization Failure

Possible causes:

- Provider download failure.
- Incorrect backend configuration.
- Missing AWS permissions.
- Provider version constraint conflicts.

Resolution:

Inspect the error and verify the backend and provider configuration.

Do not delete remote state or lock files as a generic fix.

### Scenario 3 – Terraform Validation Failure

Possible causes:

- Missing required variables.
- Invalid resource arguments.
- Incorrect resource references.
- Missing module outputs or inputs.
- HCL syntax errors.

Resolution:

Correct the reported configuration and rerun:

```bash
terraform validate
```

### Scenario 4 – Provider Version Conflict

Possible causes:

- Incompatible provider constraints.
- Inconsistent lock files.
- Different provider requirements between modules.

Resolution:

Review the provider constraints and update provider selections intentionally.

### Scenario 5 – Terraform Plan Failure

Possible causes:

- Insufficient AWS permissions.
- Invalid AMI ID.
- Unsupported instance type.
- Incorrect subnet references.
- Remote-state access failure.
- Wrong AWS region.

Resolution:

Identify the failing resource or data source and verify the relevant AWS configuration.

### Scenario 6 – GitHub Actions CI Failure

Possible causes:

- Incorrect workflow path filters.
- Incorrect Terraform root path.
- Missing configuration files.
- Formatting errors.
- Initialization or validation errors.

Resolution:

Inspect the failed job logs and reproduce the failing command locally.

## 16. Security and Best Practices

- Keep `.terraform.lock.hcl` files tracked.
- Never commit Terraform state.
- Never commit saved Terraform plan files.
- Keep actual local variable files out of Git.
- Maintain a safe `terraform.tfvars.example`.
- Use backend-disabled initialization for module validation.
- Review execution plans before applying.
- Use OIDC for AWS deployment workflows.
- Keep CI permissions minimal.
- Do not expose sensitive values in workflow logs.

## 17. Validation Checklist

| Check | Expected Result |
|---|---|
| Terraform version | Correct |
| Formatting | Passed |
| Root initialization | Successful |
| Module initialization | Successful |
| Root validation | Passed |
| Module validation | Passed |
| Provider lock files | Tracked |
| Terraform CI workflow | Passed |
| Git diff check | Passed |
| Sensitive files staged | None |
| Terraform execution plan | Reviewed |

## 18. Practical Completion Status

| Activity | Status |
|---|---|
| Terraform formatting | Previously passed |
| Terraform initialization | Previously passed |
| Module validation | Previously passed |
| Root validation | Previously passed |
| GitHub Actions Terraform CI | Created and validated |
| Historical infrastructure plan | Generated |
| Final pre-deployment validation | To be repeated after final code review |

---

**Project:** Cloud Native Event Management Platform  
**Phase:** Phase 2 – AWS Cloud Infrastructure  
**Sub-project:** Project 1 – Terraform and GitHub Actions  
**Practical:** 03 – Terraform Formatting, Validation and CI  
**AWS Region:** `us-east-2`  
**Last updated:** December 2026
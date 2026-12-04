# Practical 02 – GitHub Actions AWS OIDC Implementation

## 1. Practical Overview

This practical documents the implementation and validation of OpenID Connect (OIDC) authentication between GitHub Actions and AWS IAM.

The objective is to allow GitHub Actions workflows to access AWS resources by assuming IAM roles using short-lived credentials issued through AWS Security Token Service (STS).

The implementation avoids long-lived AWS IAM access keys.

### Environment Details

| Parameter | Value |
|---|---|
| GitHub Repository | `karandevops18/cloud-native-event-platform-aws-eks` |
| AWS Account ID | `637131561898` |
| AWS Region | `us-east-2` |
| OIDC Provider | `token.actions.githubusercontent.com` |
| Authentication | OpenID Connect |
| Credential Service | AWS STS |
| Terraform Version | `1.17.2` |

## 2. Objectives

- Understand GitHub Actions OIDC authentication.
- Configure an AWS IAM OIDC identity provider.
- Create environment-specific IAM deployment roles.
- Configure IAM trust policies.
- Restrict role assumption to the intended GitHub repository.
- Configure GitHub Environments.
- Enable production deployment approvals.
- Authenticate GitHub Actions with AWS.
- Validate the assumed AWS identity.
- Understand common OIDC authentication failures.

## 3. Prerequisites

Before starting, ensure the following are available:

- AWS account access.
- GitHub personal repository.
- Terraform CLI.
- AWS CLI v2.
- AWS IAM permissions.
- Existing Terraform OIDC configuration.
- GitHub Actions workflow permissions.

### Verify AWS Identity

```bash
aws sts get-caller-identity
```

Confirm the account:

```text
637131561898
```

### Verify Terraform

```bash
terraform version
```

### Verify AWS Region

```bash
aws configure get region
```

Expected region:

```text
us-east-2
```

## 4. OIDC Authentication Architecture

### Authentication Flow

```text
+----------------------------------+
| GitHub Repository                |
|                                  |
| cloud-native-event-platform-     |
| aws-eks                          |
+----------------+-----------------+
                 |
                 | GitHub Actions Workflow
                 |
                 v
+----------------------------------+
| GitHub OIDC Provider             |
|                                  |
| token.actions.githubusercontent |
| .com                             |
+----------------+-----------------+
                 |
                 | OIDC Identity Token
                 |
                 v
+----------------------------------+
| AWS Security Token Service       |
|                                  |
| AssumeRoleWithWebIdentity        |
+----------------+-----------------+
                 |
                 | IAM Trust Policy Validation
                 |
                 v
+----------------------------------+
| AWS IAM Deployment Roles         |
|                                  |
| INFRA / DEV / STAGE / PROD       |
+----------------+-----------------+
                 |
                 | Temporary Credentials
                 |
                 v
+----------------------------------+
| AWS Services                     |
|                                  |
| Terraform / EKS / VPC / RDS / ECR|
+----------------------------------+
```

## 5. AWS IAM OIDC Identity Provider

### Provider Configuration

The GitHub Actions OIDC provider is configured in AWS IAM.

| Parameter | Configuration |
|---|---|
| Provider URL | `https://token.actions.githubusercontent.com` |
| Audience | `sts.amazonaws.com` |
| AWS Account | `637131561898` |

### Provider ARN

```text
arn:aws:iam::637131561898:oidc-provider/token.actions.githubusercontent.com
```

### Verify Existing OIDC Provider

```bash
aws iam list-open-id-connect-providers
```

Inspect the configured provider:

```bash
aws iam get-open-id-connect-provider \
  --open-id-connect-provider-arn \
  arn:aws:iam::637131561898:oidc-provider/token.actions.githubusercontent.com
```

Verify the audience includes:

```text
sts.amazonaws.com
```

**Note:** The provider is already configured in this project. These commands are for verification, not for creating a duplicate provider.

## 6. IAM Deployment Roles

Four deployment roles are configured.

| Role | Purpose |
|---|---|
| `cloud-native-event-platform-github-actions-infra` | Infrastructure operations |
| `cloud-native-event-platform-github-actions-dev` | DEV deployment operations |
| `cloud-native-event-platform-github-actions-stage` | STAGE deployment operations |
| `cloud-native-event-platform-github-actions-prod` | PROD deployment operations |

### Role ARN Pattern

```text
arn:aws:iam::637131561898:role/cloud-native-event-platform-github-actions-infra
```

The role suffix changes according to the deployment environment.

### Verify IAM Roles

```bash
aws iam list-roles \
  --query "Roles[?starts_with(RoleName, 'cloud-native-event-platform-github-actions-')].RoleName" \
  --output table
```

### Inspect an IAM Role

```bash
aws iam get-role \
  --role-name cloud-native-event-platform-github-actions-infra
```

### Inspect Attached Policies

```bash
aws iam list-attached-role-policies \
  --role-name cloud-native-event-platform-github-actions-infra
```

The effective permissions should be reviewed against the Terraform operations each role is expected to perform.

## 7. IAM Trust Policy Configuration

IAM trust policies determine which GitHub Actions identities are allowed to assume the AWS roles.

The implementation uses multiple identity restrictions.

### 7.1 Audience Condition

```text
sts.amazonaws.com
```

This restricts token usage to the intended AWS STS audience.

### 7.2 Subject Condition

Example infrastructure environment subject:

```text
repo:karandevops18/cloud-native-event-platform-aws-eks:environment:infra
```

The subject condition restricts authentication to the expected GitHub repository and environment.

### 7.3 Repository ID

```text
1479120128
```

### 7.4 Repository Owner ID

```text
193510434
```

These identity conditions provide additional restrictions beyond the repository name.

### Trust Policy Concept

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Federated": "arn:aws:iam::637131561898:oidc-provider/token.actions.githubusercontent.com"
      },
      "Action": "sts:AssumeRoleWithWebIdentity",
      "Condition": {
        "StringEquals": {
          "token.actions.githubusercontent.com:aud": "sts.amazonaws.com",
          "token.actions.githubusercontent.com:sub": "repo:karandevops18/cloud-native-event-platform-aws-eks:environment:infra",
          "token.actions.githubusercontent.com:repository_id": "1479120128",
          "token.actions.githubusercontent.com:repository_owner_id": "193510434"
        }
      }
    }
  ]
}
```

**Important:** This is an illustrative trust-policy structure for the INFRA environment. The actual Terraform-generated trust policy is authoritative. Preserve any additional conditions present in the deployed policy.

## 8. Terraform OIDC Configuration

The project manages OIDC integration through Terraform.

Relevant locations:

```text
terraform/
├── environments/
│   └── github-oidc/
│
└── modules/
    └── github-oidc/
```

The Terraform implementation manages:

- AWS IAM OIDC provider integration.
- GitHub Actions deployment roles.
- Trust relationships.
- Role permissions.
- Environment-specific identity restrictions.

### Terraform Validation

Navigate to the OIDC root:

```bash
cd terraform/environments/github-oidc
```

Run:

```bash
terraform fmt -check
terraform validate
```

Inspect the Terraform plan when an intentional configuration change is made:

```bash
terraform plan
```

Do not apply changes without reviewing the plan and obtaining approval.

## 9. GitHub Environment Configuration

The repository uses four GitHub Environments.

| Environment | Purpose |
|---|---|
| `infra` | Infrastructure operations |
| `dev` | Development deployment |
| `stage` | Staging deployment |
| `prod` | Production deployment |

### Production Protection

The production environment has additional protection:

- Required reviewer configured.
- Prevent self-review enabled.
- Administrator bypass disabled.

These controls help prevent unauthorized production deployments.

### Configuration Location

GitHub Repository:

`Settings → Environments`

Verify that all four environments exist and that production protection settings are configured as intended.

## 10. GitHub Actions OIDC Authentication Workflow

The authentication test workflow is:

```text
.github/workflows/aws-oidc-test.yml
```

### Complete Workflow

```yaml
name: AWS OIDC Authentication Test

on:
  workflow_dispatch:

permissions:
  contents: read
  id-token: write

jobs:
  aws-oidc-test:
    name: Verify AWS OIDC Authentication
    runs-on: ubuntu-latest

    environment: infra

    steps:
      - name: Configure AWS credentials using OIDC
        uses: aws-actions/configure-aws-credentials@v4
        with:
          role-to-assume: arn:aws:iam::637131561898:role/cloud-native-event-platform-github-actions-infra
          aws-region: us-east-2
          role-session-name: GitHubActionsOIDCTest

      - name: Verify AWS identity
        run: aws sts get-caller-identity
```

### Important Workflow Configuration

| Setting | Purpose |
|---|---|
| `workflow_dispatch` | Allows manual workflow execution |
| `contents: read` | Allows repository read access |
| `id-token: write` | Allows GitHub to issue an OIDC token |
| `environment: infra` | Associates the workflow with the INFRA environment |
| `role-to-assume` | Specifies the AWS IAM role |
| `aws-region` | Sets the AWS region |
| `role-session-name` | Identifies the STS session |

The `id-token: write` permission is essential for OIDC authentication.

## 11. Execute the OIDC Authentication Test

### Step 1 – Open GitHub Repository

Navigate to:

```text
https://github.com/karandevops18/cloud-native-event-platform-aws-eks
```

### Step 2 – Open Actions

Select the Actions tab.

### Step 3 – Select the Workflow

Choose:

```text
AWS OIDC Authentication Test
```

### Step 4 – Trigger the Workflow

Click Run workflow.

Select the appropriate branch and execute the workflow.

### Step 5 – Inspect the Workflow Logs

Verify that the AWS credentials action successfully assumes the IAM role.

### Step 6 – Verify AWS Identity

The workflow executes:

```bash
aws sts get-caller-identity
```

Expected output structure:

```json
{
  "UserId": "ASSUMED_ROLE_SESSION_ID",
  "Account": "637131561898",
  "Arn": "arn:aws:sts::637131561898:assumed-role/cloud-native-event-platform-github-actions-infra/GitHubActionsOIDCTest"
}
```

The actual user ID and session details are generated dynamically by AWS STS.

### Successful Validation

A successful response confirms:

- GitHub issued an OIDC token.
- AWS STS accepted the identity token.
- The IAM trust policy allowed role assumption.
- Temporary credentials were issued.
- The workflow authenticated with the intended AWS role.

## 12. Troubleshooting Scenarios

### Scenario 1 – Access Denied During Role Assumption

**Error:**

```text
Not authorized to perform sts:AssumeRoleWithWebIdentity
```

Possible causes:

- Incorrect subject condition.
- Incorrect audience.
- Repository ID mismatch.
- Repository owner ID mismatch.
- Incorrect IAM role ARN.
- Wrong GitHub environment.

Troubleshooting:

```bash
aws iam get-role \
  --role-name cloud-native-event-platform-github-actions-infra
```

Review the trust policy and compare its conditions with the GitHub workflow configuration.

### Scenario 2 – Missing OIDC Token Permission

**Error:**

```text
OIDC provider request failed
```

Possible cause:

The workflow does not have permission to request an OIDC identity token.

Resolution:

```yaml
permissions:
  contents: read
  id-token: write
```

### Scenario 3 – Incorrect GitHub Environment

Possible cause:

The workflow references an environment that does not match the subject condition in the IAM trust policy.

Resolution:

Verify the environment name in both places:

```yaml
environment: infra
```

And the corresponding IAM subject condition.

### Scenario 4 – Incorrect AWS Role ARN

Possible cause:

The workflow is trying to assume a role in the wrong AWS account or using an incorrect role name.

Resolution:

Verify the configured ARN and AWS account ID.

### Scenario 5 – AWS Access Denied After Authentication

Possible cause:

OIDC authentication succeeded, but the assumed IAM role does not have permission to access the requested AWS service.

Resolution:

Review the IAM role's permission policies and the required Terraform or AWS operation permissions.

Authentication and authorization are separate checks.

## 13. Security Best Practices

- Use OIDC instead of long-lived AWS access keys.
- Keep role trust policies restricted to the intended repository.
- Validate the audience condition.
- Restrict access using repository and owner identity conditions.
- Use separate IAM roles for deployment environments.
- Apply least-privilege IAM permissions.
- Require approval for production deployment.
- Prevent production self-review.
- Keep the workflow's `id-token: write` permission scoped to workflows that need it.
- Avoid printing sensitive information in GitHub Actions logs.
- Review IAM trust and permission policies periodically.

## 14. Operational Guidelines

- Verify AWS identity before performing deployment operations.
- Use the appropriate IAM role for each environment.
- Do not use the INFRA role for ordinary application deployments.
- Review Terraform plans before applying infrastructure changes.
- Keep production deployments behind approval protection.
- Use GitHub Actions workflow logs for troubleshooting.
- Do not store permanent AWS credentials in repository secrets.

## 15. Validation Checklist

| Validation | Expected Result |
|---|---|
| AWS OIDC provider | Configured |
| OIDC audience | `sts.amazonaws.com` |
| INFRA IAM role | Configured |
| DEV IAM role | Configured |
| STAGE IAM role | Configured |
| PROD IAM role | Configured |
| Repository identity restrictions | Configured |
| Owner identity restrictions | Configured |
| GitHub Environments | Configured |
| Production approval | Configured |
| OIDC workflow | Successful |
| AWS STS identity verification | Successful |

## 16. Practical Completion Status

| Activity | Status |
|---|---|
| OIDC provider configuration | Completed |
| IAM deployment roles | Completed |
| Trust policy configuration | Completed |
| GitHub environment configuration | Completed |
| Production approval protection | Completed |
| OIDC workflow creation | Completed |
| AWS authentication test | Previously successful |
| Identity verification | Previously successful |

Record the latest execution date and GitHub Actions run URL when performing a new validation.

---

**Project:** Cloud Native Event Management Platform  
**Phase:** Phase 2 – AWS Cloud Infrastructure  
**Sub-project:** Project 1 – Terraform and GitHub Actions  
**Practical:** 02 – GitHub Actions AWS OIDC Implementation  
**AWS Region:** `us-east-2`  
**Authentication:** OpenID Connect with AWS STS  
**Last updated:** December 2026
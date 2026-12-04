# GitHub Actions – AWS OIDC Architecture

## 1. Overview

This document describes the authentication architecture between GitHub Actions and AWS using OpenID Connect (OIDC).

The objective is to allow GitHub Actions workflows to authenticate with AWS without storing long-lived AWS access keys or secret access keys in GitHub.

This implementation uses AWS IAM roles with GitHub Actions OIDC identity tokens and environment-based trust conditions.

**Repository:** `karandevops18/cloud-native-event-platform-aws-eks`  
**AWS Account ID:** `637131561898`  
**AWS Region:** `us-east-2`  
**OIDC Provider:** `token.actions.githubusercontent.com`

## 2. Why OIDC?

Traditional GitHub Actions authentication often uses IAM access keys stored as GitHub secrets.

This introduces additional responsibilities:

- Access key rotation
- Secret storage and protection
- Risk of accidental credential exposure
- Long-lived credential management

With OIDC, GitHub Actions requests a short-lived identity token and uses it to assume an AWS IAM role.

Benefits:

- No long-lived AWS access keys.
- Short-lived AWS credentials.
- IAM trust policy-based access control.
- Repository and environment-level identity restrictions.
- Improved credential management and security.

## 3. Authentication Architecture

### Authentication Flow

```text
+------------------------------+
|       GitHub Repository      |
|                              |
|  GitHub Actions Workflow    |
+---------------+--------------+
                |
                | 1. Request OIDC Token
                v
+------------------------------+
| GitHub OIDC Provider         |
| token.actions.githubusercontent.com
+---------------+--------------+
                |
                | 2. Identity Token
                v
+------------------------------+
|       AWS STS                |
|                              |
| AssumeRoleWithWebIdentity    |
+---------------+--------------+
                |
                | 3. Validate Trust Policy
                v
+------------------------------+
|       AWS IAM Role           |
|                              |
| Infra / DEV / STAGE / PROD   |
+---------------+--------------+
                |
                | 4. Temporary Credentials
                v
+------------------------------+
|       AWS Services           |
|                              |
| Terraform / EKS / ECR / VPC  |
+------------------------------+
```

### Authentication Steps

1. A GitHub Actions workflow starts.
2. GitHub Actions requests an OIDC identity token.
3. AWS STS receives the token through `AssumeRoleWithWebIdentity`.
4. AWS validates the token against the configured OIDC provider and IAM trust policy.
5. If the conditions match, AWS issues temporary credentials.
6. The workflow uses those credentials to access authorized AWS services.

## 4. AWS IAM OIDC Identity Provider

The AWS IAM OIDC provider is configured with:

| Configuration | Value |
|---|---|
| Provider URL | `https://token.actions.githubusercontent.com` |
| Audience | `sts.amazonaws.com` |
| AWS Account | `637131561898` |
| Provider ARN | `arn:aws:iam::637131561898:oidc-provider/token.actions.githubusercontent.com` |

The provider establishes trust between AWS IAM and GitHub Actions identity tokens.

## 5. IAM Deployment Roles

Four IAM deployment roles are configured for the project.

| Role | Purpose |
|---|---|
| `cloud-native-event-platform-github-actions-infra` | Infrastructure-level operations |
| `cloud-native-event-platform-github-actions-dev` | DEV environment operations |
| `cloud-native-event-platform-github-actions-stage` | STAGE environment operations |
| `cloud-native-event-platform-github-actions-prod` | PROD environment operations |

Each role has its own permissions and trust policy.

### Role ARN Pattern

```text
arn:aws:iam::637131561898:role/
cloud-native-event-platform-github-actions-infra
```

The corresponding suffixes are:

- `infra`
- `dev`
- `stage`
- `prod`

The workflow must assume the role appropriate to its deployment environment.

## 6. IAM Trust Policy Conditions

The IAM trust policies restrict which GitHub identities can assume the deployment roles.

The implementation uses the following conditions:

### 6.1 Audience (`aud`)

```text
sts.amazonaws.com
```

This ensures that the OIDC token is intended for AWS Security Token Service.

### 6.2 Subject (`sub`)

The subject condition restricts role assumption to the expected GitHub repository environment.

Example:

```text
repo:karandevops18/cloud-native-event-platform-aws-eks:environment:infra
```

The environment-specific subject helps prevent unrelated workflows from assuming the deployment role.

### 6.3 Repository ID

```text
1479120128
```

The repository ID provides an additional repository identity restriction.

### 6.4 Repository Owner ID

```text
193510434
```

The owner ID provides an additional restriction to the expected GitHub repository owner.

**Security principle:** Trust policies should validate the intended audience, repository identity, owner identity, and GitHub environment.

## 7. GitHub Environments

The project uses GitHub Environments to separate deployment access.

Configured environments:

- `infra`
- `dev`
- `stage`
- `prod`

The production environment has additional deployment protection:

- Required reviewer configured.
- Prevent self-review enabled.
- Administrator bypass disabled.

This ensures production deployment approval is handled separately from ordinary workflow execution.

## 8. GitHub Actions OIDC Workflow

The OIDC authentication test workflow is located at:

`.github/workflows/aws-oidc-test.yml`

### Workflow Configuration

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

### Important Workflow Permissions

| Permission | Purpose |
|---|---|
| `contents: read` | Allows repository checkout and read access |
| `id-token: write` | Allows GitHub Actions to request an OIDC identity token |

The `id-token: write` permission is mandatory for GitHub Actions OIDC authentication.

## 9. Terraform CI Integration

The project also contains:

`.github/workflows/terraform-ci.yml`

The Terraform CI workflow performs:

1. Terraform formatting checks.
2. Terraform initialization.
3. Terraform validation.
4. Validation across configured Terraform roots.

The CI validation workflow does not need AWS deployment credentials because Terraform validation is performed without accessing the remote backend.

AWS credentials are required for workflows that execute authenticated AWS operations.

## 10. Security Controls

The following security controls are part of the implementation:

- OIDC-based AWS authentication.
- No long-lived AWS access keys in GitHub.
- Separate IAM roles for deployment environments.
- Repository and owner identity restrictions.
- Audience validation.
- Environment-specific subject conditions.
- Least-privilege IAM permissions.
- Production deployment approval.
- Prevention of production self-review.
- Administrator bypass disabled.

## 11. OIDC Validation

The authentication workflow is used to verify the integration.

### Validation Procedure

1. Open the GitHub repository.
2. Navigate to Actions.
3. Select `AWS OIDC Authentication Test`.
4. Trigger the workflow using `workflow_dispatch`.
5. Allow the workflow to request its OIDC token.
6. Verify that AWS credentials are configured successfully.
7. Inspect the output of `aws sts get-caller-identity`.

### Expected AWS Identity Output

The returned identity should identify the assumed IAM role:

```json
{
  "UserId": "ASSUMED_ROLE_SESSION_ID",
  "Account": "637131561898",
  "Arn": "arn:aws:sts::637131561898:assumed-role/cloud-native-event-platform-github-actions-infra/GitHubActionsOIDCTest"
}
```

The session identifier is generated dynamically by AWS STS.

### Implementation Status

The OIDC foundation and role trust configuration have been implemented and tested successfully.

The authentication workflow has previously completed successfully.

## 12. Troubleshooting

| Problem | Possible Cause | Resolution |
|---|---|---|
| `Not authorized to perform sts:AssumeRoleWithWebIdentity` | Trust policy conditions do not match | Verify audience, subject, repository ID and owner ID |
| `No OpenIDConnect provider found` | OIDC provider missing or incorrect ARN | Verify the IAM OIDC provider |
| `Not authorized to perform sts:GetCallerIdentity` | Incorrect workflow credentials or role permissions | Verify the assumed role and credentials configuration |
| `Credentials could not be loaded` | Missing `id-token: write` permission | Add the required workflow permission |
| Environment-related assumption failure | GitHub environment does not match the trust policy | Verify the workflow environment name and IAM subject |
| AWS access denied during Terraform operations | Role permissions are insufficient | Review the role's attached IAM policies |

## 13. Operational Guidelines

- Never store AWS access keys in GitHub repository files.
- Use GitHub OIDC for AWS authentication.
- Keep deployment roles environment-specific.
- Restrict trust policies to the intended repository.
- Use GitHub Environment protection for production.
- Review IAM permissions periodically.
- Do not grant broader permissions than the workflow requires.
- Verify the assumed AWS identity before running infrastructure operations.

## 14. Current Status

| Component | Status |
|---|---|
| AWS IAM OIDC provider | Configured |
| Infrastructure IAM role | Configured |
| DEV IAM role | Configured |
| STAGE IAM role | Configured |
| PROD IAM role | Configured |
| Repository identity conditions | Configured |
| GitHub environments | Configured |
| Production approval protection | Configured |
| OIDC authentication workflow | Tested successfully |
| Terraform CI workflow | Created and validated |

---

**Document:** GitHub Actions – AWS OIDC Architecture  
**Project:** Cloud Native Event Management Platform – Project 1  
**AWS Region:** `us-east-2`  
**Authentication:** GitHub Actions OIDC with AWS STS  
**Last updated:** December 2026
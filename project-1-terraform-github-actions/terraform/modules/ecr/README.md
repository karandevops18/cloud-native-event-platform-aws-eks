
# ECR Terraform Module

## Purpose

Creates container image repositories for the Cloud Native
Event Management Platform.

## Repositories

| Repository | Purpose |
|---|---|
| event-management-dev | DEV application images |
| event-management-stage | STAGE application images |
| event-management-prod | PROD application images |
| event-management-cfn-demo | Independent CloudFormation demo |

## Security

- Immutable image tags
- AES-256 encryption
- Image scanning on push
- Lifecycle policies for image retention

## Image Promotion

The same verified image digest should be promoted from DEV
to STAGE and PROD.

Repositories remain separate to support environment isolation.

## Cleanup

Repositories must be emptied before Terraform destroys them.
force_delete is disabled to prevent accidental image deletion.

## Ownership

The three application repositories are Terraform-managed.

The cfn-demo repository is also provisioned by Terraform as
a prerequisite for Project 2. CloudFormation and CodePipeline
will manage their own pipeline resources, not this repository.

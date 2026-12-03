# RDS PostgreSQL Terraform Module

Creates a private, encrypted, Single-AZ PostgreSQL instance for the shared lab environment.

## Baseline

- PostgreSQL engine version supplied after regional availability verification
- Proposed instance class: `db.t4g.micro`
- 20 GiB gp3 encrypted storage
- Private DB subnets in two AZs
- Public access disabled
- Single-AZ deployment
- One-day backup retention
- One-day PostgreSQL CloudWatch log retention

## Network security

Inbound TCP/5432 is allowed only from `application_security_group_id`, which must be the dedicated EKS worker/application security group output by the EKS module. Do not pass the EKS control-plane cluster security group.

## Master credentials

RDS generates and manages the master password in AWS Secrets Manager using `manage_master_user_password`. Terraform does not create a separate random password or secret version.

The master secret ARN is exposed as an output. Do not print or place the secret value in Terraform outputs, GitHub logs or repository files.

## Logical databases

The instance initially creates `event_platform`. The additional logical databases `event_dev`, `event_stage` and `event_prod`, plus least-privilege application users and their secrets, require a separate idempotent database initialization process. That process is intentionally not implemented in this module yet.

## Temporary lab warning

Deletion protection is disabled and final snapshot creation is skipped for the approved disposable lab. Confirm backups and cleanup intent before any destroy operation.

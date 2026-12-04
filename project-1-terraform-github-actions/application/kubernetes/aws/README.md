# AWS EKS Application Manifests

These manifests are intentionally separate from the KIND manifests in the parent
Kubernetes directory. They deploy the Flask backend and Nginx frontend into one
Terraform-created namespace: `dev`, `stage`, or `prod`.

## Runtime design

- Container images are pulled from the environment-specific ECR repository.
- PostgreSQL is the shared private Amazon RDS instance.
- The deployment workflow reads the RDS-managed secret from Secrets Manager and
  creates/updates the namespace-scoped Kubernetes Secret `rds-credentials`.
- The frontend is exposed through one shared internet-facing Application Load
  Balancer. Three namespace-scoped Ingress resources join the same ALB group and
  use host rules for dev, stage, and prod. The AWS Load Balancer Controller
  must be installed and healthy before Ingress resources are applied.
- No PostgreSQL Pod, PVC, or local KIND Gateway resources are deployed to EKS.

## Required substitutions

The workflow substitutes these variables before applying the manifests:

- `K8S_NAMESPACE`: dev, stage, or prod
- `ECR_REGISTRY`: account registry hostname
- `IMAGE_TAG`: source commit SHA

## Apply order

1. Create/update the `rds-credentials` Secret.
2. Apply backend Deployment and Service.
3. Apply frontend Deployment and Service.
4. Wait for rollouts and capture the frontend LoadBalancer hostname.

Do not commit rendered manifests or database credentials.

## Shared ALB host routing

All three Ingress resources use the group `event-platform-shared` and one
internet-facing ALB. Host rules are:

- `dev.event-platform.local`
- `stage.event-platform.local`
- `prod.event-platform.local`

The deployment workflow records the shared ALB hostname. For validation without
a DNS zone, send the appropriate HTTP Host header to that hostname, for example:
`curl -H "Host: dev.event-platform.local" http://<ALB-DNS-NAME>/health`.

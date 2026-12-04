# Project Roadmap

## Overview

The **Cloud-Native Event Management Platform with Docker & Kubernetes** is a multi-phase DevOps and Cloud Engineering portfolio project.

The project focuses on progressively deploying and managing a containerized application across local Docker environments, Kubernetes, and AWS cloud infrastructure.

Each phase introduces additional infrastructure, automation, operational practices, and security improvements.

The roadmap is divided into the following stages:

1. Docker Containerization
2. Local Kubernetes Deployment using KIND
3. AWS EKS Deployment using Terraform
4. Kubernetes Security Hardening
5. CI/CD and DevSecOps Automation

The objective is to demonstrate practical knowledge of containerization, Kubernetes administration, cloud infrastructure, Infrastructure as Code, deployment automation, and operational security.

---

# Completed Phases

## Phase 0 — Local Docker Deployment

**Status:** Completed in the original project workspace. New repository validation pending.

### Completed objectives

- Containerized the frontend application.
- Containerized the backend application.
- Deployed PostgreSQL using Docker.
- Configured multi-container communication using Docker Compose.
- Configured PostgreSQL health checks.
- Implemented backend database connection retry logic.
- Validated frontend and backend connectivity.
- Tested user registration and login.
- Verified application data in PostgreSQL.

### Outcome

Established a three-service local deployment using Docker Compose:

- Frontend
- Backend
- PostgreSQL database

This phase provided practical experience with Docker images, containers, Compose services, container networking, environment variables, and application troubleshooting.

---

## Phase 1 — Local Kubernetes Deployment Using KIND

**Status:** Previously completed in the original project workspace. New repository validation pending.

### Completed objectives

- Installed and configured Kubernetes tooling.
- Created a local KIND Kubernetes cluster.
- Deployed PostgreSQL on Kubernetes.
- Deployed the backend workload.
- Deployed the frontend workload.
- Configured Kubernetes Deployments and Services.
- Implemented internal service discovery.
- Exposed application services for local access.
- Practiced pod and service troubleshooting.
- Validated application functionality in the previous workspace.

### Outcome

Practiced migrating the application deployment model from Docker Compose to Kubernetes.

This phase introduced Kubernetes resources, Deployments, Pods, Services, namespaces, image loading into KIND, service discovery, and port forwarding.

**Important:** KIND is a local Kubernetes environment. Its configuration and capabilities should not be considered equivalent to a production-managed Kubernetes platform.

---

# Upcoming Phases

## Phase 1.1 — AWS EKS Deployment with Terraform

**Status:** Planned

### Objective

Extend the local Kubernetes deployment into an AWS cloud environment using Amazon EKS and Terraform.

The goal is to gain practical experience in provisioning cloud infrastructure, deploying Kubernetes workloads, and managing application access in AWS.

### Planned Infrastructure

#### Networking

- VPC
- Public subnets
- Private subnets
- Internet Gateway
- Route tables
- NAT Gateway, where required

#### Security and Access

- Security Groups
- IAM Roles
- IAM Policies
- EKS cluster access configuration

#### Compute and Containers

- Amazon EKS Cluster
- Managed Node Groups
- Worker Nodes

#### Container Registry

- Amazon ECR repository for frontend images
- Amazon ECR repository for backend images

#### Application Exposure

- AWS Load Balancer
- Kubernetes Ingress
- DNS routing, where required

#### Optional Managed Services

- Amazon RDS for PostgreSQL
- AWS Secrets Manager

### Phase 1.1 Deliverables

Expected deliverables:

- Terraform infrastructure code.
- Reusable Terraform modules, where appropriate.
- AWS architecture diagrams.
- VPC and networking configuration.
- EKS cluster deployment.
- ECR image publishing workflow.
- Kubernetes workload deployment on EKS.
- Application access through AWS networking components.
- Infrastructure and deployment documentation.
- Resource cleanup and cost-management documentation.

### Skills Focus

This phase will strengthen:

- AWS networking and infrastructure.
- Amazon EKS administration.
- Terraform and Infrastructure as Code.
- Container registry management.
- Kubernetes deployment operations.
- Cloud architecture.
- AWS resource lifecycle and cost management.

**Cost consideration:** AWS resources such as EKS clusters, worker nodes, NAT Gateways, load balancers, and storage can generate charges. The implementation will prioritize controlled lab usage, cost estimation, and cleanup after practice sessions.

---

# Phase 2 — Kubernetes Security Hardening

**Status:** Planned

### Objective

Improve the security posture of the Kubernetes deployment by introducing practical workload security, access controls, configuration management, and network restrictions.

### Planned Security Controls

#### Secrets Management

Replace plaintext credentials in Kubernetes manifests with Kubernetes Secrets.

Examples:

- Database passwords.
- API secrets.
- Sensitive application configuration.

For stronger production-oriented secret management, evaluate integration with AWS Secrets Manager.

#### ConfigMaps

Externalize non-sensitive application configuration.

Examples:

- Environment variables.
- Application configuration.
- Runtime settings.

#### Resource Constraints

Configure resource requests and limits for Kubernetes workloads.

Examples:

- CPU requests and limits.
- Memory requests and limits.

Benefits:

- Reduce resource contention.
- Prevent uncontrolled resource consumption.
- Improve scheduling behavior.

#### Health Probes

Configure:

- Liveness probes.
- Readiness probes.

Benefits:

- Detect unhealthy containers.
- Improve workload recovery.
- Prevent traffic from reaching unready application instances.

#### Security Context

Harden container execution.

Examples:

- Non-root container execution.
- Reduced Linux capabilities.
- Privilege restrictions.
- Read-only root filesystem, where supported.

#### RBAC

Implement Kubernetes Role-Based Access Control.

Goals:

- Apply least-privilege access.
- Control access to Kubernetes resources.
- Separate administrative and application permissions.

#### Network Policies

Restrict unnecessary pod-to-pod communication.

Desired communication model:

- Frontend → Backend: Allowed.
- Backend → PostgreSQL: Allowed.
- Other unnecessary application traffic: Denied.

Benefits:

- Reduce unnecessary network access.
- Limit lateral movement.
- Improve workload isolation.

### Phase 2 Deliverables

Expected deliverables:

- Hardened Kubernetes manifests.
- Secrets and configuration management implementation.
- Resource requests and limits.
- Health probe configuration.
- RBAC configuration.
- Network Policy implementation.
- Security policy documentation.
- Security validation report.

### Skills Focus

This phase will strengthen:

- Kubernetes security.
- Container security.
- Workload isolation.
- Access control.
- Network security.
- Cloud-native security engineering.

---

# Phase 3 — CI/CD and DevSecOps Automation

**Status:** Planned

### Objective

Automate application build, container image publishing, validation, and deployment workflows.

Integrate security checks into the CI/CD pipeline to identify vulnerabilities and configuration issues before deployment.

### Planned Automation

#### CI/CD Pipeline

Implement a GitHub Actions workflow covering:

1. Code Checkout.
2. Application Build.
3. Docker Image Build.
4. Container Image Scanning.
5. Kubernetes Manifest Validation.
6. Image Publishing to Amazon ECR.
7. Deployment to the target Kubernetes environment.

#### Container Image Scanning

Scan container images for:

- Known vulnerabilities.
- CVEs.
- Misconfigurations.

Potential tool:

- Trivy

#### Kubernetes Benchmark Validation

Evaluate Kubernetes configuration against relevant CIS benchmark recommendations.

Potential tool:

- kube-bench

#### Kubernetes Attack Surface Analysis

Identify potential Kubernetes exposure and security weaknesses.

Potential tool:

- kube-hunter

#### Runtime Security Monitoring

Monitor workload behavior and identify suspicious activity.

Potential integrations:

- Falco
- Wazuh

#### CI/CD Security Gates

Planned pipeline flow:

Code Commit
→ Build
→ Image Scan
→ Manifest Validation
→ Policy Validation
→ Image Publishing
→ Deployment

Security checks will be configured to prevent deployment when defined policy requirements are not satisfied.

### Phase 3 Deliverables

Expected deliverables:

- GitHub Actions CI/CD pipeline.
- Automated Docker image builds.
- Container image scanning reports.
- Kubernetes manifest validation.
- Automated security checks.
- ECR image publishing.
- Kubernetes deployment automation.
- Runtime monitoring integration.
- Pipeline and troubleshooting documentation.

### Skills Focus

This phase will strengthen:

- GitHub Actions.
- CI/CD automation.
- DevSecOps practices.
- Container security.
- Infrastructure and deployment validation.
- Continuous security checks.
- Automated deployment workflows.

---

# Long-Term Vision

The long-term objective is to evolve this learning project into a well-documented cloud-native reference implementation.

The project will demonstrate practical engineering capabilities across:

- Docker and containerization.
- Kubernetes administration.
- AWS cloud infrastructure.
- Terraform and Infrastructure as Code.
- CI/CD automation.
- Monitoring and operational troubleshooting.
- Container and Kubernetes security.
- DevSecOps automation.

The repository will serve as a continuously evolving portfolio artifact, documenting the architecture, implementation decisions, practical challenges, troubleshooting procedures, and lessons learned throughout the project.

The project will be developed incrementally. Production readiness will only be claimed if the necessary reliability, security, scalability, operational, and validation requirements are actually implemented and tested.

---

# Final Roadmap Summary

## Project Evolution

Local Application
→ Docker Containerization
→ Local Kubernetes using KIND
→ AWS EKS Deployment using Terraform
→ Kubernetes Security Hardening
→ CI/CD Automation
→ DevSecOps Integration
→ Cloud-Native Engineering Portfolio

## Phase Status

| Phase | Description | Status |
|---|---|---|
| Phase 0 | Docker Deployment | Previously completed; new repo validation pending |
| Phase 1 | Local Kubernetes with KIND | Previously completed; new repo validation pending |
| Phase 1.1 | AWS EKS with Terraform | Planned |
| Phase 2 | Kubernetes Security Hardening | Planned |
| Phase 3 | CI/CD and DevSecOps Automation | Planned |

---

**Project Focus:** DevOps Engineering • Cloud Engineering • Kubernetes • Infrastructure as Code • CI/CD • DevSecOps
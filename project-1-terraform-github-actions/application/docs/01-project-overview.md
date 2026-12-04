# Project Overview

## 1. Introduction

The **Cloud-Native Event Management Platform with Docker & Kubernetes** is a hands-on DevOps and Cloud Engineering project focused on containerizing, deploying, operating, and troubleshooting a multi-tier web application.

The project uses a simple web application as a workload to demonstrate infrastructure and deployment engineering practices rather than focusing on application feature development.

The primary focus areas are:

- Application containerization using Docker
- Multi-container deployment using Docker Compose
- Kubernetes orchestration using KIND
- Container networking and service discovery
- Deployment troubleshooting and validation
- Future cloud infrastructure automation using AWS and Terraform
- Future CI/CD and basic DevSecOps integration

The project follows a phased implementation approach, progressing from local containerized deployment to Kubernetes and planned cloud infrastructure.

## 2. Project Objectives

The main objectives are:

1. Containerize the frontend and backend applications.
2. Deploy the application stack using Docker Compose.
3. Understand communication between application tiers.
4. Deploy application workloads using Kubernetes.
5. Configure Kubernetes Deployments, Services, and Namespaces.
6. Troubleshoot container, application, and networking issues.
7. Prepare the infrastructure for future AWS EKS deployment.
8. Gradually introduce infrastructure automation and CI/CD practices.

## 3. Application Architecture

The application follows a three-tier architecture.

### 3.1 Frontend Layer

The frontend provides the browser-based user interface.

**Responsibilities:**
- Display registration and login forms.
- Collect user input.
- Send HTTP API requests to the backend.
- Display API responses.

**Technologies:** HTML, CSS, JavaScript, Nginx.

### 3.2 Backend Layer

The backend provides REST API endpoints and handles application requests.

**Responsibilities:**
- Process user registration.
- Authenticate users during login.
- Handle API requests.
- Communicate with PostgreSQL.

**Technologies:** Python, Flask, Flask-SQLAlchemy, SQLAlchemy.

**Implementation scope:** User registration and login are implemented. Events and bookings endpoints currently return placeholder responses.

### 3.3 Database Layer

PostgreSQL stores application data.

**Currently implemented:**
- User records.
- User email and password hashes.
- User creation timestamps.

Events and bookings database functionality is not yet implemented.

**Technology:** PostgreSQL 17.

## 4. Architecture Evolution

### Phase 0 — Docker Compose Deployment

**Status: Completed and validated**

The application was containerized and deployed locally using Docker Compose.

**Implemented components:**
- Frontend container using Nginx.
- Backend container using Flask.
- PostgreSQL database container.
- Docker Compose service configuration.
- Container-to-container communication.

**Validation performed:**
- Docker image builds.
- Container startup and status checks.
- PostgreSQL health check.
- Backend database connection retry.
- Frontend HTTP response validation.
- Backend health endpoint validation.
- User registration and login.
- Database record verification.
- Frontend API endpoint troubleshooting.

**Important implementation notes:**
- PostgreSQL has a container health check.
- Backend implements database connection retries during startup.
- No named PostgreSQL volume is currently configured.
- The backend `/health` endpoint returns application health status; it does not independently verify database connectivity.

Architecture diagram:

![Docker Compose Architecture](../architecture/phase-0-docker-architecture.png)

Detailed documentation: [Docker Deployment](02-docker-deployment.md)

### Phase 1 — Kubernetes Deployment Using KIND

**Status: Previously documented as completed; fresh validation pending**

The project includes Kubernetes manifests for deploying the application using KIND.

**Defined resources:**
- Namespace: `secure-event`
- PostgreSQL Deployment and Service.
- Backend Deployment and Service.
- Frontend Deployment and Service.

**Deployment concepts covered:**
- Kubernetes Deployments.
- Kubernetes Services.
- Namespace isolation.
- Pod networking.
- Service discovery.
- Container image loading into KIND.
- Port forwarding.

Architecture diagram:

![KIND Kubernetes Architecture](../architecture/phase-1-kind-architecture.png)

Detailed documentation: [KIND Kubernetes Deployment](03-kind-kubernetes-deployment.md)

### Phase 1.1 — AWS EKS Deployment

**Status: Planned**

The next infrastructure phase will focus on deploying the application to Amazon EKS.

Planned activities:

- AWS VPC and subnet architecture.
- Security Groups and network configuration.
- EKS cluster provisioning.
- Worker node configuration.
- Amazon ECR image repositories.
- Application deployment.
- Load Balancer or Ingress integration.
- Terraform infrastructure automation.

### Phase 2 — Kubernetes Operations and Security

**Status: Planned**

Planned improvements:

- ConfigMaps and Secrets.
- Readiness and liveness probes.
- Resource requests and limits.
- SecurityContext configuration.
- RBAC.
- Network Policies.
- Persistent storage.
- Workload security hardening.

### Phase 3 — CI/CD and DevSecOps Integration

**Status: Planned**

Planned activities:

- GitHub Actions pipeline.
- Automated Docker image builds.
- Container image vulnerability scanning using Trivy.
- Image tagging and publishing.
- Deployment automation.
- Basic security validation.

### Phase 4 — Monitoring and Reliability

**Status: Proposed**

Planned improvements:

- Prometheus monitoring.
- Grafana dashboards.
- Application and container logs.
- Alerting.
- Backup and recovery exercises.
- Deployment failure troubleshooting.

## 5. Technology Stack

| Category | Technologies |
|---|---|
| Frontend | HTML, CSS, JavaScript, Nginx |
| Backend | Python, Flask |
| Database | PostgreSQL |
| Containerization | Docker, Docker Compose |
| Orchestration | Kubernetes, KIND |
| Cloud | AWS (planned EKS deployment) |
| Infrastructure as Code | Terraform (planned for this project) |
| CI/CD | GitHub Actions (planned) |
| Container Security | Trivy (planned integration) |
| Monitoring | Prometheus, Grafana (proposed) |

## 6. Repository Documentation

Detailed technical documentation is available in the `docs/` directory.

- [Project Overview](01-project-overview.md)
- [Docker Deployment](02-docker-deployment.md)
- [KIND Kubernetes Deployment](03-kind-kubernetes-deployment.md)
- [Troubleshooting Scenarios](04-troubleshooting.md)
- [Lessons Learned](05-lessons-learned.md)
- [Project Roadmap](06-roadmap.md)

Practical screenshots are organized under `docs/images/`.

## 7. Engineering Focus

This project demonstrates practical learning and implementation in:

- Multi-tier application deployment.
- Docker image creation and container management.
- Docker Compose orchestration.
- Kubernetes resource configuration.
- Container networking and service discovery.
- Application startup dependency troubleshooting.
- API connectivity troubleshooting.
- Database connectivity and validation.
- Infrastructure deployment planning.

Only implemented and validated capabilities are presented as completed. Future enhancements are explicitly identified as planned or proposed.

## 8. Summary

This project demonstrates the infrastructure and deployment journey of a multi-tier application:

**Application → Docker → Docker Compose → Kubernetes → AWS EKS → CI/CD → Monitoring**

The objective is to build practical DevOps and Cloud Engineering experience through deployment, validation, troubleshooting, automation, and infrastructure operations.
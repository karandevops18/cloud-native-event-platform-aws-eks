# Cloud-Native Event Management Platform with Docker & Kubernetes

A hands-on **DevOps and Cloud Engineering portfolio project** focused on containerization, Kubernetes orchestration, application deployment, persistent storage, networking, and infrastructure automation.

This project demonstrates the deployment of a multi-service application using Docker Compose and Kubernetes (KIND), with planned expansion to AWS EKS, Terraform, CI/CD, and DevSecOps practices.

The application consists of three components:

- **Frontend:** Nginx-based static web application (HTML, CSS, JavaScript).
- **Backend:** Flask REST API.
- **Database:** PostgreSQL.

The project also implements Envoy Gateway with Kubernetes Gateway API for HTTP routing and Persistent Volumes for database storage.

---

## Project Objectives

The primary objectives are to gain practical experience with:

- Docker and containerization.
- Multi-container orchestration using Docker Compose.
- Kubernetes Deployments, Pods, and Services.
- Local Kubernetes cluster management using KIND.
- Kubernetes Gateway API and Envoy Gateway.
- Container networking and service discovery.
- Persistent Volumes and Persistent Volume Claims.
- Kubernetes Secrets for application configuration.
- AWS cloud infrastructure and Amazon EKS.
- Infrastructure as Code using Terraform.
- CI/CD automation using GitHub Actions.
- Application deployment and infrastructure troubleshooting.
- Container and Kubernetes security practices.

---

## Project Status

The project is being developed incrementally across multiple phases.

| Phase | Description | Status |
|---|---|---|
| Phase 0 | Local Docker Deployment | Previously completed; current repository validation pending |
| Phase 1 | Local Kubernetes Deployment using KIND | Validated |
| Phase 1.1 | AWS EKS Deployment using Terraform | Planned |
| Phase 2 | Kubernetes Security Hardening | Planned |
| Phase 3 | CI/CD and DevSecOps Automation | Planned |

### Phase 1 Validation Results

The KIND deployment has been tested with the following results:

| Validation | Result |
|---|---|
| KIND cluster creation | Successful |
| Frontend Deployment | 1/1 Running |
| Backend Deployment | 1/1 Running |
| PostgreSQL Deployment | 1/1 Running |
| Envoy Gateway controller and proxy | Running |
| GatewayClass acceptance | Passed |
| HTTPRoute acceptance | Passed |
| Frontend HTTP access | HTTP 200 |
| Backend API routing | HTTP 200 |
| User registration | Passed |
| User login | Passed |
| Events API | HTTP 200 |
| Bookings API | HTTP 200 |
| PostgreSQL database connectivity | Verified |
| PostgreSQL PVC persistence after Pod restart | Passed |
| External LoadBalancer IP assignment | Pending |

**Environment limitation:** The KIND cluster does not currently have a LoadBalancer implementation configured. Consequently, the Envoy proxy Service has an External IP in `<pending>` state and the Gateway reports `Programmed=False` with reason `AddressNotAssigned`. The HTTP listener is programmed, the HTTPRoute is accepted, and application routing has been verified using `kubectl port-forward`.

---

## Architecture Overview

### Phase 0 — Docker Compose Architecture

The initial deployment uses Docker Compose to run three application services:

- Frontend container.
- Backend container.
- PostgreSQL container.

**Application request flow:**

```text
User Browser
     |
     v
Frontend (Nginx)
     |
     | /api/
     v
Backend (Flask API)
     |
     v
PostgreSQL Database
```

**Architecture diagram:**

![Docker Compose Architecture](architecture/phase-0-docker-architecture.png)

### Phase 1 — Local Kubernetes Architecture

The application is deployed on a local Kubernetes cluster created using KIND.

The deployment includes:

- Namespace: `secure-event`
- Frontend Deployment and ClusterIP Service.
- Backend Deployment and ClusterIP Service.
- PostgreSQL Deployment and ClusterIP Service.
- PostgreSQL PersistentVolumeClaim.
- Kubernetes Secret for database credentials.
- Envoy Gateway and Gateway API HTTPRoute.

**Application request flow:**

```text
                  User Browser
                       |
                       v
                 Envoy Gateway
                       |
                  HTTPRoute
                       |
              +--------+--------+
              |                 |
          Path: /api          Path: /
              |                 |
              v                 v
       Backend Service    Frontend Service
              |                 |
              v                 v
         Backend Pod        Frontend Pod
              |
              v
       PostgreSQL Service
              |
              v
        PostgreSQL Pod
              |
              v
        PostgreSQL PVC
```

**Gateway routing rules:**

| Path | Backend Service | Port |
|---|---|---|
| `/api` | `backend-service` | 5000 |
| `/` | `frontend-service` | 80 |

**Architecture diagram:**

![KIND Kubernetes Architecture](architecture/phase-1-kind-architecture.png)

*Note: The existing diagram is retained as a high-level architecture illustration. Detailed Envoy Gateway routing and storage implementation are documented above and in the Kubernetes deployment guide.*

---

## Repository Structure

```text
cloud-native-event-management-platform/
│
├── architecture/
│   ├── phase-0-docker-architecture.png
│   └── phase-1-kind-architecture.png
│
├── backend/
│   ├── app.py
│   ├── config.py
│   ├── Dockerfile
│   ├── models/
│   │   ├── db.py
│   │   └── user.py
│   ├── routes/
│   │   ├── auth.py
│   │   ├── bookings.py
│   │   └── events.py
│   └── requirements.txt
│
├── frontend/
│   ├── Dockerfile
│   ├── index.html
│   ├── script.js
│   ├── style.css
│   └── nginx/
│       └── default.conf.template
│
├── kubernetes/
│   ├── namespace.yaml
│   ├── kind/
│   │   └── cluster-config.yaml
│   ├── backend/
│   │   ├── deployment.yaml
│   │   └── service.yaml
│   ├── frontend/
│   │   ├── deployment.yaml
│   │   └── service.yaml
│   ├── postgres/
│   │   ├── deployment.yaml
│   │   ├── service.yaml
│   │   ├── pvc.yaml
│   │   └── secret.yaml
│   └── gateway/
│       ├── gatewayclass.yaml
│       ├── gateway.yaml
│       └── httproute.yaml
│
├── docs/
│   ├── 01-project-overview.md
│   ├── 02-docker-deployment.md
│   ├── 03-kind-kubernetes-deployment.md
│   ├── 04-troubleshooting.md
│   ├── 05-lessons-learned.md
│   └── 06-roadmap.md
│
├── .gitignore
├── docker-compose.yml
└── README.md
```

---

## Technology Stack

### Containers and Orchestration

- Docker
- Docker Compose
- Kubernetes
- KIND

### Kubernetes Networking and Storage

- Envoy Gateway
- Kubernetes Gateway API
- HTTPRoute
- ClusterIP Services
- Persistent Volumes
- Persistent Volume Claims

### Cloud and Infrastructure

- AWS — planned cloud deployment.
- Amazon EKS — planned Kubernetes deployment.
- Amazon ECR — planned container registry.
- Terraform — planned Infrastructure as Code implementation.

### Application Technologies

- Python
- Flask
- HTML
- CSS
- JavaScript
- Nginx
- PostgreSQL

### DevOps and Automation

- Git
- GitHub
- GitHub Actions — planned CI/CD implementation.

### Security and DevSecOps

Planned tools and practices include:

- Trivy — container image scanning.
- Kubernetes RBAC.
- Kubernetes Network Policies.
- Security Context hardening.
- kube-bench — Kubernetes benchmark assessment.
- Falco / Wazuh — runtime security monitoring.

---

## Documentation

Detailed implementation guides and practical learning notes are maintained in the `docs/` directory.

| Document | Description |
|---|---|
| [Project Overview](docs/01-project-overview.md) | Project objectives, architecture, and scope |
| [Docker Deployment](docs/02-docker-deployment.md) | Dockerfiles, Compose, networking, and deployment |
| [KIND Kubernetes Deployment](docs/03-kind-kubernetes-deployment.md) | Cluster setup, workloads, Gateway API, storage, and validation |
| [Troubleshooting](docs/04-troubleshooting.md) | Practical troubleshooting scenarios and solutions |
| [Lessons Learned](docs/05-lessons-learned.md) | Engineering observations and key learnings |
| [Project Roadmap](docs/06-roadmap.md) | Upcoming cloud, Kubernetes, and automation phases |

---

## Quick Start

### Prerequisites

For Docker Compose deployment:

- Linux, macOS, or Windows with a supported Docker environment.
- Docker Engine.
- Docker Compose plugin.

For local Kubernetes deployment:

- Docker.
- KIND.
- kubectl.

### Clone the Repository

```bash
git clone https://github.com/karandevops18/cloud-native-event-management-platform.git

cd cloud-native-event-management-platform
```

### Run with Docker Compose

Build the images and start the application:

```bash
docker compose up --build -d
```

Check the services:

```bash
docker compose ps
```

View application logs:

```bash
docker compose logs -f
```

Application access:

| Component | Address |
|---|---|
| Frontend | http://localhost:8080 |
| Backend | Internal Compose network |
| PostgreSQL | Internal Compose network |

The frontend is published on host port `8080`. Backend and PostgreSQL ports are not directly published to the host.

Stop the application:

```bash
docker compose down
```

**Database storage note:** The current Compose configuration does not define a named PostgreSQL volume. Removing the PostgreSQL container can therefore result in loss of its container-local database data.

**Credential note:** The Compose configuration currently uses `CHANGE_ME` as a lab placeholder. Replace it with a suitable local-only value before using the configuration in a real environment. Never commit actual credentials.

For the complete setup, deployment, validation, and cleanup procedures, refer to [Docker Deployment](docs/02-docker-deployment.md).

### Run with KIND

#### 1. Create the KIND cluster

The repository includes a cluster configuration file:

```bash
kind create cluster --config kubernetes/kind/cluster-config.yaml
```

Verify the cluster:

```bash
kubectl get nodes
```

The configured cluster name is `event-platform`.

#### 2. Build application images

From the repository root:

```bash
docker build -t secure-event-backend:v1 ./backend

docker build -t secure-event-frontend:v2 ./frontend
```

#### 3. Load images into KIND

```bash
kind load docker-image secure-event-backend:v1 --name event-platform

kind load docker-image secure-event-frontend:v2 --name event-platform
```

KIND nodes use their own container image environment, so locally built application images must be loaded into the cluster.

#### 4. Deploy Kubernetes resources

Create the application namespace:

```bash
kubectl apply -f kubernetes/namespace.yaml
```

Apply the PostgreSQL Secret, storage, and Service:

```bash
kubectl apply -f kubernetes/postgres/secret.yaml

kubectl apply -f kubernetes/postgres/pvc.yaml

kubectl apply -f kubernetes/postgres/service.yaml
```

Deploy PostgreSQL:

```bash
kubectl apply -f kubernetes/postgres/deployment.yaml
```

Deploy the backend and frontend:

```bash
kubectl apply -f kubernetes/backend/service.yaml

kubectl apply -f kubernetes/backend/deployment.yaml

kubectl apply -f kubernetes/frontend/service.yaml

kubectl apply -f kubernetes/frontend/deployment.yaml
```

Verify application workloads:

```bash
kubectl get pods -n secure-event

kubectl get services -n secure-event

kubectl get pvc -n secure-event
```

#### 5. Install Envoy Gateway

Install Envoy Gateway and its bundled Gateway API CRDs:

```bash
kubectl apply --server-side -f https://github.com/envoyproxy/gateway/releases/download/v1.10.0/install.yaml
```

Verify the controller:

```bash
kubectl get pods -n envoy-gateway-system
```

Apply Gateway API resources:

```bash
kubectl apply -f kubernetes/gateway/gatewayclass.yaml

kubectl apply -f kubernetes/gateway/gateway.yaml

kubectl apply -f kubernetes/gateway/httproute.yaml
```

Verify Gateway and HTTPRoute:

```bash
kubectl get gatewayclass

kubectl get gateway,httproute -n secure-event
```

#### 6. Access the application

In the current KIND environment, the Envoy LoadBalancer Service does not automatically receive an external IP.

Identify the Envoy proxy Service:

```bash
kubectl get svc -n envoy-gateway-system
```

Start port-forwarding using the Envoy proxy Service name:

```bash
kubectl port-forward --address 0.0.0.0 \
  -n envoy-gateway-system \
  svc/envoy-secure-event-event-gateway-a80bfd21 8080:80
```

Access the application from the Ubuntu VM:

```text
http://localhost:8080/
```

The application can also be accessed from a Windows host when the Ubuntu VM network and firewall permit access to the forwarded port.

**Security note:** Binding to `0.0.0.0` exposes the forwarded port on all VM interfaces. Use this only on a trusted lab network and stop the port-forward process when finished.

For the full deployment sequence, troubleshooting procedures, validation commands, and cleanup instructions, refer to [KIND Kubernetes Deployment](docs/03-kind-kubernetes-deployment.md).

---

## Application Validation

The following application-level tests have been completed in the KIND environment:

| Test | Expected result | Observed result |
|---|---|---|
| Frontend access | HTTP 200 | Passed |
| Backend health endpoint | HTTP 200 | Passed |
| User registration | Successful registration | Passed |
| User login | Successful authentication response | Passed |
| Events API | HTTP 200 | Passed |
| Bookings API | HTTP 200 | Passed |
| PostgreSQL user record | Record available in database | Passed |
| PostgreSQL Pod restart | Existing data retained | Passed |

### Database Persistence Verification

The PostgreSQL Deployment uses a PersistentVolumeClaim with:

- Storage request: `2Gi`
- Access mode: `ReadWriteOnce`
- StorageClass: `standard`

After restarting the PostgreSQL Deployment, the previously registered test user remained available in the database.

This validates data persistence across PostgreSQL Pod recreation in the current KIND environment.

---

## Future Enhancements

The upcoming development phases will introduce:

- AWS EKS deployment.
- Terraform-based infrastructure provisioning.
- Amazon ECR integration.
- GitHub Actions CI/CD automation.
- ConfigMaps for application configuration.
- Kubernetes RBAC and Network Policies.
- Resource requests and limits.
- Liveness and readiness probes.
- Container image vulnerability scanning.
- Kubernetes security validation.
- Runtime security monitoring.
- Production-grade database credential management.
- Improved application observability and monitoring.

See the [Project Roadmap](docs/06-roadmap.md) for the detailed implementation plan.

---

## Key Learning Areas

This project provides hands-on exposure to:

- Multi-container application deployment.
- Docker image creation and management.
- Docker Compose service orchestration.
- Container networking and service communication.
- Kubernetes Deployments, Pods, and Services.
- Kubernetes namespaces and service discovery.
- KIND cluster management.
- Gateway API and Envoy Gateway routing.
- Persistent storage using PVCs.
- Kubernetes Secret integration.
- Application and infrastructure troubleshooting.
- Cloud infrastructure planning.
- CI/CD and DevSecOps implementation planning.

---

## Author

**Karan Singh Rajawat**

DevOps Engineering | Cloud Engineering | Kubernetes | Infrastructure as Code

This project is part of a continuous hands-on learning journey focused on practical DevOps workflows, cloud infrastructure, container orchestration, and automation.

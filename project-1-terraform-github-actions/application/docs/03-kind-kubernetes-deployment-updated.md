# Phase 1 — Local Kubernetes Deployment Using KIND

## 1. Overview

After deploying the application using Docker Compose, the next phase focused on deploying the application workloads to Kubernetes.

A local Kubernetes cluster was created using **KIND (Kubernetes IN Docker)**. The application was deployed inside the cluster using Kubernetes Deployments, Services, a PersistentVolumeClaim, Kubernetes Secrets, and Gateway API resources.

The application consists of three primary workloads:

- **Frontend:** Nginx-based web application.
- **Backend:** Flask REST API.
- **Database:** PostgreSQL.

The frontend and backend communicate through the Envoy Gateway and Kubernetes Services. The backend connects to PostgreSQL through an internal ClusterIP Service.

### Objectives

- Understand Kubernetes fundamentals.
- Create a local Kubernetes cluster using KIND.
- Deploy a multi-tier application on Kubernetes.
- Understand Namespaces, Pods, Deployments, and Services.
- Configure internal service communication.
- Build and load local container images into KIND.
- Configure PostgreSQL persistent storage using a PVC.
- Store database credentials using a Kubernetes Secret.
- Install Envoy Gateway and configure Gateway API routing.
- Validate application functionality through the Gateway.
- Verify database connectivity and persistence.
- Understand local Kubernetes networking limitations.
- Prepare for a future AWS EKS deployment.

### Implementation status

| Component | Implementation |
|---|---|
| Local Kubernetes cluster | KIND |
| Cluster name | `event-platform` |
| Application namespace | `secure-event` |
| Frontend | Nginx |
| Backend | Flask |
| Database | PostgreSQL 17 |
| Application Services | ClusterIP |
| Persistent storage | PVC, 2Gi |
| Database credentials | Kubernetes Secret |
| External HTTP routing | Envoy Gateway |
| Routing configuration | Gateway API |
| Application access | Envoy Gateway port-forward |
| Application validation | Browser, curl, PostgreSQL query |

---

## 2. Why KIND?

KIND stands for **Kubernetes IN Docker**.

It is a tool used to run local Kubernetes clusters using Docker containers as Kubernetes nodes.

Instead of provisioning virtual machines or cloud infrastructure, KIND creates a Kubernetes environment locally.

### Benefits

- Lightweight local Kubernetes environment.
- Fast cluster creation and deletion.
- Useful for Kubernetes learning.
- Supports Kubernetes manifests and standard kubectl workflows.
- No cloud infrastructure charges for the Kubernetes control plane.
- Useful for local development and testing.

### How KIND Works

KIND creates Docker containers that function as Kubernetes nodes.

Conceptually:

```text
Local Machine / Ubuntu VM
          |
          v
      Docker Engine
          |
          v
     KIND Cluster
          |
          v
  Control Plane Node
          |
          v
 Kubernetes Workloads
          |
    +-----+------+
    |     |      |
    v     v      v
 Frontend Backend PostgreSQL
```

The actual cluster in this project uses one control-plane node.

### Important Limitations

KIND is primarily intended for local development and testing.

Its networking and infrastructure behavior differs from managed Kubernetes environments such as AWS EKS.

For example:

- KIND nodes run inside Docker containers.
- External networking may require port forwarding or additional Docker network configuration.
- Cloud-managed load balancers are not automatically available.
- Cloud IAM and managed infrastructure integrations are not provided by default.
- Persistent storage behavior depends on the local storage provisioner and cluster lifecycle.

KIND is useful for learning Kubernetes concepts, but it does not reproduce every aspect of a production cloud environment.

---

## 3. Architecture

Phase 1 uses Kubernetes to manage the frontend, backend, and PostgreSQL workloads.

### 3.1 Architecture Components

#### Kubernetes Control Plane

The control plane manages the Kubernetes cluster.

Its responsibilities include:

- Managing cluster state.
- Scheduling workloads.
- Processing API requests.
- Maintaining desired resource state.
- Coordinating cluster operations.

KIND provisions the control plane as part of the local cluster.

#### Frontend Workload

The frontend runs inside a Kubernetes Pod using Nginx.

Responsibilities:

- Serve HTML.
- Serve CSS.
- Serve JavaScript.
- Provide the application interface.
- Communicate with the backend API through the browser's relative API path.

The frontend JavaScript uses:

```javascript
const API_URL = "/api";
```

#### Backend Workload

The backend runs inside a Kubernetes Pod using Flask.

Responsibilities:

- Handle application requests.
- Process user registration and login.
- Communicate with PostgreSQL.
- Return API responses.

#### PostgreSQL Workload

PostgreSQL runs inside a Kubernetes Pod.

Responsibilities:

- Store user records.
- Process database queries.
- Provide relational database functionality.
- Accept internal connections from the backend.

PostgreSQL data is mounted on a PersistentVolumeClaim.

#### Envoy Gateway

Envoy Gateway provides HTTP routing into the application.

It uses Kubernetes Gateway API resources:

- GatewayClass
- Gateway
- HTTPRoute

The HTTPRoute sends:

- `/api` requests to `backend-service:5000`.
- `/` requests to `frontend-service:80`.

### 3.2 Application Request Flow

```text
                 User Browser
                      |
                      v
               Envoy Gateway
                      |
                      v
                  HTTPRoute
                      |
              +-------+-------+
              |               |
         /api requests     / requests
              |               |
              v               v
       Backend Service   Frontend Service
              |               |
              v               v
         Backend Pod     Frontend Pod
              |
              v
       PostgreSQL Service
              |
              v
        PostgreSQL Pod
              |
              v
       PersistentVolume
```

### 3.3 Important Networking Detail

The browser does not directly resolve Kubernetes internal Service DNS names.

The browser accesses the application through the Envoy Gateway endpoint.

The frontend JavaScript sends requests to the relative path `/api`. The browser therefore sends API requests to the same host and port used for the frontend.

Envoy Gateway routes those requests to the backend Service.

The backend uses the Kubernetes Service name `postgres-service` to communicate with PostgreSQL.

---

## 4. Prerequisites

The following tools are required before creating the KIND cluster.

### 4.1 Docker Engine

KIND uses Docker containers as Kubernetes nodes.

Verify Docker installation:

```bash
docker --version
```

Check Docker daemon:

```bash
sudo systemctl status docker
```

Verify Docker connectivity:

```bash
docker info
```

### 4.2 Docker Compose

Verify:

```bash
docker compose version
```

### 4.3 kubectl

`kubectl` is the command-line tool used to interact with Kubernetes clusters.

Verify:

```bash
kubectl version --client
```

### 4.4 KIND

Verify:

```bash
kind version
```

### 4.5 Verify All Prerequisites

```bash
docker --version
docker compose version
kubectl version --client
kind version
```

### 4.6 Environment Used During Validation

The following versions were observed in the lab environment:

| Component | Observed version |
|---|---|
| Operating System | Ubuntu 26.04 LTS |
| Docker Engine | 29.10.0 |
| Docker Compose | 5.8.0 |
| Docker Buildx | 0.39.1 |
| kubectl | v1.37.3 |
| KIND | v0.33.0 |
| Kubernetes node image | v1.37.0 |
| Envoy Gateway | v1.10.0 |
| Gateway API CRDs | v1.6.1 |

Versions may differ in another environment.

### What Are We Checking?

- Docker is installed and running.
- Docker Compose is available.
- kubectl is installed.
- KIND is installed.
- The local machine is ready to create a Kubernetes cluster.

---

## 5. KIND Cluster Creation

A local Kubernetes cluster was created using KIND.

The cluster name used in this implementation is:

```text
event-platform
```

### 5.1 KIND Cluster Configuration

File:

```text
kubernetes/kind/cluster-config.yaml
```

Configuration:

```yaml
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4

name: event-platform

nodes:
  - role: control-plane
```

This configuration creates a single-node KIND cluster with one control-plane node.

### 5.2 Create the Cluster

Run from the project root:

```bash
kind create cluster --config kubernetes/kind/cluster-config.yaml
```

KIND performs several operations:

1. Downloads the required Kubernetes node image if it is not already available.
2. Creates a Docker container for the cluster node.
3. Configures the Kubernetes control plane.
4. Configures cluster networking.
5. Starts the required Kubernetes components.
6. Configures the local kubeconfig context.

### 5.3 Verify Cluster Information

```bash
kubectl cluster-info
```

### 5.4 Verify Kubernetes Nodes

```bash
kubectl get nodes -o wide
```

The node should eventually reach the `Ready` status.

Observed node name:

```text
event-platform-control-plane
```

### 5.5 Verify KIND Cluster

```bash
kind get clusters
```

Expected cluster name:

```text
event-platform
```

### 5.6 Verify kubectl Context

```bash
kubectl config current-context
```

Expected context:

```text
kind-event-platform
```

### 5.7 Verify Docker Container

```bash
docker ps
```

The KIND control-plane container should be visible.

### What Does This Validate?

- KIND cluster creation succeeded.
- Kubernetes API server is accessible.
- kubectl is configured to communicate with the cluster.
- The cluster node is available.

---

## 6. Namespace Creation

A dedicated Kubernetes namespace was created for the application.

### What Is a Namespace?

A Namespace provides logical separation of Kubernetes resources within a cluster.

It helps organize workloads and makes it easier to manage related resources.

For this project, application resources are grouped under:

```text
secure-event
```

### 6.1 Namespace Manifest

File:

```text
kubernetes/namespace.yaml
```

Configuration:

```yaml
apiVersion: v1
kind: Namespace
metadata:
  name: secure-event
```

### 6.2 Apply Namespace

```bash
kubectl apply -f kubernetes/namespace.yaml
```

### 6.3 Verify Namespace

```bash
kubectl get namespaces
```

Check the specific namespace:

```bash
kubectl get namespace secure-event
```

### 6.4 Why Use a Dedicated Namespace?

Benefits:

- Groups application resources together.
- Simplifies resource management.
- Helps organize multi-application clusters.
- Makes namespace-scoped commands easier.

Example:

```bash
kubectl get pods -n secure-event
```

This command lists Pods inside the application namespace.

---

## 7. Kubernetes Resource Structure

The Kubernetes manifests are organized by application component.

### 7.1 Project Structure

The relevant Kubernetes directory structure is:

```text
kubernetes/
│
├── namespace.yaml
│
├── kind/
│   └── cluster-config.yaml
│
├── postgres/
│   ├── deployment.yaml
│   ├── service.yaml
│   ├── pvc.yaml
│   └── secret.yaml
│
├── backend/
│   ├── deployment.yaml
│   └── service.yaml
│
├── frontend/
│   ├── deployment.yaml
│   └── service.yaml
│
└── gateway/
    ├── gatewayclass.yaml
    ├── gateway.yaml
    └── httproute.yaml
```

### 7.2 Resource Overview

| Resource | Kubernetes object | Purpose |
|---|---|---|
| Namespace | Namespace | Groups application resources |
| KIND configuration | Cluster config | Defines local cluster |
| PostgreSQL | Deployment | Manages database Pod |
| PostgreSQL | Service | Provides internal database access |
| PostgreSQL | PersistentVolumeClaim | Requests persistent storage |
| PostgreSQL credentials | Secret | Stores database credentials |
| Backend | Deployment | Manages Flask Pod |
| Backend | Service | Provides internal backend access |
| Frontend | Deployment | Manages Nginx Pod |
| Frontend | Service | Provides internal frontend access |
| GatewayClass | GatewayClass | Defines the Gateway controller |
| Gateway | Gateway | Defines the HTTP listener |
| HTTPRoute | HTTPRoute | Defines frontend and backend routing |

### 7.3 Why Use Deployments?

A Deployment manages the desired state of application Pods.

It allows Kubernetes to:

- Create Pods.
- Maintain the configured replica count.
- Replace failed Pods.
- Manage application updates.
- Perform rolling updates.

### 7.4 Why Use Services?

Pods are temporary resources. Their IP addresses can change when Pods are recreated.

A Kubernetes Service provides a stable network endpoint for accessing a group of Pods.

This avoids configuring application components with changing Pod IP addresses.

### 7.5 Why Use a PersistentVolumeClaim?

A PersistentVolumeClaim requests storage for an application.

In this project, PostgreSQL uses a PVC to keep its database files outside the replaceable Pod container filesystem.

### 7.6 Why Use Kubernetes Secrets?

A Kubernetes Secret provides a resource for storing sensitive configuration such as database usernames and passwords.

The backend and PostgreSQL workloads consume the Secret through environment variables.

### 7.7 Why Use Gateway API?

Gateway API provides Kubernetes resources for managing traffic routing.

In this project:

- GatewayClass identifies the Envoy Gateway controller.
- Gateway defines the HTTP listener.
- HTTPRoute defines which application Service receives a request.

---

## 8. PostgreSQL Deployment, Secret and Persistent Storage

PostgreSQL was deployed first because the backend depends on the database.

This implementation uses a Deployment, ClusterIP Service, Kubernetes Secret, and PersistentVolumeClaim.

### 8.1 Database Credentials Secret

Manifest:

```text
kubernetes/postgres/secret.yaml
```

Configuration:

```yaml
apiVersion: v1
kind: Secret
metadata:
  name: postgres-secret
  namespace: secure-event
type: Opaque
stringData:
  DB_USER: eventadmin
  DB_PASSWORD: CHANGE_ME
```

`CHANGE_ME` is a placeholder used in the lab manifest.

Replace it with a suitable local lab password before applying the manifest. Never commit real credentials to a public Git repository.

Apply:

```bash
kubectl apply -f kubernetes/postgres/secret.yaml
```

Verify Secret metadata:

```bash
kubectl get secret postgres-secret -n secure-event
```

Inspect the Secret without displaying its values:

```bash
kubectl describe secret postgres-secret -n secure-event
```

**Security note:** Kubernetes Secret values are not automatically encrypted at rest in every cluster configuration. Base64 encoding is not encryption. Production environments should use encryption at rest, appropriate RBAC, and a dedicated secrets-management solution where appropriate.

### 8.2 PostgreSQL PersistentVolumeClaim

Manifest:

```text
kubernetes/postgres/pvc.yaml
```

Configuration:

```yaml
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: postgres-pvc
  namespace: secure-event
spec:
  accessModes:
    - ReadWriteOnce
  storageClassName: standard
  resources:
    requests:
      storage: 2Gi
```

The PVC requests:

- Storage class: `standard`
- Capacity: `2Gi`
- Access mode: `ReadWriteOnce`

Apply:

```bash
kubectl apply -f kubernetes/postgres/pvc.yaml
```

Verify:

```bash
kubectl get pvc -n secure-event
```

Detailed information:

```bash
kubectl describe pvc postgres-pvc -n secure-event
```

### 8.3 PersistentVolume Verification

```bash
kubectl get pv
```

During validation, the PVC reached the `Bound` state and was associated with a dynamically provisioned PersistentVolume.

The observed storage provisioner was the KIND local-path provisioner.

The PVC was bound to a 2Gi volume.

### 8.4 PostgreSQL Deployment

Manifest:

```text
kubernetes/postgres/deployment.yaml
```

The PostgreSQL Deployment uses:

- Image: `postgres:17`
- Container port: `5432`
- Database name: `eventdb`
- Username from `postgres-secret`
- Password from `postgres-secret`
- PVC mount: `postgres-pvc`
- Mount path: `/var/lib/postgresql/data`

Apply:

```bash
kubectl apply -f kubernetes/postgres/deployment.yaml
```

### 8.5 PostgreSQL Service

Manifest:

```text
kubernetes/postgres/service.yaml
```

The PostgreSQL Service provides internal access to the database.

Service configuration observed:

- Service name: `postgres-service`
- Type: `ClusterIP`
- Port: `5432`

Apply:

```bash
kubectl apply -f kubernetes/postgres/service.yaml
```

### 8.6 Verify PostgreSQL Resources

```bash
kubectl get pods -n secure-event
```

```bash
kubectl get deployments -n secure-event
```

```bash
kubectl get services -n secure-event
```

```bash
kubectl get pvc -n secure-event
```

### 8.7 Wait for PostgreSQL

```bash
kubectl rollout status deployment/postgres -n secure-event
```

Check logs:

```bash
kubectl logs deployment/postgres -n secure-event
```

Verify database readiness:

```bash
kubectl exec -n secure-event deployment/postgres -- \
  pg_isready -U eventadmin -d eventdb
```

Observed response:

```text
/var/run/postgresql:5432 - accepting connections
```

### 8.8 PostgreSQL Service Discovery

The backend uses the PostgreSQL Service name to connect to the database.

```text
DB_HOST=postgres-service
DB_PORT=5432
DB_NAME=eventdb
```

Kubernetes DNS resolves the Service name to its cluster IP.

### 8.9 Important Storage Behavior

The PVC provides persistence across PostgreSQL Pod recreation while the PVC and its backing storage remain available.

It does not mean data will survive deletion of the PVC, deletion of its backing volume, or deletion of the entire KIND cluster.

The observed PersistentVolume reclaim policy was `Delete`.

Therefore, deleting the PVC can cause the backing volume and its data to be removed.

---

## 9. Backend Image Preparation

KIND runs Kubernetes nodes inside Docker containers.

A Docker image built on the host machine is not automatically available inside the KIND cluster.

Locally built application images must therefore be loaded into KIND.

### 9.1 Build Backend Image

For a clean deployment from this repository, run from the project root:

```bash
docker build -t secure-event-backend:v1 ./backend
```

### 9.2 Verify Image

```bash
docker images secure-event-backend
```

Expected repository and tag:

```text
secure-event-backend   v1
```

### 9.3 Load Image into KIND

```bash
kind load docker-image secure-event-backend:v1 --name event-platform
```

This makes the local backend image available inside the KIND node.

### 9.4 Verify Image Inside KIND Node

For this single-node cluster:

```bash
docker exec event-platform-control-plane crictl images
```

Look for:

```text
secure-event-backend
```

with tag:

```text
v1
```

### 9.5 Image Pull Policy

The backend Deployment uses:

```yaml
imagePullPolicy: Never
```

This tells Kubernetes not to pull the image from an external registry.

The image must already be available inside the cluster node.

### Important Implementation History

During the recorded deployment, the backend image was retagged from an existing local project image and loaded into KIND. The frontend image was rebuilt from the new repository as `secure-event-frontend:v2`.

The build-and-load commands above describe a reproducible clean build procedure for the repository. The backend build from the new repository should be run if you want to independently verify its image provenance.

---

## 10. Backend Deployment

After preparing the backend image, the Flask application can be deployed.

### 10.1 Backend Deployment Manifest

File:

```text
kubernetes/backend/deployment.yaml
```

The Deployment defines:

- Backend container image.
- Application port.
- Environment variables.
- Desired replica count.
- Image pull policy.
- Database connection configuration.

The backend uses:

```text
DB_HOST=postgres-service
DB_PORT=5432
DB_NAME=eventdb
```

The database username and password are obtained from the Kubernetes Secret.

### 10.2 Backend Service

File:

```text
kubernetes/backend/service.yaml
```

The backend Service is configured as a ClusterIP Service.

The observed configuration:

| Setting | Value |
|---|---|
| Service name | `backend-service` |
| Type | ClusterIP |
| Service port | 5000 |
| Target port | 5000 |

Apply:

```bash
kubectl apply -f kubernetes/backend/service.yaml
```

### 10.3 Apply Backend Deployment

```bash
kubectl apply -f kubernetes/backend/deployment.yaml
```

Wait for rollout:

```bash
kubectl rollout status deployment/backend -n secure-event
```

### 10.4 Verify Backend Resources

```bash
kubectl get pods -n secure-event
```

```bash
kubectl get deployments -n secure-event
```

```bash
kubectl get svc -n secure-event
```

### 10.5 Verify Backend Logs

```bash
kubectl logs deployment/backend -n secure-event
```

During validation, the logs showed:

```text
Attempt 1: Connecting to database...
Database connection successful!
 * Serving Flask app 'app'
 * Debug mode: off
 * Running on all addresses (0.0.0.0)
 * Running on http://127.0.0.1:5000
```

The backend successfully connected to PostgreSQL.

**Production consideration:** The Flask development server warning was present in the application logs. A production deployment should use a production-grade WSGI server rather than the Flask development server.

---

## 11. Backend Health Validation

The Flask backend exposes a health endpoint.

The endpoint can be tested using Kubernetes port forwarding.

### 11.1 Start Backend Port Forwarding

Run:

```bash
kubectl port-forward service/backend-service 5000:5000 -n secure-event
```

Keep this terminal session running.

### 11.2 Test Backend Health

Open another terminal:

```bash
curl -i http://localhost:5000/health
```

Expected response body:

```json
{
  "status": "healthy"
}
```

Observed HTTP status:

```text
HTTP 200 OK
```

### 11.3 What Does This Validate?

- Port forwarding is working.
- The backend Service can route requests to the backend Pod.
- The Flask application responds to the health endpoint.

### 11.4 Important Health Endpoint Limitation

The current `/health` endpoint does not execute a database query.

Therefore, an HTTP 200 response confirms that the Flask health endpoint responds, but does not independently prove PostgreSQL connectivity.

Database connectivity was verified separately through backend logs and successful registration/database operations.

---

## 12. Frontend Image Preparation

The frontend is deployed as a Kubernetes workload using Nginx.

### 12.1 Frontend API Configuration

The frontend JavaScript uses a relative API path:

```javascript
const API_URL = "/api";
```

This is important because the browser sends API requests to the same host and port as the frontend.

Envoy Gateway then routes the `/api` path to the backend Service.

### 12.2 Nginx Configuration

File:

```text
frontend/nginx/default.conf.template
```

Configuration:

```nginx
server {
    listen 80;
    server_name _;

    root /usr/share/nginx/html;
    index index.html;

    location / {
        try_files $uri $uri/ =404;
    }

    location /api/ {
        proxy_pass http://${BACKEND_HOST}:5000;

        proxy_http_version 1.1;

        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
```

The frontend container uses the `BACKEND_HOST` environment variable.

The Dockerfile includes:

```dockerfile
ENV BACKEND_HOST=backend
ENV NGINX_ENVSUBST_FILTER=^BACKEND_HOST$
```

The environment substitution filter ensures that `BACKEND_HOST` is substituted while Nginx variables such as `$host` and `$scheme` are preserved.

### 12.3 Build Frontend Image

Run from the project root:

```bash
docker build -t secure-event-frontend:v2 ./frontend
```

### 12.4 Verify Image

```bash
docker images secure-event-frontend
```

The deployed image tag is:

```text
secure-event-frontend:v2
```

### 12.5 Load Image into KIND

```bash
kind load docker-image secure-event-frontend:v2 --name event-platform
```

### 12.6 Verify Image Inside KIND Node

```bash
docker exec event-platform-control-plane crictl images
```

Look for:

```text
secure-event-frontend
```

with tag:

```text
v2
```

### 12.7 Why Load the Frontend Image?

The frontend Deployment uses:

```yaml
imagePullPolicy: Never
```

Loading the image ensures that the KIND node can use it to create the frontend Pod.

### Important Image Version Note

The earlier frontend image tag `v1` contained an outdated API URL configuration.

The frontend was rebuilt as `v2` from the new repository and the Deployment was updated to use that image.

This is an important troubleshooting lesson: rebuilding an image is not sufficient by itself. The updated image must also be loaded into KIND and the Deployment must reference the correct tag.

---

## 13. Frontend Deployment

### 13.1 Frontend Deployment Manifest

File:

```text
kubernetes/frontend/deployment.yaml
```

The Deployment defines the Nginx frontend workload.

The deployed image is:

```text
secure-event-frontend:v2
```

### 13.2 Frontend Service

File:

```text
kubernetes/frontend/service.yaml
```

The frontend Service provides an internal ClusterIP endpoint.

Observed configuration:

| Setting | Value |
|---|---|
| Service name | `frontend-service` |
| Type | ClusterIP |
| Service port | 80 |
| Target port | 80 |

### 13.3 Apply Frontend Resources

```bash
kubectl apply -f kubernetes/frontend/service.yaml
kubectl apply -f kubernetes/frontend/deployment.yaml
```

### 13.4 Verify Frontend Rollout

```bash
kubectl rollout status deployment/frontend -n secure-event
```

### 13.5 Verify Frontend Resources

```bash
kubectl get pods -n secure-event
kubectl get deployments -n secure-event
kubectl get services -n secure-event
```

### 13.6 Verify Frontend API Configuration

The served frontend JavaScript should contain:

```javascript
const API_URL = "/api";
```

A stale image can cause the browser to use an outdated API address.

The application was verified with the rebuilt `secure-event-frontend:v2` image.

---

## 14. Kubernetes Networking and Service Discovery

Kubernetes Services provide stable endpoints for application communication.

### 14.1 What Is a ClusterIP Service?

ClusterIP is the default Kubernetes Service type.

It provides an internal IP address that can be accessed from within the Kubernetes cluster.

In this project, all three application Services use ClusterIP:

- `postgres-service`
- `backend-service`
- `frontend-service`

### 14.2 PostgreSQL Service

The backend connects to PostgreSQL through:

```text
postgres-service:5432
```

Kubernetes DNS resolves the Service name to the Service's cluster IP.

The Service routes traffic to the matching PostgreSQL Pod.

### 14.3 Backend Service

The backend Service exposes port:

```text
5000
```

The HTTPRoute sends `/api` requests to this Service.

### 14.4 Frontend Service

The frontend Service exposes port:

```text
80
```

The HTTPRoute sends `/` requests to this Service.

### 14.5 Inspect Kubernetes Services

```bash
kubectl get svc -n secure-event
```

Detailed information:

```bash
kubectl describe svc postgres-service -n secure-event
kubectl describe svc backend-service -n secure-event
kubectl describe svc frontend-service -n secure-event
```

### 14.6 Inspect Pod IP Addresses

```bash
kubectl get pods -n secure-event -o wide
```

This displays:

- Pod name.
- Pod status.
- Restart count.
- Node assignment.
- Pod IP address.

### 14.7 Inspect Service Endpoints

```bash
kubectl get endpoints -n secure-event
```

EndpointSlices can also be inspected:

```bash
kubectl get endpointslices -n secure-event
```

This helps verify whether Services have matching Pod endpoints.

### 14.8 Why ClusterIP Instead of NodePort?

The application Services are internal ClusterIP Services.

External HTTP routing is handled by Envoy Gateway.

This separates application workloads from the external traffic entry point and avoids exposing each application Service individually.

---

## 15. Envoy Gateway and Kubernetes Gateway API

Envoy Gateway was installed to provide HTTP routing into the application.

### 15.1 What Is Gateway API?

Gateway API is a Kubernetes API for managing traffic routing.

It provides resources that separate infrastructure-level traffic handling from application routing configuration.

Important resources used in this project:

| Resource | Purpose |
|---|---|
| GatewayClass | Identifies the Gateway controller |
| Gateway | Defines the listener and traffic entry point |
| HTTPRoute | Defines HTTP routing rules |

### 15.2 Install Envoy Gateway

The lab used Envoy Gateway version `v1.10.0`.

Install using the official release manifest:

```bash
kubectl apply --server-side -f https://github.com/envoyproxy/gateway/releases/download/v1.10.0/install.yaml
```

The installation includes the Envoy Gateway controller and the Gateway API CRDs required by the release.

### 15.3 Verify Envoy Gateway Namespace

```bash
kubectl get namespaces
```

The controller namespace is:

```text
envoy-gateway-system
```

### 15.4 Verify Envoy Gateway Pods

```bash
kubectl get pods -n envoy-gateway-system
```

During validation, the controller Pod reached:

```text
1/1 Running
```

The Envoy proxy Pod reached:

```text
2/2 Running
```

### 15.5 Verify Gateway API CRDs

```bash
kubectl get crds | grep gateway
```

The Gateway API resources should be available before applying Gateway API manifests.

### 15.6 GatewayClass Manifest

File:

```text
kubernetes/gateway/gatewayclass.yaml
```

Configuration:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: GatewayClass
metadata:
  name: eg
spec:
  controllerName: gateway.envoyproxy.io/gatewayclass-controller
```

Apply:

```bash
kubectl apply -f kubernetes/gateway/gatewayclass.yaml
```

Verify:

```bash
kubectl get gatewayclass
```

The observed GatewayClass was named:

```text
eg
```

Its Accepted condition was `True`.

### 15.7 Gateway Manifest

File:

```text
kubernetes/gateway/gateway.yaml
```

Configuration:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: event-gateway
  namespace: secure-event
spec:
  gatewayClassName: eg
  listeners:
    - name: http
      protocol: HTTP
      port: 80
      allowedRoutes:
        namespaces:
          from: Same
```

Apply:

```bash
kubectl apply -f kubernetes/gateway/gateway.yaml
```

Verify:

```bash
kubectl get gateway -n secure-event
```

Detailed conditions:

```bash
kubectl describe gateway event-gateway -n secure-event
```

### 15.8 HTTPRoute Manifest

File:

```text
kubernetes/gateway/httproute.yaml
```

Configuration:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: event-route
  namespace: secure-event
spec:
  parentRefs:
    - name: event-gateway
  rules:
    - matches:
        - path:
            type: PathPrefix
            value: /api
      backendRefs:
        - name: backend-service
          port: 5000
    - matches:
        - path:
            type: PathPrefix
            value: /
      backendRefs:
        - name: frontend-service
          port: 80
```

Apply:

```bash
kubectl apply -f kubernetes/gateway/httproute.yaml
```

Verify:

```bash
kubectl get httproute -n secure-event
```

Detailed information:

```bash
kubectl describe httproute event-route -n secure-event
```

### 15.9 Understand the Routing Rules

The HTTPRoute has two path rules.

| Request path | Destination Service | Destination port |
|---|---|---:|
| `/api` | `backend-service` | 5000 |
| `/` | `frontend-service` | 80 |

The `/api` rule is more specific than `/` and routes API traffic to the backend.

The `/` rule handles the frontend application.

### 15.10 Verify Gateway Conditions

During validation, the Gateway reported:

| Condition | Observed status |
|---|---|
| Accepted | True |
| Programmed | False |
| Programmed reason | AddressNotAssigned |
| Listener Programmed | True |
| Listener Accepted | True |
| Listener ResolvedRefs | True |
| Attached Routes | 1 |

The HTTPRoute reported:

| Condition | Observed status |
|---|---|
| Accepted | True |
| ResolvedRefs | True |

### 15.11 Why Is Gateway Programmed False?

The Envoy proxy Service was created as a LoadBalancer Service.

However, the local KIND environment did not have a load-balancer implementation assigning an external IP address.

The Service therefore showed:

```text
EXTERNAL-IP   <pending>
```

The Gateway reported:

```text
Programmed=False
Reason=AddressNotAssigned
```

This does not mean the HTTP listener and HTTPRoute were rejected.

The listener was programmed and accepted, the HTTPRoute was accepted, and the application was successfully tested through the Envoy proxy using port forwarding.

**Important:** This lab did not install MetalLB or another load-balancer implementation. The external IP remained pending.

---

## 16. Envoy Gateway Access and Port Forwarding

KIND runs inside Docker containers, so external access behaves differently from a Kubernetes cluster running directly on a VM or physical machine.

In this implementation, application access was validated through Envoy Gateway port forwarding.

### 16.1 Identify the Envoy Proxy Service

List Services:

```bash
kubectl get svc -n envoy-gateway-system
```

Identify the Envoy proxy Service associated with the `event-gateway`.

The generated Service name may differ between deployments.

The Service observed during this lab was:

```text
envoy-secure-event-event-gateway-a80bfd21
```

### 16.2 Start Envoy Gateway Port Forwarding

Use the actual Service name returned by the previous command.

Example for the observed environment:

```bash
kubectl port-forward --address 0.0.0.0 \
  -n envoy-gateway-system \
  svc/envoy-secure-event-event-gateway-a80bfd21 \
  8080:80
```

Keep this terminal running.

The port mapping is:

```text
VM port 8080 -> Envoy Service port 80
```

The Envoy proxy receives the HTTP request and routes it according to the HTTPRoute configuration.

### 16.3 Access from the Ubuntu VM

Open:

```text
http://localhost:8080/
```

### 16.4 Access from Windows Host

If the Ubuntu VM is reachable from the Windows host, open:

```text
http://<VM-IP>:8080/
```

Replace `<VM-IP>` with the current IP address of the Ubuntu VM.

The VM IP can be checked with:

```bash
hostname -I
```

### 16.5 Why Use `--address 0.0.0.0`?

By default, kubectl port-forward generally listens on loopback.

The option:

```bash
--address 0.0.0.0
```

makes the port-forward listener bind to all available network interfaces.

This allows another machine, such as the Windows host, to connect if the network and firewall permit it.

**Security consideration:** Use this only on a trusted lab network. For local-only access, omit `--address 0.0.0.0`.

Port forwarding is useful for development and testing, but it is not a production ingress solution.

---

## 17. Kubernetes Workload and Application Validation

After deploying all components, validate the Kubernetes resources and the complete application request flow.

### 17.1 Check Pods

```bash
kubectl get pods -n secure-event
```

The application Pods should reach the `Running` status.

### 17.2 Check Deployments

```bash
kubectl get deployments -n secure-event
```

Verify the configured replica counts.

### 17.3 Check Services

```bash
kubectl get services -n secure-event
```

Verify:

- `postgres-service`
- `backend-service`
- `frontend-service`

### 17.4 Check PVC

```bash
kubectl get pvc -n secure-event
```

The PostgreSQL PVC should show:

```text
Bound
```

### 17.5 Check Gateway Resources

```bash
kubectl get gatewayclass
kubectl get gateway -n secure-event
kubectl get httproute -n secure-event
```

### 17.6 Detailed Pod Inspection

```bash
kubectl describe pods -n secure-event
```

This provides information about:

- Pod conditions.
- Container state.
- Restart count.
- Scheduling.
- Events.
- Image pull failures.

### 17.7 View Pod Logs

```bash
kubectl logs deployment/postgres -n secure-event
kubectl logs deployment/backend -n secure-event
kubectl logs deployment/frontend -n secure-event
```

### 17.8 Check Namespace Resources

```bash
kubectl get all -n secure-event
```

Note that `kubectl get all` does not display every Kubernetes resource type. Check PVCs, Secrets, and Gateway API resources separately.

### 17.9 Final Application Resource State

During validation, the application workloads reached the following state:

| Workload | Ready state |
|---|---|
| Backend | 1/1 |
| Frontend | 1/1 |
| PostgreSQL | 1/1 |

The application Services were:

| Service | Type | Port |
|---|---|---:|
| `backend-service` | ClusterIP | 5000 |
| `frontend-service` | ClusterIP | 80 |
| `postgres-service` | ClusterIP | 5432 |

The PostgreSQL PVC reached:

```text
Bound
```

with a requested capacity of:

```text
2Gi
```

---

## 18. Application Functional Testing

Infrastructure validation should be followed by application-level testing.

The application was tested through the Envoy Gateway port-forward.

### 18.1 Frontend Accessibility

Start the Envoy Gateway port-forward as described in Section 16.

Open:

```text
http://localhost:8080/
```

From the Windows host, use:

```text
http://<VM-IP>:8080/
```

Verify:

- Nginx serves the frontend page.
- HTML content loads.
- CSS and JavaScript resources load.
- Registration and login interfaces are visible.

**Observed result:** The frontend loaded successfully in the Windows browser through the Ubuntu VM.

### 18.2 Test Frontend Route Through Envoy

```bash
curl -i http://localhost:8080/
```

Observed result:

```text
HTTP 200 OK
Server: nginx
```

This validates the `/` route to the frontend Service.

### 18.3 Test Backend API Route Through Envoy

```bash
curl -i http://localhost:8080/api/events
```

Observed response:

```text
HTTP 200 OK
```

Response body:

```json
{
  "message": "Events endpoint working"
}
```

This validates the `/api` route to the backend Service.

### 18.4 Test Bookings API

```bash
curl -i http://localhost:8080/api/bookings
```

Observed response:

```text
HTTP 200 OK
```

Response body:

```json
{
  "message": "Bookings endpoint working"
}
```

### 18.5 Backend Health Endpoint

The backend health endpoint was also tested directly using a separate Service port-forward.

Start:

```bash
kubectl port-forward service/backend-service 5000:5000 -n secure-event
```

Test:

```bash
curl -i http://localhost:5000/health
```

Observed response:

```json
{
  "status": "healthy"
}
```

The health endpoint confirms backend responsiveness. Database connectivity was verified separately.

### 18.6 Backend Database Connectivity

Inspect backend logs:

```bash
kubectl logs deployment/backend -n secure-event
```

The logs showed:

```text
Attempt 1: Connecting to database...
Database connection successful!
```

This confirms that the backend successfully connected to PostgreSQL during startup.

### 18.7 User Registration Test

Open the frontend application in the browser.

Register a test account using non-sensitive test data.

The request follows this flow:

1. Browser submits the registration request.
2. Frontend JavaScript sends the request to `/api`.
3. Envoy Gateway routes the request to `backend-service`.
4. Backend validates the request.
5. Backend hashes the password.
6. Backend inserts the user record into PostgreSQL.
7. Backend returns a response.

**Observed result:** User registration completed successfully.

### 18.8 Login Test

Use the registered test account to log in.

**Observed result:** Login completed successfully and the application returned a successful login response.

### 18.9 Verify Registered User in PostgreSQL

Run:

```bash
kubectl exec -it deployment/postgres -n secure-event -- \
  psql -U eventadmin -d eventdb
```

List tables:

```sql
\dt
```

Query the users table:

```sql
SELECT id, name, email FROM users;
```

A test record was returned from PostgreSQL.

For documentation and screenshots, use a generic test email such as:

```text
test-user@example.com
```

Do not publish personal email addresses or real credentials in repository screenshots.

Exit PostgreSQL:

```sql
\q
```

### 18.10 What Does This Validate?

A successful registration followed by a PostgreSQL query demonstrates that:

- The frontend can send the API request.
- Envoy Gateway can route the request.
- The backend can process the request.
- The backend can communicate with PostgreSQL.
- PostgreSQL can store the user record.

### 18.11 Application Validation Summary

| Test | Result |
|---|---|
| Frontend `/` route | HTTP 200 |
| Backend `/api/events` route | HTTP 200 |
| Backend `/api/bookings` route | HTTP 200 |
| Backend `/health` | HTTP 200 |
| Backend database connection | Successful |
| User registration | Successful |
| User login | Successful |
| User record in PostgreSQL | Verified |

---

## 19. PostgreSQL Persistent Storage Validation

A PersistentVolumeClaim should be validated through an actual workload operation, not only by checking whether the PVC exists.

### 19.1 Verify PVC Status

```bash
kubectl get pvc -n secure-event
```

Expected state:

```text
postgres-pvc   Bound   2Gi
```

### 19.2 Verify the Database Record Before Restart

```bash
kubectl exec -n secure-event deployment/postgres -- \
  psql -U eventadmin -d eventdb \
  -c "SELECT id, name, email FROM users;"
```

Confirm that the test record exists.

### 19.3 Restart PostgreSQL Deployment

```bash
kubectl rollout restart deployment/postgres -n secure-event
```

Wait for the new Pod:

```bash
kubectl rollout status deployment/postgres -n secure-event
```

### 19.4 Verify the Database Record After Restart

```bash
kubectl exec -n secure-event deployment/postgres -- \
  psql -U eventadmin -d eventdb \
  -c "SELECT id, name, email FROM users;"
```

**Observed result:** The previously created test record remained available after the PostgreSQL Pod was recreated.

### 19.5 What Does This Validate?

This test validates that:

- PostgreSQL is using the PVC-backed storage.
- The database files are not limited to the replaceable Pod container filesystem.
- The record survived PostgreSQL Pod recreation.
- The PVC remained bound during the restart.

### 19.6 Important Validation Boundary

This test validates persistence across a Pod restart in the same KIND cluster.

It does not validate:

- Data recovery after deleting the PVC.
- Data recovery after deleting the PersistentVolume.
- Data recovery after deleting the KIND cluster.
- Backup and restore.
- Disaster recovery.
- Production-grade storage availability.

Those require separate tests and storage/backup arrangements.

---

## 20. Troubleshooting and Challenges

Several practical challenges were encountered during the local Kubernetes deployment.

### 20.1 Missing kubectl

**Symptom:** Kubernetes commands are unavailable.

Resolution:

Install kubectl and verify:

```bash
kubectl version --client
```

### 20.2 Missing KIND

**Symptom:** The KIND command is unavailable.

Resolution:

Install KIND and verify:

```bash
kind version
```

### 20.3 Namespace Not Found

**Symptom:** Resources are applied to `secure-event` before the namespace exists.

Resolution:

```bash
kubectl apply -f kubernetes/namespace.yaml
```

Verify:

```bash
kubectl get namespace secure-event
```

### 20.4 Backend Image Not Available Inside KIND

**Symptom:** The backend Pod cannot start because the image is not available.

Possible Pod event:

```text
ErrImageNeverPull
```

Reason:

The image was built on the host but was not loaded into the KIND node.

Resolution:

```bash
kind load docker-image secure-event-backend:v1 --name event-platform
```

Then inspect:

```bash
kubectl describe pod <BACKEND_POD_NAME> -n secure-event
```

### 20.5 Frontend Using a Stale Image

**Symptom:** The frontend loads an outdated API URL or uses old JavaScript.

Reason:

The earlier frontend image tag contained an outdated frontend configuration.

Resolution:

Rebuild the frontend image:

```bash
docker build -t secure-event-frontend:v2 ./frontend
```

Load it into KIND:

```bash
kind load docker-image secure-event-frontend:v2 --name event-platform
```

Update the Deployment:

```bash
kubectl set image deployment/frontend \
  frontend=secure-event-frontend:v2 \
  -n secure-event
```

Wait for rollout:

```bash
kubectl rollout status deployment/frontend -n secure-event
```

Verify the served JavaScript and confirm:

```javascript
const API_URL = "/api";
```

### 20.6 PostgreSQL Startup Delays

**Symptom:** The backend attempts to connect before PostgreSQL is ready.

Inspect PostgreSQL logs:

```bash
kubectl logs deployment/postgres -n secure-event
```

Inspect backend logs:

```bash
kubectl logs deployment/backend -n secure-event
```

Verify PostgreSQL readiness:

```bash
kubectl exec -n secure-event deployment/postgres -- \
  pg_isready -U eventadmin -d eventdb
```

Check whether the PostgreSQL Pod and Service are ready before troubleshooting backend connectivity.

### 20.7 Database Connection Failure

Inspect the backend logs:

```bash
kubectl logs deployment/backend -n secure-event
```

Verify the database configuration:

```text
DB_HOST=postgres-service
DB_PORT=5432
DB_NAME=eventdb
```

Verify the Secret metadata:

```bash
kubectl describe secret postgres-secret -n secure-event
```

Verify the PostgreSQL Service:

```bash
kubectl describe svc postgres-service -n secure-event
```

Verify the PostgreSQL Pod:

```bash
kubectl get pods -n secure-event -o wide
```

Do not print or share actual database passwords while troubleshooting.

### 20.8 Gateway External IP Pending

**Symptom:**

```text
EXTERNAL-IP   <pending>
```

Gateway condition:

```text
Programmed=False
Reason=AddressNotAssigned
```

Reason:

The local KIND cluster does not automatically provide a cloud load balancer.

Resolution used in this lab:

Use port forwarding to the Envoy proxy Service:

```bash
kubectl get svc -n envoy-gateway-system
```

Then:

```bash
kubectl port-forward --address 0.0.0.0 \
  -n envoy-gateway-system \
  svc/<ENVOY_PROXY_SERVICE_NAME> \
  8080:80
```

The HTTP listener and HTTPRoute were accepted, and application requests were successfully tested through the Envoy proxy.

### 20.9 Port Already in Use

**Symptom:**

A port-forward command reports that the local address is already in use.

Reason:

Another process is already listening on the requested local port.

Check:

```bash
sudo ss -lntp | grep -E ':5000|:8080'
```

Stop the previous port-forward process using `Ctrl+C` in its terminal.

If the original terminal is unavailable, identify the relevant process before terminating it.

Alternatively, use a different local port:

```bash
kubectl port-forward service/backend-service 5001:5000 -n secure-event
```

Then test:

```bash
curl -i http://localhost:5001/health
```

### 20.10 Windows Host Cannot Reach the Ubuntu VM

Check the VM IP:

```bash
hostname -I
```

Verify that the port-forward command uses:

```bash
--address 0.0.0.0
```

Check whether the VM firewall permits the connection.

Verify that the Windows host and Ubuntu VM can communicate over the VMware network.

Use:

```text
http://<VM-IP>:8080/
```

Do not assume the VM IP remains the same after a network or VM restart.

### 20.11 Nginx Environment Variable Substitution Issues

**Symptom:** Nginx configuration fails or variables such as `$host` are unexpectedly substituted.

Check:

```text
frontend/nginx/default.conf.template
```

The frontend Dockerfile uses:

```dockerfile
ENV NGINX_ENVSUBST_FILTER=^BACKEND_HOST$
```

This restricts environment substitution to the intended `BACKEND_HOST` variable.

Rebuild the frontend image after changing the Dockerfile or Nginx template.

### 20.12 PVC Pending

Check:

```bash
kubectl get pvc -n secure-event
```

Inspect:

```bash
kubectl describe pvc postgres-pvc -n secure-event
```

Check available storage classes:

```bash
kubectl get storageclass
```

A PVC may wait for a consumer depending on the storage class binding mode.

Inspect Pod scheduling events and the local storage provisioner before changing the storage configuration.

### 20.13 CrashLoopBackOff

Inspect the Pod:

```bash
kubectl describe pod <POD_NAME> -n secure-event
```

Inspect current logs:

```bash
kubectl logs <POD_NAME> -n secure-event
```

Inspect previous container logs:

```bash
kubectl logs <POD_NAME> -n secure-event --previous
```

Check:

- Container startup command.
- Environment variables.
- Image and tag.
- Secret references.
- Volume mounts.
- Application logs.
- Kubernetes events.

### 20.14 IPv6 and Local Networking Issues

When encountering local networking problems, inspect:

```bash
ip addr
```

```bash
ip route
```

```bash
docker network ls
```

```bash
kubectl get svc -n secure-event
```

```bash
kubectl get endpoints -n secure-event
```

Also inspect port-forward output and host firewall rules.

### 20.15 Hypervisor Storage Constraints

For future local Kubernetes labs, verify:

- Available disk space.
- VM memory allocation.
- CPU allocation.
- Docker storage usage.

Useful commands:

```bash
df -h
```

```bash
free -h
```

```bash
docker system df
```

Detailed troubleshooting scenarios are documented in:

```text
docs/04-troubleshooting.md
```

---


## 21. Kubernetes Cleanup and Teardown

This section documents safe cleanup procedures for the local KIND Kubernetes environment.

Two cleanup approaches are covered:

1. Workload cleanup while retaining the KIND cluster and PostgreSQL persistent storage.
2. Complete teardown of the application environment and KIND cluster.

Choose the appropriate procedure based on whether the environment or database data will be needed again.

### 21.1 Cleanup Strategy and Important Warnings

Before starting cleanup, understand the following:

- Deleting a Deployment removes its managed Pods.
- Deleting a Service removes its Kubernetes networking endpoint.
- Deleting the application namespace removes its namespaced resources.
- Deleting the PostgreSQL PVC can permanently delete the associated persistent volume and database data.
- The current PersistentVolume has a Delete reclaim policy.
- Deleting the KIND cluster removes the Kubernetes environment, including its workloads, Gateway resources and cluster storage.

If database records are important, take a backup before deleting the PVC or KIND cluster.

Check the current resources:

```bash
kubectl get all -n secure-event
kubectl get pvc -n secure-event
kubectl get pv
kubectl get all -n envoy-gateway-system
```

### 21.2 Workload Cleanup While Retaining PostgreSQL Storage

Use this procedure when application workloads should be removed but the KIND cluster and PostgreSQL PVC should remain available.

First, remove the Gateway API resources:

```bash
kubectl delete httproute event-route -n secure-event
kubectl delete gateway event-gateway -n secure-event
kubectl delete gatewayclass eg
```

Remove the application Deployments:

```bash
kubectl delete deployment frontend backend postgres -n secure-event
```

Remove the application Services:

```bash
kubectl delete service frontend-service backend-service postgres-service -n secure-event
```

The PostgreSQL Secret and PVC are intentionally retained.

Verify:

```bash
kubectl get deployments -n secure-event
kubectl get services -n secure-event
kubectl get pvc -n secure-event
kubectl get secrets -n secure-event
```

The PostgreSQL PVC should remain Bound unless it is explicitly deleted or otherwise affected.

### 21.3 Complete Application Namespace Cleanup

Use this procedure when the application namespace and all its resources are no longer required.

Warning: Deleting the namespace also deletes the PostgreSQL PVC and Secret. The associated PV uses the Delete reclaim policy, so the database storage may be permanently removed.

If database data must be retained, create and verify a backup before continuing.

Delete the application namespace:

```bash
kubectl delete namespace secure-event
```

Wait for deletion to complete:

```bash
kubectl get namespace secure-event
```

A NotFound response indicates that the namespace has been removed.

Verify persistent volume status:

```bash
kubectl get pvc -A
kubectl get pv
```

Do not assume database data remains available after namespace and PVC deletion.

### 21.4 Envoy Gateway Cleanup

If the KIND cluster will be retained but Envoy Gateway is no longer required, remove the Gateway API resources first.

Ensure that no other workloads or namespaces depend on the Gateway API CRDs or Envoy Gateway installation.

For a dedicated lab installation, the installation manifest can be removed using the same release manifest used during installation:

```bash
kubectl delete --ignore-not-found --server-side \
  -f https://github.com/envoyproxy/gateway/releases/download/v1.10.0/install.yaml
```

Verify the remaining resources:

```bash
kubectl get all -n envoy-gateway-system
kubectl get gatewayclass
kubectl get crds | grep gateway.networking.k8s.io
```

CRD deletion affects all resources using those CRDs in the cluster. Do not remove shared Gateway API CRDs if other applications depend on them.

### 21.5 Complete KIND Cluster Teardown

If the entire local Kubernetes lab is no longer required, deleting the KIND cluster is the simplest complete teardown procedure.

Warning: This removes the Kubernetes workloads, Gateway resources and cluster storage, including the PostgreSQL data stored inside the KIND environment.

First, confirm the cluster name:

```bash
kind get clusters
```

Delete the lab cluster:

```bash
kind delete cluster --name event-platform
```

KIND removes the cluster's Docker containers and associated local Kubernetes environment.

A separate Envoy Gateway uninstall is not required when deleting the entire cluster.

### 21.6 Final Cleanup Verification

Verify that the cluster no longer exists:

```bash
kind get clusters
```

Verify that the KIND control-plane container has been removed:

```bash
docker ps -a --filter "name=event-platform-control-plane"
```

Verify that the active Kubernetes context no longer points to the deleted cluster:

```bash
kubectl config get-contexts
```

A previously configured context entry may remain in the local kubeconfig even after the cluster has been deleted. This does not mean the cluster is still running.

### 21.7 Cleanup Best Practices

- Confirm the target cluster before running deletion commands.
- Back up PostgreSQL data before removing persistent storage.
- Understand the PersistentVolume reclaim policy.
- Do not delete shared Gateway API CRDs without checking dependencies.
- Avoid deleting Docker resources unrelated to this lab.
- Verify resource deletion after every major cleanup step.
- Keep cleanup commands and their observed results in the project documentation.

The cleanup procedure is intended for the dedicated local KIND lab and should not be copied directly into a shared or production Kubernetes environment without reviewing resource ownership and dependencies.

---

## 22. KIND vs Production Kubernetes

KIND and managed Kubernetes services solve related but different infrastructure requirements.

### 22.1 KIND

KIND is suitable for:

- Kubernetes learning.
- Local development.
- Manifest validation.
- Application testing.
- Local CI workflows.

Limitations:

- Cluster nodes run inside Docker containers.
- External networking requires additional configuration.
- Managed cloud load balancers are not provided automatically.
- Cloud IAM integration is not available by default.
- Production storage and networking must be configured separately.

### 22.2 AWS EKS

Amazon Elastic Kubernetes Service is a managed Kubernetes service provided by AWS.

It provides:

- Managed Kubernetes control plane.
- Integration with AWS networking.
- Integration with AWS IAM.
- Support for cloud load balancers.
- Integration with AWS storage services.
- Cloud infrastructure scaling options.
- Integration with other AWS services.

### 22.3 Why Learn KIND Before EKS?

KIND provides a local environment for understanding Kubernetes fundamentals before deploying workloads to a cloud-managed cluster.

Concepts such as:

- Pods.
- Deployments.
- Services.
- Namespaces.
- Labels and selectors.
- Container images.
- Kubernetes networking.
- Gateway API routing.
- PersistentVolumeClaims.
- Secrets.

are useful when moving from KIND to EKS.

However, EKS introduces additional cloud infrastructure, security, networking, cost, and operational considerations.

---

## 23. Current Implementation Limitations

The following table reflects the implementation at the time of validation.

| Feature | Current status |
|---|---|
| KIND cluster | Implemented |
| Kubernetes Namespace | Implemented |
| PostgreSQL Deployment | Implemented |
| Backend Deployment | Implemented |
| Frontend Deployment | Implemented |
| PostgreSQL ClusterIP Service | Implemented |
| Backend ClusterIP Service | Implemented |
| Frontend ClusterIP Service | Implemented |
| Local KIND image loading | Implemented |
| PersistentVolumeClaim | Implemented |
| PostgreSQL persistent storage | Validated across Pod recreation |
| Kubernetes Secret | Implemented |
| Envoy Gateway | Installed |
| GatewayClass | Implemented and Accepted |
| Gateway listener | Accepted and Programmed |
| HTTPRoute | Accepted and Resolved |
| Gateway external IP | Pending in local KIND environment |
| Application access through Envoy port-forward | Validated |
| Liveness Probes | Not configured |
| Readiness Probes | Not configured |
| Resource Requests and Limits | Not configured |
| Horizontal Pod Autoscaler | Not implemented |
| Network Policies | Not implemented |
| Production-grade WSGI server | Not configured |
| Database backup and restore | Not implemented |
| Production secrets manager | Not configured |
| TLS/HTTPS Gateway listener | Not implemented |

These are potential improvements for future Kubernetes and cloud deployment phases.

The purpose of this phase is to demonstrate a functional multi-tier Kubernetes deployment and practical infrastructure operations, not to claim production readiness.

---

## 24. Screenshot Evidence

<badge>Evidence captured</badge> **24 evidence items are documented below.** The screenshots are stored in `docs/images/phase-1/`. Because this Markdown file is stored in `docs/`, image links are relative to that directory and use `images/phase-1/...`.

The screenshots are grouped by the deployment workflow: local cluster, application workloads, Gateway API, application testing, database verification, and final resource state.

### 24.1 KIND Cluster and Kubernetes Foundation

#### 01. KIND version

Confirms the KIND CLI is installed and reports the version used for this lab (`v0.33.0`).

![KIND version](images/phase-1/01-kind-version.png)

#### 02. KIND cluster

Shows the KIND cluster creation/cluster information for the `event-platform` cluster. This is evidence that the local cluster was created and is available; it should not be interpreted as a record of every creation step.

![KIND cluster](images/phase-1/02-kind-cluster-creation.png)

#### 03. Kubernetes node status

Shows the `event-platform-control-plane` node and its Kubernetes version/status. The node reached `Ready`.

![Kubernetes nodes](images/phase-1/03-kubernetes-nodes.png)

#### 04. Application namespace

Confirms that the application namespace `secure-event` exists.

![Application namespace](images/phase-1/04-namespace.png)

### 24.2 PostgreSQL and Application Workloads

#### 05. PostgreSQL Secret metadata

Shows the `postgres-secret` resource metadata and key count without displaying the credential values. Secret values must never be exposed in public screenshots.

![PostgreSQL Secret metadata](images/phase-1/05-postgres-secret.png)

#### 06. PostgreSQL PersistentVolumeClaim

Shows `postgres-pvc` and its `Bound` status, with a requested capacity of `2Gi`.

![PostgreSQL PVC](images/phase-1/06-postgres-pvc.png)

#### 07. PostgreSQL workload

Shows the PostgreSQL workload running in the `secure-event` namespace. The captured Pod was `Running` and ready (`1/1`).

![PostgreSQL deployment](images/phase-1/07-postgres-deployment.png)

#### 08. Backend workload

Shows the Flask backend workload running in the `secure-event` namespace. The captured backend Pod was `Running` and ready (`1/1`).

![Backend deployment](images/phase-1/08-backend-deployment.png)

#### 09. Frontend workload

Shows the Nginx frontend workload running in the `secure-event` namespace. The captured frontend Pod was `Running` and ready (`1/1`).

![Frontend deployment](images/phase-1/09-frontend-deployment.png)

#### 10. Kubernetes Services

Shows the application ClusterIP Services used for internal communication:

- `backend-service` on port `5000`
- `frontend-service` on port `80`
- `postgres-service` on port `5432`

![Kubernetes Services](images/phase-1/10-kubernetes-services.png)

#### 11. Images loaded into KIND

Shows the container images available inside the KIND node for the application and supporting workloads. This is important because locally built images must be loaded into KIND when the Deployments use `imagePullPolicy: Never`.

![KIND container images](images/phase-1/11-kind-container-images.png)

### 24.3 Envoy Gateway and Gateway API

#### 12. Envoy Gateway Pods

Shows the Envoy Gateway controller and proxy Pods in the `envoy-gateway-system` namespace. The captured controller Pod was `1/1 Running` and the proxy Pod was `2/2 Running`.

![Envoy Gateway Pods](images/phase-1/12-envoy-gateway-pods.png)

#### 13. GatewayClass

Shows the `eg` GatewayClass and its association with the Envoy Gateway controller. The GatewayClass `Accepted` condition was `True`.

![GatewayClass](images/phase-1/13-gatewayclass.png)

#### 14. Gateway status and listener conditions

Shows the `event-gateway` status and listener conditions. The observed Gateway conditions were:

- `Accepted=True`
- `Programmed=False`
- Reason: `AddressNotAssigned`
- Listener `Programmed=True`, `Accepted=True`, and `ResolvedRefs=True`

`Programmed=False` was caused by the local KIND environment not assigning an external address to the Envoy proxy LoadBalancer Service. The external IP remained `<pending>`. This did not prevent the HTTP listener and route from being accepted or the application from being tested through port forwarding.

![Gateway status](images/phase-1/14-gateway-status.png)

#### 15. HTTPRoute status

Shows the `event-route` HTTPRoute and its attached route configuration. The route was accepted and its references were resolved. It sends `/api` traffic to `backend-service:5000` and `/` traffic to `frontend-service:80`.

![HTTPRoute status](images/phase-1/15-httproute-status.png)

#### 16. Envoy Gateway port forwarding

Shows the `kubectl port-forward` session used to expose the Envoy proxy locally on port `8080`. In this lab, the port-forward was bound to `0.0.0.0` so the Windows host could access the Ubuntu VM's forwarded port on the VM IP.

![Envoy Gateway port forwarding](images/phase-1/16-envoy-port-forward.png)

### 24.4 Frontend and Backend Functional Testing

#### 17. Frontend browser access

Shows the application frontend successfully loaded in the browser through the Envoy Gateway port-forward. The browser accessed the Ubuntu VM on port `8080`.

![Frontend browser](images/phase-1/17-frontend-browser.png)

#### 18. Events API response

Shows a successful response from `/api/events` through the Gateway. The observed response body was:

```json
{"message":"Events endpoint working"}
```

![Events API response](images/phase-1/18-backend-api-events.png)

#### 19. Bookings API response

Shows a successful response from `/api/bookings` through the Gateway. The observed response body was:

```json
{"message":"Bookings endpoint working"}
```

![Bookings API response](images/phase-1/19-backend-api-bookings.png)

#### 20. Backend health endpoint

Shows the backend health check executed directly inside the backend Pod. The command returned HTTP `200` and `{"status":"healthy"}`. This confirms that the Flask health endpoint responded; database connectivity was validated separately through backend logs and registration/database operations.

![Backend health check](images/phase-1/20-backend-health.png)

#### 21. User registration

Shows the registration flow completed successfully in the application.

![User registration](images/phase-1/21-registration-login.png)

#### 21. Login verification

Shows the subsequent login check using the registered test account. This is a separate screenshot from the registration screen, so both images are retained under evidence item 21.

![User login verification](images/phase-1/21-registration-login-check.png)

### 24.5 PostgreSQL Record and Final Resource State

#### 22. PostgreSQL user record

Shows the user record returned from the PostgreSQL `users` table after registration. Before committing or publishing this screenshot, redact personal email addresses and any other personal information that is not required to demonstrate the database result. Do not expose passwords or password hashes.

![PostgreSQL user record](images/phase-1/22-postgres-user-record.png)

#### 23. PVC persistence test

This image is retained as the previously captured persistence-test evidence. **The screenshot content and the post-restart database result were not revalidated during the current screenshot review.** Before treating this as verified evidence, inspect the image and confirm that it shows the database record after the PostgreSQL Pod restart described in Section 19. If it does not clearly demonstrate the before/after result, recapture the test and replace the image.

![PVC persistence test](images/phase-1/23-pvc-persistence-test.png)

#### 24. Final Kubernetes resources

Shows the final application resources in the `secure-event` namespace, including Pods, Deployments, Services, and the PostgreSQL PVC. This provides a consolidated view of the deployed application state.

![Final Kubernetes resources](images/phase-1/24-final-kubernetes-resources.png)

### Screenshot Documentation and Security Guidelines

- Screenshots must come from the actual deployment environment. Do not use generated or illustrative images as deployment evidence.
- Keep the filenames and relative image paths consistent with the repository structure.
- Each screenshot should show the relevant terminal or browser output clearly and support the explanation above it.
- Redact personal email addresses and other personal information before publishing screenshots to a public GitHub repository.
- Never expose passwords, tokens, private keys, database credentials, or password hashes.
- If a screenshot does not clearly prove the stated result, recapture it rather than relying on an assumption.
- The Gateway's `Programmed=False` / `AddressNotAssigned` condition is documented as an environment limitation, not as a successful external LoadBalancer assignment.

---

## 25. Key Learning Outcomes

This phase provided practical experience with Kubernetes concepts and local workload deployment.

### Kubernetes Fundamentals

- Kubernetes cluster architecture.
- Control plane and nodes.
- Namespaces.
- Pods.
- Deployments.
- Services.
- Kubernetes resource management.

### Container Image Management

- Building application images.
- Loading local images into KIND.
- Understanding image availability inside Kubernetes nodes.
- Understanding `imagePullPolicy`.
- Updating a Deployment to use a new image tag.
- Troubleshooting stale images and image pull failures.

### Kubernetes Networking

- ClusterIP Services.
- Service discovery.
- Internal application communication.
- Gateway API.
- GatewayClass, Gateway and HTTPRoute.
- Envoy Gateway.
- Port forwarding.
- KIND networking limitations.

### Persistent Storage

- PersistentVolumeClaims.
- PersistentVolumes.
- Storage classes.
- PVC binding.
- Mounting storage into PostgreSQL.
- Validating persistence across Pod recreation.
- Understanding storage deletion and reclaim behavior.

### Kubernetes Secrets

- Creating a Secret.
- Referencing Secret keys in workloads.
- Avoiding real credentials in Git.
- Understanding the limitations of Kubernetes Secret storage.

### Application Deployment

- Deploying PostgreSQL.
- Deploying Flask backend.
- Deploying Nginx frontend.
- Configuring database environment variables.
- Validating application workloads.
- Testing registration and login.
- Verifying records in PostgreSQL.

### Troubleshooting

- Missing Kubernetes tools.
- Namespace-related errors.
- Image availability issues.
- Stale frontend images.
- Database startup delays.
- Service connectivity problems.
- Gateway external IP pending.
- Port-forward address conflicts.
- PVC provisioning and binding.
- Local networking challenges.

---

## 26. Phase 1 Completion Summary

Phase 1 focused on deploying the application workloads from Docker Compose into a local Kubernetes environment using KIND.

### Implemented Resources

- KIND cluster named `event-platform`.
- Application namespace `secure-event`.
- PostgreSQL Deployment and Service.
- Backend Deployment and Service.
- Frontend Deployment and Service.
- Local Docker image loading.
- PostgreSQL Secret.
- PostgreSQL PVC and persistent volume.
- Envoy Gateway installation.
- GatewayClass.
- Gateway.
- HTTPRoute.
- Application routing through Envoy Gateway.
- Port-forward-based external access.

### Validation Results

| Validation | Result |
|---|---|
| KIND cluster creation | Successful |
| Kubernetes node status | Ready |
| Application namespace | Available |
| PostgreSQL Pod | Running |
| Backend Pod | Running |
| Frontend Pod | Running |
| PostgreSQL PVC | Bound |
| PostgreSQL readiness | Successful |
| Backend database connection | Successful |
| GatewayClass | Accepted |
| Gateway listener | Accepted and Programmed |
| HTTPRoute | Accepted and Resolved |
| Gateway external IP | Pending |
| Frontend route | HTTP 200 |
| Backend API route | HTTP 200 |
| Backend health endpoint | HTTP 200 |
| User registration | Successful |
| User login | Successful |
| PostgreSQL record creation | Verified |
| PVC persistence after Pod recreation | Verified |

### Important Gateway Validation Note

The Gateway's overall `Programmed` condition remained `False` with reason `AddressNotAssigned`, because the local KIND environment did not assign an external IP to the LoadBalancer Service.

The listener and HTTPRoute were accepted, and the application was successfully tested through the Envoy proxy using port forwarding.

This distinction should be retained when presenting the project. The implementation demonstrates working Gateway API routing in the local lab, not a provisioned external cloud load balancer.

### Important Persistence Validation Note

The PostgreSQL record remained available after the PostgreSQL Pod was recreated while the PVC remained attached.

This validates persistence across Pod recreation in the same KIND cluster. It does not demonstrate backup, disaster recovery, or survival after deleting the PVC or cluster.

### Phase 1 Outcome

This phase established practical understanding of deploying and managing a multi-tier application using Kubernetes.

It also introduced Gateway API routing, local persistent storage, Kubernetes Secrets, application-level testing, and infrastructure troubleshooting.

The experience provides the foundation for moving the application from a local Kubernetes environment to a cloud-managed Kubernetes platform.

---

## 27. Next Phase

**Phase 1.1 — AWS EKS Deployment**

The next phase is planned to focus on deploying the application to Amazon Elastic Kubernetes Service.

Proposed areas of work:

- AWS VPC and networking.
- EKS cluster provisioning.
- Managed node groups.
- ECR image repository.
- Kubernetes workload deployment.
- AWS load balancer integration.
- Cloud storage integration.
- IAM and Kubernetes access configuration.
- Monitoring and cost management.
- Security and operational best practices.

The AWS EKS phase will extend the local Kubernetes knowledge into a cloud infrastructure environment.

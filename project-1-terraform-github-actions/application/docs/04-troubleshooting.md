# Troubleshooting Guide — Docker and Kubernetes

## 1. Overview

Infrastructure deployment does not always work as expected on the first attempt.

During the development and deployment of the Cloud-Native Event Management Platform, several challenges were encountered across Docker, Docker Compose, PostgreSQL, Kubernetes, KIND and local networking.

This document records the troubleshooting process and explains how to investigate similar problems in future environments.

The objective is not only to document successful fixes, but also to understand:

- What failed?
- What symptoms were observed?
- What was the possible root cause?
- How was the issue investigated?
- What resolution was applied?
- How can the result be validated?
- What can be learned from the incident?

The troubleshooting scenarios are based on the project's earlier practical work. Commands and additional diagnostic procedures are also included to make the guide useful in future deployments.

**Important:** Historical troubleshooting results are not automatically proof that the copied repository has been independently validated. New repository validation will be recorded separately.

---

## 2. Troubleshooting Methodology

A structured troubleshooting process helps avoid random configuration changes.

The following process is used throughout this project.

### Step 1 — Identify the Symptoms

Observe the actual failure.

Examples:

- Container exited.
- Pod is stuck in `Pending`.
- Pod is in `CrashLoopBackOff`.
- Application returns HTTP 500.
- Database connection is refused.
- Service is unreachable.
- Image cannot be pulled.

### Step 2 — Collect Evidence

Use logs, resource status, configuration and network information.

Examples:

```bash
docker ps -a
```

```bash
docker compose logs
```

```bash
kubectl get pods -n secure-event
```

```bash
kubectl describe pod <POD_NAME> -n secure-event
```

### Step 3 — Identify the Failure Layer

Determine which component is responsible.

| Layer | Possible failure |
|---|---|
| Host | Disk, CPU, memory or networking |
| Docker | Daemon, image or container issue |
| Docker Compose | Service dependency or configuration |
| Application | Startup or application error |
| Database | Authentication or connectivity |
| Kubernetes | Pod, Deployment or Service |
| Networking | DNS, routing, port or firewall |
| Browser | Incorrect API endpoint or CORS |

### Step 4 — Form a Hypothesis

Use collected evidence to identify a likely root cause.

Do not assume that the first visible error is the actual root cause.

### Step 5 — Apply the Smallest Appropriate Fix

Change only the component responsible for the failure.

Avoid unnecessary changes to unrelated application files or infrastructure.

### Step 6 — Validate

Repeat the original test and verify that the issue is resolved.

### Step 7 — Document

Record the error, root cause, resolution and validation result.

---

# 3. Docker and Docker Compose Troubleshooting

## Issue 1 — Docker Compose Services Not Starting Correctly

### Problem

After running Docker Compose, one or more expected containers were missing, exited or unavailable.

Command used:

```bash
docker compose ps -a
```

Possible output:

```text
NAME                  IMAGE                 STATUS
secure-event-backend  backend-image         Exited (1)
postgres-db           postgres:17           Up
```

The exact output depends on the failure.

### Symptoms

- Backend container is not running.
- Container exits immediately after startup.
- Application is inaccessible.
- One service is running while another is failing.
- Compose reports a startup or configuration error.

### Possible Root Causes

- Application startup failure.
- Incorrect environment variables.
- Database connection failure.
- Invalid image or Dockerfile.
- Port conflict.
- Docker daemon unavailable.
- Service dependency not ready.

### Investigation

Check all containers:

```bash
docker ps -a
```

Inspect Compose services:

```bash
docker compose ps -a
```

View service logs:

```bash
docker compose logs
```

View backend logs:

```bash
docker compose logs backend
```

View PostgreSQL logs:

```bash
docker compose logs postgres
```

Check Docker daemon:

```bash
sudo systemctl status docker
```

### Resolution

Identify the service that failed and investigate its logs.

If the backend failed because PostgreSQL was not ready, troubleshoot database readiness separately.

If a container exited due to an application error, inspect the application logs before changing its configuration.

If the Compose configuration is invalid, validate it:

```bash
docker compose config
```

### Validation

```bash
docker compose ps
```

Check whether all expected services are running.

### Key Learning

A successful `docker compose up` command does not automatically prove that the application is healthy.

Container state, application health and dependency connectivity must be checked separately.

---

## Issue 2 — PostgreSQL Connection Refused During Backend Startup

### Problem

The backend attempted to connect to PostgreSQL before the database was ready.

Observed error:

```text
connection refused
```

The backend could fail during its database initialization process.

### Symptoms

- Backend logs show database connection errors.
- SQLAlchemy reports a connection failure.
- Backend startup is delayed.
- Backend container exits if initialization fails.
- PostgreSQL container appears to be running, but database connections are not yet accepted.

### Root Cause

Container startup order does not guarantee application readiness.

PostgreSQL may have started its container while still performing database initialization.

The backend may attempt to connect before PostgreSQL is ready to accept connections.

### Investigation

Check service status:

```bash
docker compose ps
```

Inspect PostgreSQL logs:

```bash
docker compose logs postgres
```

Inspect backend logs:

```bash
docker compose logs backend
```

Check PostgreSQL readiness from inside its container:

```bash
docker exec postgres-db pg_isready -U eventadmin -d eventdb
```

A successful readiness response indicates that PostgreSQL is accepting connections for the specified database.

### Resolution

The backend application uses a database connection retry mechanism during startup.

The implementation attempts to establish a database connection again if the initial attempt fails.

The retry mechanism is more reliable than depending only on a fixed startup delay.

The current backend configuration uses:

- Maximum retry attempts: 10.
- Retry delay: 5 seconds.
- Database initialization after a successful connection.

### Docker Compose Health Check

The Compose configuration also defines a PostgreSQL health check:

```yaml
healthcheck:
  test: ["CMD-SHELL", "pg_isready -U eventadmin -d eventdb"]
  interval: 10s
  timeout: 5s
  retries: 5
```

This allows Docker to report the database container's health state.

**Important:** A health check alone does not guarantee that dependent services wait for a healthy database.

The current backend `depends_on` configuration provides startup ordering, while the application retry mechanism handles database connection timing.

A future improvement would be to use:

```yaml
depends_on:
  postgres:
    condition: service_healthy
```

This requires the Compose service definition to retain the PostgreSQL health check.

### Validation

Check database readiness:

```bash
docker exec postgres-db pg_isready -U eventadmin -d eventdb
```

Check backend logs:

```bash
docker compose logs backend
```

Check backend status:

```bash
docker compose ps
```

Perform an actual application database operation, such as user registration, to verify database connectivity end to end.

### Key Learning

- `depends_on` controls startup order.
- Health checks report service health.
- Application retry logic handles temporary connection failures.
- A real database operation provides stronger evidence of application-to-database connectivity.

---

## Issue 3 — Backend Container Exiting Immediately

### Problem

The backend container repeatedly exited after startup.

Example:

```text
Exited (1)
```

### Symptoms

- Backend container is not present in `docker ps`.
- Backend appears in `docker ps -a` with an exited state.
- Frontend may load but API requests fail.
- Application health endpoint is unavailable.

### Root Cause

The container process exited because the application failed during initialization.

A database connection failure is one possible reason.

Other possible reasons include:

- Missing Python dependencies.
- Incorrect environment variables.
- Application import errors.
- Syntax errors.
- Incorrect database configuration.
- Port binding problems.

### Investigation

Inspect container state:

```bash
docker ps -a
```

Inspect backend logs:

```bash
docker logs secure-event-backend
```

Or use Compose:

```bash
docker compose logs backend
```

Inspect exit details:

```bash
docker inspect secure-event-backend
```

To inspect only the exit code:

```bash
docker inspect secure-event-backend --format '{{.State.ExitCode}}'
```

### Resolution

Fix the actual startup failure.

For a database connection issue:

1. Verify PostgreSQL container status.
2. Check database readiness.
3. Verify database hostname.
4. Verify credentials and database name.
5. Inspect backend retry behavior.
6. Restart the affected service if required.

For a dependency issue, inspect `backend/requirements.txt` and the backend Dockerfile.

### Validation

```bash
docker compose ps
```

```bash
docker compose logs backend
```

Test the health endpoint:

```bash
curl -i http://localhost:5000/health
```

Expected response:

```http
HTTP/1.1 200 OK
```

### Key Learning

Always inspect container logs before modifying application code.

An exited container is a symptom. The actual cause is usually visible in its logs or configuration.

---

## Issue 4 — Docker Network and Host IP Confusion

### Problem

The frontend loaded successfully, but API requests failed after the machine's network configuration changed.

Example frontend configuration:

```javascript
const API_URL = "http://192.168.x.x:5000/api";
```

### Symptoms

- Frontend page loads.
- Registration request fails.
- Login request fails.
- Browser console shows connection errors.
- Backend may still be healthy.
- API calls target an outdated IP address.

### Root Cause

The frontend JavaScript contained a hardcoded backend host IP address.

When the VM network changed, its IP address changed as well.

The frontend continued sending requests to the previous address.

### Investigation

Inspect the frontend API configuration:

```bash
grep -n "API_URL" frontend/script.js
```

Check VM network addresses:

```bash
ip addr
```

Check the backend port:

```bash
ss -lntp
```

Test connectivity from the client machine:

```bash
curl -i http://<VM-IP>:5000/health
```

From a Windows client, the port can be tested with:

```powershell
Test-NetConnection <VM-IP> -Port 5000
```

### Resolution

During the earlier local deployment, the frontend API endpoint was updated to use the current VM address.

The frontend image was then rebuilt and redeployed.

Example:

```bash
docker compose up -d --build frontend
```

The browser was refreshed to load the updated JavaScript.

### Validation

Verify that:

- Frontend loads.
- Backend health endpoint responds.
- Browser sends API requests to the correct address.
- Registration succeeds.
- The database contains the newly registered record.

### Key Learning

Hardcoded IP addresses create operational problems when network environments change.

Better long-term approaches include:

- Runtime frontend configuration.
- Reverse proxy routing.
- DNS-based service access.
- Environment-specific deployment configuration.
- Kubernetes Ingress or Gateway-based routing.

The current project should not be described as having a production-ready dynamic API configuration.

---

# 4. Kubernetes and KIND Troubleshooting

## Issue 5 — Missing Kubernetes Tools

### Problem

The required Kubernetes commands were unavailable.

Observed errors:

```text
kubectl: command not found
```

```text
kind: command not found
```

### Symptoms

- Cannot create Kubernetes cluster.
- Cannot apply manifests.
- Cannot inspect Kubernetes resources.
- KIND cluster creation command fails.

### Root Cause

The local Ubuntu environment did not have all required Kubernetes tools installed.

### Investigation

Check command availability:

```bash
command -v docker
command -v kubectl
command -v kind
```

Check Docker:

```bash
docker --version
```

### Resolution

Install the required tools:

- Docker Engine.
- kubectl.
- KIND.

Installation procedures should follow the official documentation for the relevant operating system and tool version.

### Validation

```bash
docker --version
```

```bash
kubectl version --client
```

```bash
kind version
```

### Key Learning

Validate all required tools before starting infrastructure deployment.

A missing CLI tool can prevent the entire deployment workflow.

---

## Issue 6 — Kubernetes Namespace Not Found

### Problem

Kubernetes resources failed to deploy because the target namespace did not exist.

Observed error:

```text
namespaces "secure-event" not found
```

### Symptoms

- Deployment creation fails.
- Service creation fails.
- Namespace-scoped resources cannot be applied.
- `kubectl get pods -n secure-event` reports that the namespace is not found.

### Root Cause

The manifests reference the `secure-event` namespace, but the namespace resource has not been created.

### Investigation

List available namespaces:

```bash
kubectl get namespaces
```

Check the specific namespace:

```bash
kubectl get namespace secure-event
```

### Resolution

Apply the namespace manifest first:

```bash
kubectl apply -f kubernetes/namespace.yaml
```

### Validation

```bash
kubectl get namespace secure-event
```

Then deploy namespace-scoped resources.

### Recommended Deployment Order

1. Create namespace.
2. Deploy PostgreSQL.
3. Deploy backend.
4. Deploy frontend.
5. Validate Services and Pods.

### Key Learning

Namespaces must exist before namespace-scoped resources can be created in them.

---

## Issue 7 — KIND Cannot Find Locally Built Docker Images

### Problem

The Kubernetes application Pods could not start because locally built images were unavailable inside KIND nodes.

### Symptoms

Possible Pod events include:

```text
ErrImageNeverPull
```

or:

```text
ImagePullBackOff
```

The exact error depends on the configured image pull policy and image availability.

### Root Cause

KIND runs Kubernetes nodes as Docker containers.

Images built on the host Docker environment are not automatically available inside the KIND node's container runtime.

The Kubernetes node must have access to the required image.

### Investigation

Check local Docker images:

```bash
docker images
```

Check Pod status:

```bash
kubectl get pods -n secure-event
```

Inspect the failing Pod:

```bash
kubectl describe pod <POD_NAME> -n secure-event
```

Review the Pod events for image-related errors.

### Resolution

Build the backend image:

```bash
docker build -t secure-event-backend:v1 ./backend
```

Load it into KIND:

```bash
kind load docker-image secure-event-backend:v1 --name secure-event-cluster
```

Build the frontend image:

```bash
docker build -t secure-event-frontend:v1 ./frontend
```

Load it into KIND:

```bash
kind load docker-image secure-event-frontend:v1 --name secure-event-cluster
```

### Image Pull Policy

The current application Deployment manifests use:

```yaml
imagePullPolicy: Never
```

This instructs Kubernetes not to pull the image from a registry.

The image must already be available inside the node.

### Validation

For the current single-node KIND cluster:

```bash
docker exec secure-event-cluster-control-plane crictl images
```

Check Pods:

```bash
kubectl get pods -n secure-event
```

### Key Learning

A Docker image existing on the host does not automatically mean that Kubernetes can use it.

Local clusters such as KIND require image loading, while cloud deployments commonly use a container registry such as Amazon ECR.

---

## Issue 8 — IPv6 Networking Problems

### Problem

Network operations in the local lab environment showed connectivity delays or failures.

An example diagnostic command was:

```bash
ping google.com
```

### Symptoms

- DNS resolution succeeds but connectivity fails.
- Network requests take longer than expected.
- Some external endpoints are unreachable.
- Image downloads may fail.
- IPv4 and IPv6 connectivity behave differently.

### Possible Root Cause

The system may prefer an IPv6 route that is not functioning correctly in the local network environment.

However, a failed ping alone does not prove that IPv6 is the root cause.

Other possibilities include:

- DNS configuration.
- Default route problems.
- Firewall restrictions.
- Hypervisor networking.
- External network availability.
- ICMP filtering.

### Investigation

Inspect network interfaces:

```bash
ip addr
```

Inspect routing:

```bash
ip route
```

Inspect IPv6 routes:

```bash
ip -6 route
```

Test DNS resolution:

```bash
getent ahosts google.com
```

Test IPv4 connectivity:

```bash
curl -4 -I https://google.com
```

Test IPv6 connectivity:

```bash
curl -6 -I https://google.com
```

Inspect DNS configuration:

```bash
resolvectl status
```

### Resolution

The earlier lab environment required IPv6-related troubleshooting and a temporary configuration change.

The exact configuration should be verified against the affected machine before repeating the change.

Do not disable IPv6 globally as the first troubleshooting step.

If IPv6 must be changed for an isolated lab, document:

- Original configuration.
- Reason for the change.
- Scope of the change.
- Validation results.
- Rollback procedure.

### Validation

Compare IPv4 and IPv6 connectivity:

```bash
curl -4 -I https://google.com
```

```bash
curl -6 -I https://google.com
```

Verify that required application and infrastructure endpoints are reachable.

### Key Learning

Dual-stack networking can introduce unexpected routing and connectivity behavior.

Diagnose DNS, routes and protocol connectivity separately before changing system-wide network settings.

---

## Issue 9 — Virtual Machine Disk Space Exhaustion

### Problem

The Ubuntu virtual machine used for container and Kubernetes labs experienced high disk utilization.

### Symptoms

- Very little free disk space.
- Docker image downloads fail.
- Docker builds fail.
- Container operations become unreliable.
- KIND cluster creation may fail.
- VM performance may degrade.

### Possible Root Causes

Container environments consume disk space through:

- Docker images.
- Stopped containers.
- Build cache.
- Container writable layers.
- Volumes.
- KIND node images.
- Application logs.

Virtual machine storage allocation can also limit available disk space.

### Investigation

Check filesystem usage:

```bash
df -h
```

Check inode usage:

```bash
df -i
```

Check Docker storage usage:

```bash
docker system df
```

List Docker images:

```bash
docker images
```

List all containers:

```bash
docker ps -a
```

List Docker volumes:

```bash
docker volume ls
```

### Resolution

First identify which filesystem or Docker storage component is consuming space.

If the VM disk needs expansion, the virtual disk and the guest operating system filesystem may both require resizing.

For Docker cleanup, remove only resources confirmed to be unused.

Examples:

```bash
docker container prune
```

```bash
docker image prune
```

```bash
docker builder prune
```

These commands remove stopped containers, unused images or build cache according to their respective cleanup rules.

Review the impact before confirming each operation.

### Important Warning

Avoid blindly executing:

```bash
docker system prune -a --volumes
```

This can remove unused images, containers, build cache and volumes.

Volumes may contain important application data.

Never delete resources simply because they are not currently attached to a running container.

### Validation

```bash
df -h
```

```bash
docker system df
```

Confirm that sufficient free storage is available.

### Key Learning

Container and Kubernetes labs can consume significant local storage.

Regular monitoring is important, but cleanup must be performed carefully to avoid accidental data loss.

---

## Issue 10 — KIND NodePort Service Not Reachable

### Problem

The backend was exposed through a Kubernetes NodePort Service, but requests from outside the cluster were unsuccessful.

Service configuration:

```text
5000:30050/TCP
```

### Symptoms

Requests to the VM's NodePort address failed.

Example:

```bash
curl http://<VM-IP>:30050/health
```

Possible errors:

```text
Connection refused
```

or:

```text
Connection timed out
```

### Root Cause

KIND runs Kubernetes nodes inside Docker containers.

A NodePort Service exposes a port on the Kubernetes node, but this does not automatically guarantee that the same port is accessible through the host VM's network interface.

The complete network path may involve:

- Kubernetes Service.
- KIND node container.
- Docker networking.
- Ubuntu VM networking.
- Hypervisor networking.
- Host firewall.

A missing port mapping or routing rule can prevent external access.

### Investigation

Check the backend Service:

```bash
kubectl get svc backend-service -n secure-event
```

Inspect Service configuration:

```bash
kubectl describe svc backend-service -n secure-event
```

Check Pods:

```bash
kubectl get pods -n secure-event -o wide
```

Check Service endpoints:

```bash
kubectl get endpoints backend-service -n secure-event
```

Inspect Docker networks:

```bash
docker network ls
```

Inspect the KIND node container:

```bash
docker inspect secure-event-cluster-control-plane
```

### Resolution

For local testing, Kubernetes port forwarding was used instead of relying on direct NodePort access.

Backend:

```bash
kubectl port-forward service/backend-service 5000:5000 -n secure-event
```

Frontend:

```bash
kubectl port-forward service/frontend-service 8080:80 -n secure-event
```

### External VM Access

If access from another machine is required, the port-forward listener must be reachable through the VM network.

For example:

```bash
kubectl port-forward service/backend-service 5000:5000 -n secure-event --address 0.0.0.0
```

This binds the listener to all available interfaces.

The host firewall and network access rules must also permit the connection.

### Security Consideration

Binding to `0.0.0.0` can expose the forwarded service to other machines that can reach the VM.

For local-only access, use the default loopback binding.

### Validation

Test locally:

```bash
curl -i http://localhost:5000/health
```

Test frontend:

```bash
curl -I http://localhost:8080
```

For remote access, test from the client machine using the VM's reachable IP address.

### Key Learning

Kubernetes Service exposure and external host networking are separate concerns.

A NodePort Service does not automatically configure Docker, VM or hypervisor port forwarding.

---

# 5. Additional Kubernetes Diagnostic Scenarios

The following scenarios are useful when troubleshooting the current application's Kubernetes workloads.

They are included as diagnostic references and should not be interpreted as incidents that were necessarily encountered during the earlier deployment.

## Scenario 11 — Pod Stuck in Pending

### Symptoms

```text
STATUS: Pending
```

### Possible Causes

- Insufficient CPU.
- Insufficient memory.
- Node not ready.
- PersistentVolumeClaim unavailable.
- Scheduling constraints.
- Resource quota restrictions.

### Investigation

```bash
kubectl get pods -n secure-event
```

```bash
kubectl describe pod <POD_NAME> -n secure-event
```

Check node resources:

```bash
kubectl describe nodes
```

Check events:

```bash
kubectl get events -n secure-event --sort-by=.metadata.creationTimestamp
```

### Resolution

Resolve the scheduling issue identified in Pod events.

Examples:

- Free available VM resources.
- Correct invalid scheduling constraints.
- Resolve missing storage dependencies if applicable.
- Verify node readiness.

### Key Learning

A Pending Pod has not necessarily started its container.

Always inspect scheduling events before debugging application logs.

---

## Scenario 12 — Pod in CrashLoopBackOff

### Symptoms

```text
STATUS: CrashLoopBackOff
```

### Possible Causes

- Application process exits.
- Invalid startup command.
- Missing configuration.
- Database initialization failure.
- Application dependency failure.
- Incorrect container permissions.

### Investigation

```bash
kubectl get pods -n secure-event
```

Inspect the Pod:

```bash
kubectl describe pod <POD_NAME> -n secure-event
```

Read current logs:

```bash
kubectl logs <POD_NAME> -n secure-event
```

Read previous container logs:

```bash
kubectl logs <POD_NAME> -n secure-event --previous
```

### Resolution

Identify the application startup failure and correct the relevant configuration or dependency.

### Key Learning

CrashLoopBackOff is a restart condition, not the underlying root cause.

The previous container logs are often useful because the failing container may have restarted already.

---

## Scenario 13 — Kubernetes Service Has No Endpoints

### Symptoms

A Service exists, but requests do not reach any application Pod.

### Possible Causes

- Incorrect Service selector.
- Pod labels do not match the selector.
- Pods are not ready.
- Pods are not running.
- Incorrect target port.

### Investigation

Inspect Service:

```bash
kubectl describe svc <SERVICE_NAME> -n secure-event
```

Inspect Service endpoints:

```bash
kubectl get endpoints <SERVICE_NAME> -n secure-event
```

Inspect Pods and labels:

```bash
kubectl get pods -n secure-event --show-labels
```

Inspect EndpointSlices:

```bash
kubectl get endpointslices -n secure-event
```

### Resolution

Verify that:

- Service selectors match Pod labels.
- Service port is correct.
- Target port matches the application container port.
- The selected Pods are available.

### Key Learning

A Service can exist without having usable backend endpoints.

Always validate the Service selector and selected Pods.

---

## Scenario 14 — ImagePullBackOff

### Symptoms

```text
STATUS: ImagePullBackOff
```

### Possible Causes

- Incorrect image name.
- Incorrect image tag.
- Image does not exist in the registry.
- Registry authentication failure.
- Network connectivity failure.
- Image pull policy mismatch.

### Investigation

```bash
kubectl describe pod <POD_NAME> -n secure-event
```

Inspect the image reference:

```bash
kubectl get deployment <DEPLOYMENT_NAME> -n secure-event -o yaml
```

For KIND, verify local image availability:

```bash
docker exec secure-event-cluster-control-plane crictl images
```

### Resolution

For a local KIND image:

```bash
kind load docker-image <IMAGE_NAME>:<TAG> --name secure-event-cluster
```

Verify the Deployment references the exact same image name and tag.

### Key Learning

Image name, tag, registry access and pull policy must be consistent.

---

## Scenario 15 — Backend Cannot Connect to PostgreSQL in Kubernetes

### Symptoms

- Backend Pod is running but API operations fail.
- Backend logs show connection errors.
- Registration fails.
- PostgreSQL Service may not be reachable.

### Possible Causes

- Incorrect `DB_HOST`.
- Incorrect database port.
- PostgreSQL Pod not ready.
- Service has no endpoints.
- Credentials are incorrect.
- Database initialization failed.

### Investigation

Check PostgreSQL Pod:

```bash
kubectl get pods -n secure-event
```

Check PostgreSQL Service:

```bash
kubectl get svc postgres-service -n secure-event
```

Check endpoints:

```bash
kubectl get endpoints postgres-service -n secure-event
```

Inspect backend logs:

```bash
kubectl logs <BACKEND_POD_NAME> -n secure-event
```

Inspect database logs:

```bash
kubectl logs <POSTGRES_POD_NAME> -n secure-event
```

Inspect backend environment configuration:

```bash
kubectl describe deployment backend-deployment -n secure-event
```

Use the actual Deployment name from the manifest if it differs.

### Resolution

Verify the database configuration:

```text
DB_HOST=postgres-service
DB_PORT=5432
DB_NAME=eventdb
```

Check the configured username and password.

Verify that the PostgreSQL Service selects the intended Pod.

### Validation

A successful application registration followed by a database query provides stronger end-to-end evidence than checking the backend health endpoint alone.

### Key Learning

Kubernetes Service DNS provides a stable endpoint, but the backend still needs correct connection settings and a healthy database.

---

# 6. General Diagnostic Command Reference

## 6.1 Docker

List running containers:

```bash
docker ps
```

List all containers:

```bash
docker ps -a
```

List images:

```bash
docker images
```

Inspect container logs:

```bash
docker logs <CONTAINER_NAME>
```

Follow logs:

```bash
docker logs -f <CONTAINER_NAME>
```

Inspect container:

```bash
docker inspect <CONTAINER_NAME>
```

Check Docker storage:

```bash
docker system df
```

## 6.2 Docker Compose

List services:

```bash
docker compose ps
```

Show all containers:

```bash
docker compose ps -a
```

View all logs:

```bash
docker compose logs
```

Follow logs:

```bash
docker compose logs -f
```

View backend logs:

```bash
docker compose logs backend
```

View PostgreSQL logs:

```bash
docker compose logs postgres
```

Validate Compose configuration:

```bash
docker compose config
```

List configured services:

```bash
docker compose config --services
```

## 6.3 Kubernetes

Check cluster information:

```bash
kubectl cluster-info
```

List nodes:

```bash
kubectl get nodes -o wide
```

List namespaces:

```bash
kubectl get namespaces
```

List Pods:

```bash
kubectl get pods -n secure-event
```

List Deployments:

```bash
kubectl get deployments -n secure-event
```

List Services:

```bash
kubectl get services -n secure-event
```

Describe a Pod:

```bash
kubectl describe pod <POD_NAME> -n secure-event
```

View Pod logs:

```bash
kubectl logs <POD_NAME> -n secure-event
```

View previous container logs:

```bash
kubectl logs <POD_NAME> -n secure-event --previous
```

List events:

```bash
kubectl get events -n secure-event --sort-by=.metadata.creationTimestamp
```

## 6.4 Linux Networking

Check IP addresses:

```bash
ip addr
```

Check routes:

```bash
ip route
```

Check listening ports:

```bash
ss -lntp
```

Check DNS resolution:

```bash
getent hosts google.com
```

Test HTTP endpoint:

```bash
curl -i http://localhost:5000/health
```

Test TCP connectivity:

```bash
nc -vz <HOST> <PORT>
```

## 6.5 Linux Resource Monitoring

Check disk space:

```bash
df -h
```

Check inode usage:

```bash
df -i
```

Check memory:

```bash
free -h
```

Check CPU and processes:

```bash
top
```

Check Docker storage:

```bash
docker system df
```

---

# 7. Troubleshooting Best Practices

The following practices should be followed during future deployments.

### 7.1 Inspect Before Changing

Always collect evidence before modifying configuration.

Avoid making multiple changes at once.

### 7.2 Use Logs First

Container and Pod logs often reveal the actual application failure.

### 7.3 Understand Startup Dependencies

A running container does not necessarily mean that its application is ready.

### 7.4 Verify Networking Layer by Layer

For a connectivity issue, inspect:

1. Application process.
2. Container port.
3. Kubernetes Service.
4. Service endpoints.
5. Node networking.
6. Host networking.
7. Firewall rules.
8. Client connectivity.

### 7.5 Avoid Unnecessary Cleanup

Do not delete Docker volumes, images or Kubernetes resources without understanding their purpose.

### 7.6 Validate After Every Fix

Repeat the failing operation after applying a fix.

A configuration change is not proof of resolution.

### 7.7 Keep Environment-Specific Details Out of Shared Configuration

Avoid publishing:

- Personal VM IP addresses.
- Passwords.
- Access tokens.
- Private keys.
- Environment-specific secrets.

Use safe placeholders in public documentation.

---

# 8. Interview Questions and Answers

## Q1. Why does Docker Compose startup order not guarantee application readiness?

**Answer:**

Docker Compose startup ordering controls when services are started, but a running container does not necessarily mean its application is ready to accept connections.

A database may need additional initialization time.

Health checks, dependency conditions and application retry logic help handle this situation.

## Q2. What is the difference between `depends_on` and a health check?

**Answer:**

`depends_on` controls service startup ordering.

A health check determines whether a container meets its configured health criteria.

A dependency configured with `condition: service_healthy` can wait for a dependency's health check to succeed before starting the dependent service.

## Q3. What is CrashLoopBackOff?

**Answer:**

CrashLoopBackOff is a Kubernetes state indicating that a container repeatedly exits and Kubernetes is delaying its restart attempts.

The actual cause may be an application error, incorrect configuration, missing dependency or startup failure.

## Q4. What is ImagePullBackOff?

**Answer:**

ImagePullBackOff indicates that Kubernetes cannot successfully pull a container image and is retrying with backoff delays.

Common causes include an incorrect image name, missing tag, registry authentication failure or network problems.

## Q5. Why must images be loaded into KIND?

**Answer:**

KIND nodes run as Docker containers and use their own container runtime environment.

A locally built Docker image on the host is not automatically available inside the KIND node.

The image can be loaded with `kind load docker-image`.

## Q6. What is the difference between ClusterIP and NodePort?

**Answer:**

ClusterIP exposes a Service internally within the Kubernetes cluster.

NodePort exposes a Service through a port on Kubernetes nodes.

External reachability still depends on the surrounding network configuration.

## Q7. Why can a NodePort Service fail in KIND?

**Answer:**

KIND nodes run inside Docker containers.

The NodePort may be open inside the Kubernetes node environment but not mapped or routed through the Docker host and VM network.

Additional port mapping or port forwarding may be required.

## Q8. What is Kubernetes service discovery?

**Answer:**

Kubernetes provides DNS records for Services.

Applications inside the cluster can use a Service name instead of depending on temporary Pod IP addresses.

## Q9. How do you troubleshoot a Service with no endpoints?

**Answer:**

Inspect the Service selector, Pod labels, Pod readiness and Service target port.

Use:

```bash
kubectl describe svc <SERVICE_NAME> -n secure-event
```

and:

```bash
kubectl get endpoints <SERVICE_NAME> -n secure-event
```

## Q10. Why is a hardcoded IP address a problem in frontend JavaScript?

**Answer:**

The IP address may change when the VM or network environment changes.

The frontend then continues sending API requests to an outdated address.

Runtime configuration, DNS or reverse proxy routing provides a more maintainable approach.

## Q11. Does HTTP 200 from a health endpoint prove that the database is healthy?

**Answer:**

No.

A health endpoint may only verify that the application process responds.

Database health must be verified separately through database checks or an actual database operation.

## Q12. How do you troubleshoot a Pod that is Pending?

**Answer:**

Use `kubectl describe pod` and inspect the events.

Common causes include insufficient resources, node readiness problems, storage issues and scheduling constraints.

## Q13. Why should Docker cleanup commands be used carefully?

**Answer:**

Cleanup commands can delete unused images, stopped containers, build cache and volumes.

Some volumes may contain important application data.

Resources should be inspected before deletion.

## Q14. How would you troubleshoot a backend-to-database connection failure in Kubernetes?

**Answer:**

I would check the database Pod status, database logs, Service configuration, Service endpoints and backend environment variables.

I would also verify database credentials and perform an actual database operation.

## Q15. What is the difference between a container being Running and an application being healthy?

**Answer:**

Running indicates that the container's primary process is executing.

It does not guarantee that the application is ready to serve requests or that its dependencies are healthy.

Health checks and application-level validation provide additional evidence.

---

# 9. Key Learning Outcomes

The troubleshooting process developed practical experience across multiple infrastructure layers.

### Docker and Docker Compose

- Container lifecycle troubleshooting.
- Log inspection.
- Service dependency handling.
- Database startup readiness.
- Image rebuilding.
- Docker storage management.

### Application and Database

- Backend startup failures.
- SQLAlchemy connection issues.
- PostgreSQL readiness.
- Database connectivity validation.
- Frontend API endpoint troubleshooting.

### Kubernetes and KIND

- Namespace errors.
- Image availability problems.
- Pod failure investigation.
- Service endpoint validation.
- NodePort networking.
- Port forwarding.

### Linux and Networking

- IP address inspection.
- Routing diagnostics.
- IPv4 and IPv6 troubleshooting.
- Port connectivity testing.
- Disk and memory monitoring.
- Virtual machine resource management.

---

# 10. Troubleshooting Summary

| Issue | Main Area | Primary Diagnostic |
|---|---|---|
| Compose services not starting | Docker Compose | `docker compose ps -a` |
| PostgreSQL connection refused | Database readiness | `pg_isready` |
| Backend exits immediately | Application startup | `docker compose logs backend` |
| Frontend API failure | Networking/configuration | Inspect API URL and test backend |
| Missing Kubernetes tools | Environment setup | CLI version commands |
| Namespace not found | Kubernetes resources | `kubectl get namespaces` |
| KIND image unavailable | Container images | `kind load docker-image` |
| IPv6 connectivity problems | Linux networking | `ip -6 route`, `curl -4`, `curl -6` |
| VM disk exhaustion | Storage | `df -h`, `docker system df` |
| NodePort inaccessible | Kubernetes networking | Service inspection and port forwarding |
| Pod Pending | Scheduling | `kubectl describe pod` |
| CrashLoopBackOff | Container startup | `kubectl logs --previous` |
| Service has no endpoints | Service discovery | `kubectl get endpoints` |
| ImagePullBackOff | Image registry/runtime | Pod events and image inspection |
| Backend DB connection failure | Application networking | Service, endpoints and backend logs |

---

# 11. Final Summary

Troubleshooting is an essential part of infrastructure and DevOps engineering.

A successful deployment requires more than executing commands or applying configuration files.

An engineer must understand how different infrastructure components interact and how a failure in one layer can affect the entire application.

This project provided practical exposure to:

- Docker container lifecycle.
- Docker Compose service dependencies.
- PostgreSQL readiness and connectivity.
- Application startup and logging.
- Kubernetes workload management.
- KIND image management.
- Kubernetes Service networking.
- Linux networking diagnostics.
- Virtual machine storage management.
- Application-level validation.

The most important lesson is to follow a structured troubleshooting process:

**Observe → Collect Evidence → Identify Root Cause → Apply Fix → Validate → Document**

These skills form an important foundation for future work with AWS EKS, cloud networking, CI/CD pipelines, monitoring and production-oriented infrastructure operations.
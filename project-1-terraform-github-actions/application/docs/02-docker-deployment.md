# Phase 0 — Local Docker Deployment

## 1. Overview

Before deploying the application to Kubernetes, the project was containerized and deployed locally using Docker and Docker Compose.

This phase focused on understanding how multiple application components can run independently inside containers and communicate with each other through Docker networking.

The application consists of three primary services:

- **Frontend:** Serves the web application using Nginx.
- **Backend:** Runs the Flask REST API.
- **Database:** Runs PostgreSQL and stores application data.

Docker Compose is used to define and manage all three services from a single configuration file.

This phase establishes the containerization and deployment foundation for the subsequent Kubernetes deployment.

### Objectives

The primary objectives of this phase were:

- Containerize the frontend application.
- Containerize the backend application.
- Deploy PostgreSQL as a database container.
- Configure communication between application services.
- Understand Docker images, containers and networks.
- Manage multiple containers using Docker Compose.
- Validate application accessibility and database connectivity.
- Troubleshoot common container deployment issues.

---

## 2. Architecture

Phase 0 uses a three-tier application architecture deployed through Docker Compose.

### Architecture Components

#### 2.1 Frontend Container

The frontend container uses Nginx to serve static application files.

Responsibilities:

- Serve HTML pages.
- Serve CSS stylesheets.
- Serve JavaScript files.
- Provide the web interface to users.

The frontend is exposed on port `8080` on the host machine and mapped to port `80` inside the container.

#### 2.2 Backend Container

The backend container runs the Flask application.

Responsibilities:

- Provide REST API endpoints.
- Handle user registration and login.
- Process application requests.
- Communicate with PostgreSQL.
- Return API responses to the frontend.

The backend listens on port `5000`.

#### 2.3 PostgreSQL Container

PostgreSQL is deployed as an independent database container.

Responsibilities:

- Store application user records.
- Handle database queries.
- Provide relational database functionality.
- Accept database connections from the backend.

Database configuration:

| Parameter | Value |
|---|---|
| Database | `eventdb` |
| Username | `eventadmin` |
| Port | `5432` |
| Docker service name | `postgres` |
| Image | `postgres:17` |

### Application Request Flow

The communication flow is:

1. User opens the application in a web browser.
2. Nginx serves the frontend files.
3. Frontend JavaScript sends API requests to the Flask backend.
4. Flask processes the request.
5. Backend connects to PostgreSQL.
6. PostgreSQL processes the query and returns the result.
7. Backend returns the API response to the frontend.

### Architecture Diagram

![Docker Compose Architecture](../architecture/phase-0-docker-architecture.png)

### Important Networking Consideration

There are two different communication paths in this deployment.

**Browser to backend:**

The browser accesses the backend using the host-accessible address and port `5000`.

**Backend to database:**

The backend accesses PostgreSQL using the Docker Compose service name `postgres` and port `5432`.

The hostname `postgres` is resolvable inside the Docker Compose network. It is not intended to be used directly by the user's browser.

Also, the frontend Nginx container does not act as a reverse proxy in this phase.

---

## 3. Prerequisites

The following tools are required before starting the deployment.

### 3.1 Docker Engine

Docker Engine provides the container runtime used to build and run containers.

Verify installation:

```bash
docker --version
```

Check Docker daemon status:

```bash
sudo systemctl status docker
```

Verify Docker can communicate with the daemon:

```bash
docker info
```

### 3.2 Docker Compose

Docker Compose is used to define and manage multi-container applications.

Verify installation:

```bash
docker compose version
```

**Note:** This project uses the Docker Compose V2 command format:

```bash
docker compose
```

### 3.3 Verify Environment

Run:

```bash
docker --version
docker compose version
docker info
```

**What are we checking?**

- Docker Engine is installed.
- Docker Compose is available.
- Docker daemon is running.
- Docker client can communicate with the daemon.

---

## 4. Project Structure During Docker Deployment

The relevant project structure is:

```text
cloud-native-event-management-platform/
│
├── backend/
│   ├── app.py
│   ├── config.py
│   ├── Dockerfile
│   ├── requirements.txt
│   ├── models/
│   └── routes/
│
├── frontend/
│   ├── Dockerfile
│   ├── index.html
│   ├── script.js
│   └── style.css
│
├── architecture/
│   └── phase-0-docker-architecture.png
│
├── docs/
│
├── docker-compose.yml
└── README.md
```

### Important Files

| File | Purpose |
|---|---|
| `backend/Dockerfile` | Defines how the Flask backend image is built |
| `frontend/Dockerfile` | Defines how the Nginx frontend image is built |
| `docker-compose.yml` | Defines all application services |
| `backend/requirements.txt` | Lists Python dependencies |
| `backend/config.py` | Handles backend database configuration |
| `backend/app.py` | Initializes the Flask application |

---

# 5. Backend Containerization

## 5.1 Backend Dockerfile

The backend is packaged into a Docker image using a Python slim base image.

The Dockerfile defines the environment required to execute the Flask application.

Its responsibilities include:

- Selecting the Python base image.
- Installing application dependencies.
- Copying backend source code.
- Creating a dedicated non-root user.
- Assigning appropriate application directory permissions.
- Exposing the backend application port.
- Starting the Flask application.

### Important Dockerfile Features

**Lightweight base image**

A slim Python image reduces unnecessary packages and image size compared with a full Python image.

**Non-root execution**

The Dockerfile creates a dedicated application user and runs the Flask application without root privileges.

Benefits:

- Reduces unnecessary container privileges.
- Limits the impact of application-level compromise.
- Follows a useful container security practice.

**Application port**

The backend listens on port `5000`.

### Build Backend Image

Run the following command from the project root:

```bash
docker build -t secure-event-backend:v1 ./backend
```

Explanation:

- `docker build` builds a Docker image.
- `-t` assigns a name and tag.
- `secure-event-backend` is the image name.
- `v1` is the image tag.
- `./backend` is the build context.

### Verify Backend Image

```bash
docker images
```

Filter the backend image:

```bash
docker images secure-event-backend
```

### What Should We Observe?

The backend image should appear in the local Docker image list.

The image can now be used to create backend containers.

---

# 6. Frontend Containerization

## 6.1 Frontend Dockerfile

The frontend is packaged using an Nginx-based Docker image.

Nginx is responsible for serving the static frontend files.

Responsibilities:

- Serve `index.html`.
- Serve CSS files.
- Serve JavaScript files.
- Handle HTTP requests for frontend resources.

### Why Nginx?

Nginx is a lightweight and commonly used web server for delivering static content.

Instead of running a development server inside the frontend container, Nginx serves the application files.

### Build Frontend Image

Run from the project root:

```bash
docker build -t secure-event-frontend:v1 ./frontend
```

### Verify Frontend Image

```bash
docker images secure-event-frontend
```

### What Should We Observe?

The frontend image should appear in the local Docker image list.

### Important Note

In this phase, Nginx only serves static frontend content.

A reverse proxy between Nginx and the backend API has not been configured.

The frontend JavaScript communicates with the backend API using its configured API address.

---

# 7. Database Container

PostgreSQL is deployed as an independent Docker container.

### Database Image

```text
postgres:17
```

### Database Configuration

| Parameter | Value |
|---|---|
| Database name | `eventdb` |
| Database user | `eventadmin` |
| Database port | `5432` |
| Docker service | `postgres` |

The database credentials and connection details are provided through environment variables in the Docker Compose configuration.

### Why Run the Database Separately?

Running PostgreSQL in a separate container provides:

- Independent service management.
- Separation between application and database layers.
- Easier troubleshooting.
- Independent image and container lifecycle management.

### Important: Database Persistence

The current Docker Compose configuration does not define a named volume for PostgreSQL.

Therefore, PostgreSQL data is stored in the database container's writable layer.

This means:

- Data is available while the existing container is retained.
- Removing the database container can result in data loss.
- A named volume or another persistent storage solution is required for durable database storage.

**Persistent database storage is not implemented in this phase.**

---

# 8. Docker Compose Orchestration

Docker Compose is used to manage the frontend, backend and database together.

Instead of creating each container manually, all three services are defined in one file:

```text
docker-compose.yml
```

### 8.1 Services Defined

| Service | Image / Build | Container Name | Port |
|---|---|---|---|
| PostgreSQL | `postgres:17` | `postgres-db` | `5432` |
| Backend | `./backend` | `secure-event-backend` | `5000` |
| Frontend | `./frontend` | `secure-event-frontend` | `8080` |

### 8.2 Docker Compose Responsibilities

Docker Compose handles:

- Creating the application network.
- Building application images.
- Creating containers.
- Configuring environment variables.
- Mapping host and container ports.
- Managing service dependencies.
- Starting and stopping the application stack.

### 8.3 Validate Compose Configuration

Before starting the application, validate the configuration.

```bash
docker compose config
```

This command renders and validates the Compose configuration.

List configured services:

```bash
docker compose config --services
```

Expected output:

```text
postgres
backend
frontend
```

### 8.4 Build Application Images

Run from the project root:

```bash
docker compose build
```

This builds the frontend and backend images defined through their respective build contexts.

The PostgreSQL image is pulled from its configured image repository when required.

### 8.5 Start Application

Start all services:

```bash
docker compose up --build
```

This command builds the required images and starts the application containers in the foreground.

To start the application in detached mode:

```bash
docker compose up -d --build
```

The `-d` option runs the containers in the background.

### 8.6 Check Compose Services

```bash
docker compose ps
```

This displays the status of services managed by Docker Compose.

### Important: Service Startup vs Service Readiness

The current Compose configuration uses:

```yaml
depends_on:
  - postgres
```

This establishes a startup dependency between the backend and PostgreSQL.

However, basic `depends_on` does not guarantee that PostgreSQL is ready to accept connections before the backend starts.

The PostgreSQL service also defines a healthcheck using `pg_isready`.

The backend application has its own database connection retry logic to handle temporary connection failures during startup.

This combination was useful during the deployment because PostgreSQL could take additional time to initialize.

---

# 9. Container Verification

After starting the application, verify that all containers are running.

### 9.1 List Running Containers

```bash
docker ps
```

Expected containers:

- `postgres-db`
- `secure-event-backend`
- `secure-event-frontend`

### 9.2 List All Containers

```bash
docker ps -a
```

This command also displays containers that have exited or stopped.

### 9.3 Inspect Individual Containers

Inspect PostgreSQL:

```bash
docker inspect postgres-db
```

Inspect backend:

```bash
docker inspect secure-event-backend
```

Inspect frontend:

```bash
docker inspect secure-event-frontend
```

### 9.4 Check Container Logs

PostgreSQL logs:

```bash
docker logs postgres-db
```

Backend logs:

```bash
docker logs secure-event-backend
```

Frontend logs:

```bash
docker logs secure-event-frontend
```

Follow logs continuously:

```bash
docker logs -f secure-event-backend
```

### What Should We Observe?

- All three containers should be running.
- PostgreSQL should eventually report a healthy status.
- Backend logs should indicate successful database initialization.
- Nginx should start and serve the frontend files.

---

# 10. Docker Networking

Docker Compose automatically creates a network for the application services.

Containers attached to the same Compose network can communicate with each other using their service names.

### 10.1 Why Docker Networking Is Required

The frontend, backend and database run in separate containers.

They need network connectivity to exchange application requests and database queries.

Docker Compose provides service discovery through DNS-based service names.

### 10.2 Backend-to-Database Communication

The backend database configuration uses:

```text
DB_HOST=postgres
DB_PORT=5432
```

The backend uses `postgres` as the database hostname because it is the PostgreSQL service name in Docker Compose.

Do not use `localhost` as the database hostname from inside the backend container.

Inside a container, `localhost` refers to that same container, not another container.

### 10.3 Frontend-to-Backend Communication

The browser sends API requests to the backend using the API address configured in the frontend JavaScript.

The backend port is mapped to the host:

```yaml
ports:
  - "5000:5000"
```

This makes the backend accessible through the host machine's reachable IP address on port `5000`.

For example:

```text
http://<HOST-IP>:5000
```

The frontend is accessed through:

```text
http://<HOST-IP>:8080
```

Replace `<HOST-IP>` with the actual host address of the Docker environment.

### Important Networking Difference

| Communication | Address |
|---|---|
| Browser to frontend | Host IP, port `8080` |
| Browser to backend API | Host IP, port `5000` |
| Backend to PostgreSQL | `postgres:5432` |

The browser cannot resolve the internal Docker Compose service name `postgres`.

### 10.4 Verify Docker Network

List Docker networks:

```bash
docker network ls
```

Inspect the application network:

```bash
docker network inspect <COMPOSE_NETWORK_NAME>
```

The network name can be identified from:

```bash
docker compose ps
```

or:

```bash
docker network ls
```

### What Should We Observe?

The three application services should be connected to the Compose-created application network.

The backend should be able to resolve and communicate with PostgreSQL through its service name.

---

# 11. Database Configuration

The backend receives database connection settings through environment variables.

### Environment Variables

| Variable | Purpose |
|---|---|
| `DB_USER` | PostgreSQL username |
| `DB_PASSWORD` | PostgreSQL password |
| `DB_HOST` | Database service hostname |
| `DB_PORT` | Database port |
| `DB_NAME` | Database name |

### SQLAlchemy Connection String

The backend uses the following PostgreSQL connection string format:

```text
postgresql+psycopg://user:password@host:port/database
```

Example using the Compose service configuration:

```text
postgresql+psycopg://eventadmin:<PASSWORD>@postgres:5432/eventdb
```

The actual password is supplied through the environment configuration.

### Why Environment Variables?

Environment variables allow application configuration to be provided independently of application source code.

Benefits:

- Easier environment-specific configuration.
- Reduced dependency on hardcoded connection settings.
- Simpler deployment configuration.
- Better separation between application code and runtime configuration.

### Security Consideration

The current Compose file contains a placeholder database password:

```text
CHANGE_ME
```

This is suitable only as a demonstration placeholder.

For a real deployment:

- Do not publish real credentials in GitHub.
- Use an environment file excluded from version control or a suitable secrets-management mechanism.
- Use strong database credentials.
- Restrict database access to the required application services.

---

# 12. Application Validation

After all containers start successfully, validate each application layer independently.

## 12.1 Frontend Accessibility

Open the frontend in a browser:

```text
http://localhost:8080
```

For access from another machine, use the Docker host's reachable IP address:

```text
http://<HOST-IP>:8080
```

### Expected Result

The application frontend should load successfully.

**What does this validate?**

- Frontend container is running.
- Nginx is serving the static application files.
- Host port mapping is working.
- The browser can reach the frontend.

## 12.2 Backend Health Endpoint

The Flask application exposes a health endpoint:

```text
http://localhost:5000/health
```

Using curl:

```bash
curl -i http://localhost:5000/health
```

Expected response:

```http
HTTP/1.1 200 OK
Content-Type: application/json
```

Response body:

```json
{
  "status": "healthy"
}
```

### Important Healthcheck Limitation

The `/health` endpoint returns the application's health response.

It does not execute a database query or independently verify PostgreSQL connectivity.

Database connectivity must be validated separately.

## 12.3 PostgreSQL Container Health

Check the container health status:

```bash
docker inspect --format='{{.State.Health.Status}}' postgres-db
```

Expected output after successful initialization:

```text
healthy
```

The PostgreSQL healthcheck uses `pg_isready` to check database readiness.

## 12.4 Connect to PostgreSQL

Open a PostgreSQL shell inside the database container:

```bash
docker exec -it postgres-db psql -U eventadmin -d eventdb
```

Expected result:

```text
eventdb=#
```

This indicates that the PostgreSQL client has connected to the configured database.

## 12.5 Verify Users Table

Inside the PostgreSQL shell, list tables:

```sql
\dt
```

Check user records:

```sql
SELECT id, name, email, created_at FROM users;
```

Exit PostgreSQL:

```sql
\q
```

### What Does This Validate?

- PostgreSQL is accepting connections.
- The application database exists.
- The users table has been created.
- User records can be queried from PostgreSQL.

---

# 13. Functional Testing

Infrastructure validation alone does not prove that the complete application workflow works.

Functional testing checks whether the frontend, backend and database work together.

### 13.1 Frontend Accessibility

Open the application in a browser.

Verify that:

- The page loads.
- Frontend assets are available.
- The registration and login interface is accessible.

### 13.2 User Registration

Register a new test user through the frontend.

The frontend sends the registration request to the Flask backend.

The backend:

1. Receives the registration request.
2. Validates the required fields.
3. Checks whether the email already exists.
4. Hashes the password.
5. Creates the user record.
6. Commits the record to PostgreSQL.
7. Returns a response to the frontend.

Expected successful API response:

```json
{
  "message": "User registered successfully"
}
```

The successful registration response indicates that the backend processed the request and completed the database operation.

### 13.3 User Login

Use the registered test credentials to log in.

The backend verifies the submitted credentials against the stored password hash.

A successful login returns the user information required by the frontend.

### 13.4 Database Verification

Connect to PostgreSQL:

```bash
docker exec -it postgres-db psql -U eventadmin -d eventdb
```

Run:

```sql
SELECT id, name, email, created_at FROM users;
```

Verify that the newly registered test user exists.

Exit:

```sql
\q
```

### Functional Validation Summary

The following workflows were validated in the original project workspace:

| Test | Validation |
|---|---|
| Frontend accessibility | Successful |
| Backend health endpoint | HTTP 200 |
| PostgreSQL readiness | Healthy |
| Backend database connection | Successful after retry |
| User registration | Successful |
| User login | Successful |
| Database record verification | Successful |

**Validation note:** These results document the earlier successful Docker deployment. The copied project in this new repository should be independently checked before claiming that this exact workspace has reproduced all results.

---

# 14. Real Deployment Issues and Observations

During the Docker deployment, several practical issues were encountered.

### 14.1 PostgreSQL Startup Timing

The backend initially attempted to connect before PostgreSQL was ready.

The logs showed a connection refusal during the initial attempt.

The backend retry mechanism attempted the connection again and eventually established a successful connection.

This demonstrated why container startup order and application readiness are different concepts.

### 14.2 Incorrect Database Host

Using `localhost` as the database hostname from inside the backend container would point to the backend container itself.

The correct hostname is the Compose service name:

```text
postgres
```

### 14.3 Frontend API Address

The frontend JavaScript needs a backend API address reachable from the browser.

A Docker-internal service name is not automatically resolvable by the browser.

The API address must therefore be configured according to the environment in which the browser accesses the application.

For another machine or a different VM, the previous host IP may no longer be valid.

### 14.4 Port Connectivity

The following ports are relevant to this deployment:

| Port | Service | Purpose |
|---|---|---|
| `8080` | Frontend | Web application access |
| `5000` | Backend | REST API access |
| `5432` | PostgreSQL | Database connectivity |

If the frontend loads but API requests fail, verify backend port accessibility and the API address configured in the frontend.

Detailed troubleshooting scenarios are documented in:

`docs/04-troubleshooting.md`

---

# 15. Useful Docker Commands

The following commands are useful during day-to-day Docker operations.

### Images

List images:

```bash
docker images
```

Build backend:

```bash
docker build -t secure-event-backend:v1 ./backend
```

Build frontend:

```bash
docker build -t secure-event-frontend:v1 ./frontend
```

### Containers

List running containers:

```bash
docker ps
```

List all containers:

```bash
docker ps -a
```

View container logs:

```bash
docker logs <CONTAINER_NAME>
```

Follow container logs:

```bash
docker logs -f <CONTAINER_NAME>
```

Inspect container:

```bash
docker inspect <CONTAINER_NAME>
```

### Docker Compose

Validate configuration:

```bash
docker compose config
```

List services:

```bash
docker compose config --services
```

Build services:

```bash
docker compose build
```

Start services:

```bash
docker compose up -d
```

Start and rebuild services:

```bash
docker compose up -d --build
```

Check service status:

```bash
docker compose ps
```

View service logs:

```bash
docker compose logs
```

Follow logs:

```bash
docker compose logs -f
```

Stop services:

```bash
docker compose stop
```

Stop and remove containers and the Compose network:

```bash
docker compose down
```

**Warning:** Because the current PostgreSQL service does not use a named volume, removing its container can remove the database data stored in its writable layer.

---

# 16. Optional Local Python Development Environment

Docker is the primary deployment method in this phase.

However, a Python virtual environment can optionally be created for local backend development and dependency testing.

Navigate to the backend directory:

```bash
cd backend
```

Create a virtual environment:

```bash
python3 -m venv venv
```

Activate it:

```bash
source venv/bin/activate
```

Install dependencies:

```bash
pip install -r requirements.txt
```

Verify installed packages:

```bash
pip list
```

Deactivate the environment:

```bash
deactivate
```

**Note:** This is an optional local development workflow. It is not required to run the Docker Compose deployment.

---

# 17. Screenshot Evidence

The following screenshots should be captured from the actual deployment environment and stored under:

```text
docs/images/phase-0/
```

Use the following naming convention:

| Screenshot | Filename | Evidence |
|---|---|---|
| 01 | `01-docker-versions.png` | Docker Engine and Compose versions |
| 02 | `02-docker-image-build.png` | Successful image build |
| 03 | `03-compose-services.png` | Configured Compose services |
| 04 | `04-running-containers.png` | Running containers and PostgreSQL health |
| 05 | `05-backend-db-connection.png` | Backend database connection logs |
| 06 | `06-frontend-browser.png` | Frontend loaded in browser |
| 07 | `07-backend-health.png` | Backend health endpoint response |
| 08 | `08-user-registration-login.png` | Successful registration and login |
| 09 | `09-postgres-user-records.png` | User record verification in PostgreSQL |

### Screenshot Documentation Guidelines

Every screenshot should have:

- A clear filename.
- A short descriptive caption.
- A brief explanation of what is being demonstrated.
- The expected observation.
- The technical concept being validated.

Only actual screenshots from the deployment environment should be included.

Do not use illustrative or generated screenshots as evidence of successful execution.

---

# 18. Key Learning Outcomes

This phase provided practical experience with the following concepts.

### Docker Fundamentals

- Docker images and containers.
- Dockerfiles and build contexts.
- Base images and application dependencies.
- Image tags and container lifecycle.

### Docker Compose

- Multi-container orchestration.
- Service definitions.
- Environment variable configuration.
- Port mappings.
- Service dependencies.
- Application lifecycle management.

### Container Networking

- Docker bridge networks.
- Container-to-container communication.
- Service discovery through DNS.
- Host-to-container port mapping.
- Difference between container-local and host networking.

### Database Integration

- PostgreSQL container deployment.
- Database environment configuration.
- Application-to-database connectivity.
- Database readiness and connection retries.
- Basic SQL validation.

### Troubleshooting

- Container startup issues.
- Database connection failures.
- Incorrect service hostnames.
- Frontend API connectivity.
- Container logs and inspection.

---

# 19. Phase 0 Completion Summary

Phase 0 established the local containerized deployment of the application using Docker and Docker Compose.

### Implemented Components

- Frontend container using Nginx.
- Backend container using Flask and Python.
- PostgreSQL database container.
- Docker Compose configuration for three services.
- Application service networking.
- Environment-based database configuration.
- Backend database connection retry mechanism.
- PostgreSQL healthcheck.

### Validation Results

The original project workspace was successfully used to validate:

- Docker image builds.
- Multi-container startup.
- PostgreSQL readiness.
- Backend-to-database connectivity.
- Frontend accessibility.
- Backend health endpoint.
- User registration and login.
- Database record creation.

### Known Limitations

The following capabilities are not implemented in this phase:

- Persistent PostgreSQL storage through named volumes.
- Docker secrets or dedicated secret management.
- Nginx reverse proxy for backend API requests.
- Database-aware backend health endpoint.
- Production-grade deployment configuration.

These are potential improvements for future iterations.

### Phase 0 Outcome

The application was containerized and deployed as a multi-service Docker Compose application.

The experience gained in this phase provides the foundation for the next stage: deploying the application components on Kubernetes using KIND.

---

## 20. Next Phase

**Phase 1 — Kubernetes Deployment using KIND**

The next phase focuses on:

- Understanding Kubernetes architecture.
- Creating a local KIND cluster.
- Deploying PostgreSQL, backend and frontend workloads.
- Creating Kubernetes Deployments and Services.
- Understanding ClusterIP and NodePort.
- Validating pod-to-pod and service communication.
- Troubleshooting Kubernetes workloads.

Refer to:

`docs/03-kind-kubernetes-deployment.md`

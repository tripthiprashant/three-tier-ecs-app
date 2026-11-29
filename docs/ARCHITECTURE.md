# Architecture Documentation

## Overview

(cite index="1-1,1-2">This is a three-tier web application deployed on AWS. The project provisions cloud infrastructure using Terraform, containerizes the frontend and backend with Docker, runs the containers on Amazon ECS, uses Amazon RDS for persistent database storage, and automates application deployment with GitHub Actions.</cite>

## Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                              Internet Users                                  │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │
                                   │ HTTPS/HTTP
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                           AWS Account (us-east-1)                            │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                               │
│  ┌────────────────── VPC (10.0.0.0/16) ─────────────────────────────────┐  │
│  │                                                                         │  │
│  │  ┌─────────────── Public Subnets (AZ-1, AZ-2) ────────────────────┐  │  │
│  │  │                                                                   │  │  │
│  │  │  ┌──────────────────────────────────────────────────────────┐  │  │  │
│  │  │  │       Application Load Balancer (Internet-facing)        │  │  │  │
│  │  │  │                                                            │  │  │  │
│  │  │  │  Listener: Port 80 (HTTP)                                │  │  │  │
│  │  │  │  ┌────────────────────────────────────────────────────┐ │  │  │  │
│  │  │  │  │ Default Rule → Frontend Target Group              │ │  │  │  │
│  │  │  │  │ /api/* Rule → Backend Target Group                │ │  │  │  │
│  │  │  │  └────────────────────────────────────────────────────┘ │  │  │  │
│  │  │  └──────────────────────────────────────────────────────────┘  │  │  │
│  │  │                                                                   │  │  │
│  │  │  ┌──────────────┐                   ┌──────────────┐           │  │  │
│  │  │  │ Internet GW  │                   │ NAT Gateway  │           │  │  │
│  │  │  │  (IGW)       │                   │  (Optional)  │           │  │  │
│  │  │  └──────────────┘                   └──────────────┘           │  │  │
│  │  │         ▲                                     │                  │  │  │
│  │  └─────────┼─────────────────────────────────────┼──────────────────┘  │
│  │            │                                     │                     │
│  │  ┌─────────┴───── Private App Subnets (AZ-1, AZ-2) ─────────────────┐  │
│  │  │         Route to Internet via NAT/VPC Endpoints                   │  │
│  │  │                                                                    │  │
│  │  │  ┌───────────────── ECS Fargate Cluster ──────────────────────┐  │  │
│  │  │  │                                                             │  │  │
│  │  │  │  ┌─────────────────────────────────────────────────────┐  │  │  │
│  │  │  │  │          Frontend Service (Fargate)                 │  │  │  │
│  │  │  │  │  ┌──────────────┐      ┌──────────────┐            │  │  │  │
│  │  │  │  │  │ Frontend     │      │ Frontend     │            │  │  │  │
│  │  │  │  │  │ Task 1       │      │ Task 2       │            │  │  │  │
│  │  │  │  │  │ React+Nginx  │      │ React+Nginx  │            │  │  │  │
│  │  │  │  │  │ Port: 80     │      │ Port: 80     │            │  │  │  │
│  │  │  │  │  │ CPU: 256     │      │ CPU: 256     │            │  │  │  │
│  │  │  │  │  │ Memory: 512  │      │ Memory: 512  │            │  │  │  │
│  │  │  │  │  └──────────────┘      └──────────────┘            │  │  │  │
│  │  │  │  └─────────────────────────────────────────────────────┘  │  │  │
│  │  │  │                                                             │  │  │
│  │  │  │  ┌─────────────────────────────────────────────────────┐  │  │  │
│  │  │  │  │          Backend Service (Fargate)                  │  │  │  │
│  │  │  │  │  ┌──────────────┐      ┌──────────────┐            │  │  │  │
│  │  │  │  │  │ Backend      │      │ Backend      │            │  │  │  │
│  │  │  │  │  │ Task 1       │      │ Task 2       │            │  │  │  │
│  │  │  │  │  │ Flask API    │      │ Flask API    │            │  │  │  │
│  │  │  │  │  │ Port: 5000   │      │ Port: 5000   │            │  │  │  │
│  │  │  │  │  │ CPU: 512     │      │ CPU: 512     │            │  │  │  │
│  │  │  │  │  │ Memory: 1024 │      │ Memory: 1024 │            │  │  │  │
│  │  │  │  │  └──────────────┘      └──────────────┘            │  │  │  │
│  │  │  │  └─────────────────────────────────────────────────────┘  │  │  │
│  │  │  │                      │                                     │  │  │
│  │  │  └──────────────────────┼─────────────────────────────────────┘  │
│  │  │                         │ MySQL Connection (Port 3306)          │
│  │  └─────────────────────────┼───────────────────────────────────────┘
│  │                            │                                         │
│  │  ┌─────────────────────────▼─ Private DB Subnets ─────────────────┐  │
│  │  │                                                                  │  │
│  │  │  ┌──────────────────────────────────────────────────────────┐  │  │
│  │  │  │           Amazon RDS for MySQL                           │  │  │
│  │  │  │  ┌────────────────────────────────────────────────────┐ │  │  │
│  │  │  │  │  Engine: MySQL 8.0                                 │ │  │  │
│  │  │  │  │  Instance: db.t3.micro                             │ │  │  │
│  │  │  │  │  Storage: 20 GB (gp3, encrypted)                   │ │  │  │
│  │  │  │  │  Multi-AZ: Optional                                │ │  │  │
│  │  │  │  │  Backups: 7 days retention                         │ │  │  │
│  │  │  │  │  Publicly Accessible: No                           │ │  │  │
│  │  │  │  │  Database: taskmanager                             │ │  │  │
│  │  │  │  └────────────────────────────────────────────────────┘ │  │  │
│  │  │  └──────────────────────────────────────────────────────────┘  │  │
│  │  │                                                                  │  │
│  │  └──────────────────────────────────────────────────────────────────┘
│  │                                                                       │
│  └───────────────────────────────────────────────────────────────────────┘
│                                                                             │
│  ┌─────────────────── Supporting Services ────────────────────────────┐   │
│  │                                                                      │   │
│  │  ┌────────────────┐  ┌────────────────┐  ┌────────────────┐      │   │
│  │  │  ECR Repos     │  │ CloudWatch     │  │ Secrets Mgr    │      │   │
│  │  │  - Frontend    │  │ - Logs         │  │ - DB Creds     │      │   │
│  │  │  - Backend     │  │ - Metrics      │  │                │      │   │
│  │  │                │  │ - Alarms       │  │                │      │   │
│  │  └────────────────┘  └────────────────┘  └────────────────┘      │   │
│  │                                                                      │   │
│  │  ┌────────────────┐  ┌────────────────┐  ┌────────────────┐      │   │
│  │  │  IAM Roles     │  │  SNS Topic     │  │  S3 Bucket     │      │   │
│  │  │  - ECS Exec    │  │  - Email       │  │  - TF State    │      │   │
│  │  │  - ECS Task    │  │    Alerts      │  │                │      │   │
│  │  │  - GitHub      │  │                │  │                │      │   │
│  │  └────────────────┘  └────────────────┘  └────────────────┘      │   │
│  └──────────────────────────────────────────────────────────────────────┘
└─────────────────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────────────────┐
│                           CI/CD Pipeline (GitHub Actions)                    │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                               │
│  Developer → GitHub → OIDC Auth → Build Images → Push to ECR →              │
│  → Update Task Definitions → Deploy to ECS → Health Checks → Success        │
│                                                                               │
└─────────────────────────────────────────────────────────────────────────────┘
```

## Three-Tier Architecture

(cite index="1-73">### Tier 1: Presentation Layer
- **Technology**: React frontend served by Nginx
- **Purpose**: User interface
- **Deployment**: ECS Fargate tasks behind Application Load Balancer
- **Container**: Node.js build → Nginx static file serving
- **Port**: 80
- **Scaling**: Horizontal (multiple tasks across AZs)
- **Health Check**: `/health` endpoint</cite>

(cite index="1-73">### Tier 2: Application Layer
- **Technology**: Flask REST API
- **Purpose**: Business logic and API
- **Deployment**: ECS Fargate tasks behind Application Load Balancer
- **Container**: Python Flask with Gunicorn WSGI server
- **Port**: 5000
- **Scaling**: Horizontal (multiple tasks across AZs)
- **Health Check**: `/api/health` endpoint
- **Database Connection**: Private connection to RDS via Secrets Manager</cite>

(cite index="1-73">### Tier 3: Database Layer
- **Technology**: Amazon RDS for MySQL
- **Purpose**: Persistent application data
- **Deployment**: Private subnets (Multi-AZ optional)
- **Port**: 3306 (private)
- **Access**: Only from backend security group
- **Credentials**: AWS Secrets Manager
- **Backups**: Automated daily backups (7-day retention)</cite>

## Network Architecture

### VPC Design

```
VPC: 10.0.0.0/16

Public Subnets (AZ-1, AZ-2):
├── 10.0.1.0/24  (us-east-1a)
└── 10.0.2.0/24  (us-east-1b)

Private Application Subnets (AZ-1, AZ-2):
├── 10.0.11.0/24 (us-east-1a)
└── 10.0.12.0/24 (us-east-1b)

Private Database Subnets (AZ-1, AZ-2):
├── 10.0.21.0/24 (us-east-1a)
└── 10.0.22.0/24 (us-east-1b)
```

(cite index="1-15,1-16">### Public Subnets
- Internet Gateway attached
- Application Load Balancer
- NAT Gateway (optional)</cite>

(cite index="1-17,1-18">### Private Application Subnets
- ECS Fargate tasks
- Outbound internet via NAT Gateway or VPC Endpoints</cite>

(cite index="1-20,1-21">### Private Database Subnets
- RDS MySQL instance
- No public access
- DB subnet group</cite>

## Security Architecture

(cite index="1-19">### Security Group Rules (Least Privilege)

**ALB Security Group**:
- Inbound: 80 (HTTP) from 0.0.0.0/0
- Inbound: 443 (HTTPS) from 0.0.0.0/0 (if configured)
- Outbound: All

**Frontend ECS Security Group**:
- Inbound: 80 from ALB security group only
- Outbound: All

**Backend ECS Security Group**:
- Inbound: 5000 from ALB security group
- Inbound: 5000 from Frontend security group
- Outbound: All

**RDS Security Group**:
- Inbound: 3306 from Backend security group only
- Outbound: All</cite>

(cite index="1-27">### Secrets Management
- Database credentials stored in AWS Secrets Manager
- No secrets committed to Git
- Backend retrieves credentials at runtime
- Automatic secret rotation supported</cite>

(cite index="1-24">### IAM Roles

**ECS Task Execution Role**:
- Pull images from ECR
- Write logs to CloudWatch
- Retrieve secrets from Secrets Manager

**ECS Task Role**:
- Application-level AWS API access
- Read database secrets</cite>

**GitHub Actions Role**:
- Push images to ECR
- Update ECS services
- Register task definitions
- OIDC-based authentication (no long-lived keys)

## Application Load Balancer Routing

(cite index="1-26">### Listener Rules

**Default Rule** (Priority: Default):
- Path: `/*`
- Target: Frontend Target Group
- Action: Forward

**Backend API Rule** (Priority: 100):
- Path: `/api/*`
- Target: Backend Target Group
- Action: Forward</cite>

### Health Checks

**Frontend Target Group**:
- Path: `/health`
- Port: 80
- Protocol: HTTP
- Healthy threshold: 2
- Unhealthy threshold: 3
- Timeout: 5s
- Interval: 30s

**Backend Target Group**:
- Path: `/api/health`
- Port: 5000
- Protocol: HTTP
- Healthy threshold: 2
- Unhealthy threshold: 3
- Timeout: 5s
- Interval: 30s

## Container Architecture

### Frontend Container

**Base Image**: `node:18-alpine` (build), `nginx:1.25-alpine` (runtime)

**Build Process**:
1. Install npm dependencies
2. Build React application with Vite
3. Copy build artifacts to Nginx
4. Serve static files

**Runtime**:
- Nginx serves React SPA
- Proxies `/api/*` requests to backend
- Health endpoint at `/health`

### Backend Container

**Base Image**: `python:3.11-slim`

**Build Process**:
1. Install system dependencies
2. Install Python packages from requirements.txt
3. Copy application code

**Runtime**:
- Gunicorn WSGI server
- 2 workers, 4 threads per worker
- Connects to RDS MySQL
- Retrieves credentials from Secrets Manager
- Health endpoint at `/api/health`

## Data Flow

### User Request Flow

```
1. User accesses http://ALB_DNS_NAME
   ↓
2. ALB receives request on port 80
   ↓
3. Default rule forwards to Frontend Target Group
   ↓
4. Frontend container serves React application
   ↓
5. User interacts with UI (create task)
   ↓
6. Frontend sends POST /api/tasks
   ↓
7. ALB /api/* rule forwards to Backend Target Group
   ↓
8. Backend validates request
   ↓
9. Backend retrieves DB credentials from Secrets Manager
   ↓
10. Backend connects to RDS MySQL (port 3306)
    ↓
11. Backend inserts task into database
    ↓
12. Backend returns JSON response
    ↓
13. Frontend updates UI
```

## High Availability Design

(cite index="1-15">### Multi-AZ Deployment
- Application Load Balancer spans two Availability Zones
- ECS tasks distributed across two AZs
- RDS Multi-AZ optional (configurable)</cite>

### Auto Scaling (Future Enhancement)

Currently fixed task count. Can be enhanced with:
- Target tracking scaling (CPU/Memory)
- Step scaling policies
- Scheduled scaling

### Health Checks

- ALB continuously checks target health
- Unhealthy targets automatically removed
- ECS replaces failed tasks automatically
- Database backups for disaster recovery

## Monitoring and Observability

(cite index="1-54,1-55,1-56,1-57,1-58">### CloudWatch Logs
- ECS container logs: `/ecs/three-tier-app-dev-frontend` and `/ecs/three-tier-app-dev-backend`
- RDS logs: error, general, slow query
- Retention: 7 days

### CloudWatch Metrics
- ECS service CPU and memory utilization
- Desired, running, and pending task counts
- ALB target health and HTTP response metrics
- RDS CPU, database connections, and storage metrics</cite>

(cite index="1-59">### CloudWatch Alarms
- Frontend CPU > 70% (sustained)
- Backend CPU > 70% (sustained)
- Frontend memory > 80%
- Backend memory > 80%</cite>

(cite index="1-61,1-62,1-63,1-64">### SNS Email Alerts
- SNS topic for infrastructure alerts
- Email subscription (requires confirmation)
- CloudWatch alarms publish to SNS
- Email notifications sent on alarm triggers</cite>

## CI/CD Pipeline

### GitHub Actions Workflows

**1. Terraform Apply** (Manual trigger):
```
Trigger: workflow_dispatch (manual)
Steps:
  → Checkout code
  → Configure AWS credentials (OIDC)
  → Terraform init
  → Terraform validate
  → Terraform plan
  → Terraform apply (with confirmation)
  → Display deployment info
```

**2. Application CI/CD** (Automatic on main branch):
```
Trigger: Push to main (app/** changes)
Steps:
  → Checkout code
  → Configure AWS credentials (OIDC)
  → Login to ECR
  → Build frontend Docker image (tagged with commit SHA)
  → Build backend Docker image (tagged with commit SHA)
  → Push images to ECR
  → Retrieve current task definitions
  → Update task definitions with new image tags
  → Register new task definitions
  → Update ECS services
  → Wait for services to stabilize
  → Verify deployment health
```

**3. Terraform Destroy** (Manual trigger with confirmation):
```
Trigger: workflow_dispatch (manual)
Steps:
  → Validate DESTROY confirmation
  → Display destruction warning
  → Checkout code
  → Configure AWS credentials (OIDC)
  → Terraform init
  → Terraform plan -destroy
  → Terraform destroy (with confirmation)
  → Display cleanup instructions
```

## Cost Breakdown

### Monthly Estimates (us-east-1)

(cite index="1-76,1-77,1-78">**Cost Considerations**:
| Component | Cost Driver | Monthly Estimate |
|-----------|-------------|------------------|
| **NAT Gateway** | Per hour + data processing | ~$32 |
| **Application Load Balancer** | Per hour + LCU usage | ~$16 |
| **ECS Fargate** | vCPU hours + GB hours | ~$30 |
| **RDS MySQL** | db.t3.micro instance hours | ~$15 |
| **EBS Storage** | 20 GB gp3 | ~$2 |
| **ECR Storage** | Image storage | ~$1 |
| **CloudWatch Logs** | Ingestion + storage | ~$3 |
| **Data Transfer** | Outbound data | ~$5 |
| **Total** | | **~$104/month** |

**Cost Optimization**:
- Disable NAT Gateway, use VPC endpoints (saves ~$32/month)
- Use smaller RDS instance for dev (db.t3.micro already smallest)
- Reduce task count for non-production
- Implement lifecycle policies for ECR and CloudWatch Logs
- Destroy infrastructure when not in use</cite>

## Disaster Recovery

### Backup Strategy

**RDS Automated Backups**:
- Daily automated snapshots
- 7-day retention period
- Point-in-time recovery
- Stored in S3 (different AZ)

**Terraform State**:
- Stored in S3 with versioning
- Encrypted at rest
- S3 native locking enabled

**Application Code**:
- Version controlled in Git
- Docker images tagged with commit SHA
- ECR lifecycle policies retain last 10 images

### Recovery Procedures

**Service Failure**:
- ECS automatically replaces failed tasks
- ALB routes traffic to healthy targets

**AZ Failure**:
- ALB routes to healthy AZ
- ECS schedules tasks in available AZs
- RDS failover to standby (if Multi-AZ enabled)

**Complete Infrastructure Loss**:
1. Retrieve Terraform state from S3
2. Run `terraform apply` to recreate infrastructure
3. Push Docker images from local or rebuild
4. Restore RDS from latest snapshot

## Security Compliance

### Best Practices Implemented

✅ Encryption at rest (RDS, S3, EBS)
✅ Encryption in transit (HTTPS recommended)
✅ Least-privilege IAM roles
✅ Security groups with minimal access
✅ Secrets in AWS Secrets Manager
✅ No hardcoded credentials
✅ Private subnets for compute and database
✅ CloudWatch logging for audit trail
✅ ECR image scanning
✅ MFA for AWS Console (recommended)
✅ GitHub OIDC instead of access keys

## Scalability Considerations

### Current Limits

- **Frontend**: 2 tasks (can increase `frontend_desired_count`)
- **Backend**: 2 tasks (can increase `backend_desired_count`)
- **RDS**: Single instance (can enable Multi-AZ)
- **ALB**: Auto-scales automatically

### Scaling Options

**Horizontal Scaling**:
- Increase ECS desired task count
- Add more AZs
- Implement auto-scaling policies

**Vertical Scaling**:
- Increase ECS task CPU/memory
- Upgrade RDS instance class
- Increase RDS storage

**Performance Optimization**:
- Implement CloudFront CDN for frontend
- Add Redis/ElastiCache for session storage
- Enable RDS read replicas
- Implement database connection pooling

## Technology Stack Summary

| Layer | Technology | Purpose |
|-------|-----------|---------|
| **Frontend** | React 18, Vite, Nginx | User interface |
| **Backend** | Python 3.11, Flask 3.0, Gunicorn | REST API |
| **Database** | MySQL 8.0 (RDS) | Data persistence |
| **Container Runtime** | ECS Fargate | Serverless containers |
| **Image Registry** | Amazon ECR | Docker image storage |
| **Load Balancer** | Application Load Balancer | Traffic distribution |
| **Infrastructure** | Terraform | Infrastructure as Code |
| **CI/CD** | GitHub Actions | Automated deployment |
| **Monitoring** | CloudWatch, SNS | Logs, metrics, alerts |
| **Secrets** | Secrets Manager | Credential management |

---

(cite index="1-80,1-81">**Why ECS?** ECS provides practical experience running Docker containers on AWS without introducing Kubernetes complexity. ECR stores images, ECS runs the frontend and backend, RDS stores persistent data, GitHub Actions automates delivery, Terraform provisions infrastructure, CloudWatch monitors it, and SNS sends alerts.</cite)

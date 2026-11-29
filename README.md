# Three-Tier AWS DevOps Project

<cite index="1-1,1-2">A complete three-tier web application deployed on AWS using Terraform, Docker, Amazon ECS, and GitHub Actions. This project provisions cloud infrastructure using Terraform, containerizes the frontend and backend with Docker, runs the containers on Amazon ECS, uses Amazon RDS for persistent database storage, and automates application deployment with GitHub Actions.</cite>

## 🏗️ Architecture

<cite index="1-4">**Tier 1 — Presentation:** React frontend served by Nginx (User interface)

**Tier 2 — Application:** Flask REST API running in ECS Fargate (Business logic and API)

**Tier 3 — Database:** Amazon RDS for MySQL (Persistent application data)</cite>

<cite index="1-4">**Supporting AWS services:** VPC, public/private subnets, Application Load Balancer, ECR, ECS Fargate, IAM, CloudWatch, SNS and Terraform remote state in S3.</cite>

## 📋 Application Features

### Task Manager Web Application

A clean, responsive task management application with:

- **Dashboard** showing total, pending, and completed tasks
- **Task Creation** form with title and description
- **Task List** displaying all tasks with status
- **Task Management** - mark tasks as complete or delete them
- **Health Checks** for frontend and backend
- **Error Handling** with user-friendly messages
- **Responsive Design** for desktop and mobile

### Frontend (React + Vite + Nginx)
- Modern React application built with Vite
- Clean, professional CSS design
- API integration with error handling
- Multi-stage Docker build for production

### Backend (Flask REST API)
- Python Flask REST API
- MySQL database integration
- AWS Secrets Manager for credentials
- Production-ready with Gunicorn

## 🚀 Quick Start

### Prerequisites

- AWS Account with appropriate permissions
- AWS CLI configured
- Terraform >= 1.6.0
- Docker and Docker Compose
- Git
- Node.js 18+ (for local frontend development)
- Python 3.11+ (for local backend development)

### Project Structure

```
three-tier-devops-project/
├── app/
│   ├── frontend/          # React application
│   └── backend/           # Flask API
├── terraform/             # Infrastructure as Code
│   ├── modules/          # Terraform modules
│   ├── main.tf
│   ├── variables.tf
│   ├── outputs.tf
│   └── backend.tf
├── .github/
│   └── workflows/        # CI/CD pipelines
└── docs/                 # Documentation
```

## 📦 Deployment Steps

### Step 1: Bootstrap Terraform Backend

Create the S3 bucket for Terraform state:

```bash
# Create S3 bucket for Terraform state
aws s3api create-bucket \
  --bucket three-tier-terraform-state-bucket \
  --region us-east-1

# Enable versioning
aws s3api put-bucket-versioning \
  --bucket three-tier-terraform-state-bucket \
  --versioning-configuration Status=Enabled

# Enable encryption
aws s3api put-bucket-encryption \
  --bucket three-tier-terraform-state-bucket \
  --server-side-encryption-configuration '{
    "Rules": [{
      "ApplyServerSideEncryptionByDefault": {
        "SSEAlgorithm": "AES256"
      }
    }]
  }'
```

### Step 2: Configure Terraform Variables

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` and customize the values:

```hcl
aws_region   = "us-east-1"
project_name = "three-tier-app"
environment  = "dev"
alarm_email  = "your-email@example.com"  # Important: Use your email
```

### Step 3: Deploy Infrastructure with Terraform

```bash
# Initialize Terraform
terraform init

# Format and validate
terraform fmt -recursive
terraform validate

# Review the execution plan
terraform plan

# Apply infrastructure (manual trigger required)
terraform apply
```

After successful deployment, Terraform will output:
- Application Load Balancer DNS name
- ECR repository URLs
- ECS cluster and service names
- GitHub Actions IAM role ARN

### Step 4: Confirm SNS Email Subscription

Check your email and confirm the SNS subscription for CloudWatch alarms.

### Step 5: Setup GitHub OIDC (For CI/CD)

The IAM OIDC provider and role are created by Terraform. Configure your GitHub repository:

1. Go to **Settings** → **Secrets and variables** → **Actions** → **Variables**

2. Add the following repository variables:
   - `AWS_REGION`: us-east-1
   - `AWS_ROLE_ARN`: (from Terraform output)
   - `ECS_CLUSTER`: (from Terraform output)
   - `FRONTEND_SERVICE`: (from Terraform output)
   - `BACKEND_SERVICE`: (from Terraform output)
   - `FRONTEND_ECR_REPO`: (from Terraform output)
   - `BACKEND_ECR_REPO`: (from Terraform output)

See [docs/GITHUB_OIDC_SETUP.md](docs/GITHUB_OIDC_SETUP.md) for detailed instructions.

### Step 6: Initial Docker Image Build and Push

Build and push Docker images manually for the first deployment:

```bash
# Login to ECR
aws ecr get-login-password --region us-east-1 | \
  docker login --username AWS --password-stdin YOUR_ACCOUNT_ID.dkr.ecr.us-east-1.amazonaws.com

# Build and push frontend
cd app/frontend
docker build -t FRONTEND_ECR_URL:latest .
docker push FRONTEND_ECR_URL:latest

# Build and push backend
cd ../backend
docker build -t BACKEND_ECR_URL:latest .
docker push BACKEND_ECR_URL:latest
```

Replace `FRONTEND_ECR_URL` and `BACKEND_ECR_URL` with values from Terraform output.

### Step 7: Update ECS Services

After pushing images, force a new deployment:

```bash
aws ecs update-service \
  --cluster three-tier-app-dev-cluster \
  --service three-tier-app-dev-frontend-service \
  --force-new-deployment

aws ecs update-service \
  --cluster three-tier-app-dev-cluster \
  --service three-tier-app-dev-backend-service \
  --force-new-deployment
```

### Step 8: Verify Deployment

Access your application using the ALB DNS name:

```
http://YOUR_ALB_DNS_NAME
```

Test the application:
1. Create a new task
2. Mark a task as complete
3. Delete a task
4. Verify data persists (stored in RDS)

### Step 9: Automated CI/CD (Optional)

Push changes to the `main` branch to trigger automatic deployment:

```bash
git add .
git commit -m "Update application"
git push origin main
```

The GitHub Actions workflow will:
1. Build Docker images
2. Push to ECR
3. Deploy to ECS
4. Wait for services to stabilize

## 🔐 Security Best Practices

- ✅ Database credentials stored in AWS Secrets Manager
- ✅ RDS in private subnets (not publicly accessible)
- ✅ ECS tasks in private subnets
- ✅ Least-privilege security group rules
- ✅ GitHub OIDC instead of long-lived access keys
- ✅ ECR image scanning enabled
- ✅ CloudWatch logs for audit trail
- ✅ Secrets not committed to Git

## 💰 Cost Management

**Monthly estimated costs (us-east-1):**

| Resource | Configuration | Estimated Cost |
|----------|--------------|----------------|
| NAT Gateway | 1 instance | ~$32/month |
| ALB | 1 load balancer | ~$16/month |
| ECS Fargate | 4 tasks (0.5 vCPU, 1GB) | ~$30/month |
| RDS MySQL | db.t3.micro | ~$15/month |
| Data Transfer | Moderate usage | ~$5/month |
| **Total** | | **~$98/month** |

**Cost optimization tips:**
- Set `enable_nat_gateway = false` and use VPC endpoints (saves ~$32/month)
- Use smaller RDS instance or stop when not in use
- Reduce ECS task count for dev environment
- Delete resources when not needed using Terraform Destroy workflow

## 📊 Monitoring and Alerts

<cite index="1-54,1-55,1-56,1-57,1-58,1-59">CloudWatch monitors:
- ECS container logs
- ECS service CPU and memory utilization
- Desired, running and pending task counts
- ALB target health and HTTP response metrics
- RDS CPU, database connections and storage metrics
- CloudWatch alarms for high ECS CPU utilization (above 70%)</cite>

<cite index="1-61,1-62,1-63,1-64">SNS alerts:
- Email notifications for CloudWatch alarms
- Subscription confirmation required
- Alarm triggers and notifications
- Test alarm verification</cite>

## 🧪 Testing

### Local Development

**Frontend:**
```bash
cd app/frontend
npm install
npm run dev
# Access at http://localhost:3000
```

**Backend:**
```bash
cd app/backend
python -m venv venv
source venv/bin/activate  # Windows: venv\Scripts\activate
pip install -r requirements.txt

# Set environment variables
export DB_HOST=localhost
export DB_USER=root
export DB_PASSWORD=password
export DB_NAME=taskmanager
export DB_PORT=3306

python app.py
# Access at http://localhost:5000/api/health
```

### Docker Testing

```bash
# Build and test frontend
cd app/frontend
docker build -t frontend-test .
docker run -p 8080:80 frontend-test

# Build and test backend
cd app/backend
docker build -t backend-test .
docker run -p 5000:5000 \
  -e DB_HOST=host.docker.internal \
  -e DB_USER=root \
  -e DB_PASSWORD=password \
  -e DB_NAME=taskmanager \
  backend-test
```

## 🔧 Troubleshooting

See [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) for common issues and solutions.

## 🗑️ Cleanup

To destroy all infrastructure:

1. Go to **Actions** → **Terraform Destroy** workflow
2. Click **Run workflow**
3. Type `DESTROY` to confirm
4. Wait for completion

**Manual cleanup** (if needed):

```bash
# Delete ECR images
aws ecr batch-delete-image \
  --repository-name three-tier-app-dev-frontend \
  --image-ids imageTag=latest

# Delete ECR repositories
aws ecr delete-repository \
  --repository-name three-tier-app-dev-frontend \
  --force

# Delete S3 state bucket
aws s3 rm s3://three-tier-terraform-state-bucket --recursive
aws s3api delete-bucket --bucket three-tier-terraform-state-bucket
```

## 📚 Documentation

- [Architecture Diagram](docs/ARCHITECTURE.md)
- [GitHub OIDC Setup](docs/GITHUB_OIDC_SETUP.md)
- [Troubleshooting Guide](docs/TROUBLESHOOTING.md)

## 🎯 Learning Objectives

This project demonstrates:

✅ Three-tier web application architecture
✅ Infrastructure as Code with Terraform
✅ Docker containerization and multi-stage builds
✅ Amazon ECS Fargate container orchestration
✅ Application Load Balancer routing
✅ RDS MySQL database management
✅ AWS Secrets Manager for credential management
✅ CloudWatch monitoring and logging
✅ SNS email notifications
✅ GitHub Actions CI/CD pipelines
✅ GitHub OIDC authentication
✅ Security best practices
✅ Cost optimization strategies

## 📝 License

This project is for educational and portfolio purposes.

## 🤝 Contributing

This is a learning project. Feel free to fork and modify for your own use.

## ⚠️ Important Notes

<cite index="1-73,1-74,1-75">- The three application tiers are Presentation (React/Nginx), Application (Flask API), and Data (RDS MySQL)
- ECR is an image registry, ECS is the container platform, and neither replaces the database tier
- RDS should remain in private subnets and should not be publicly accessible</cite>

<cite index="1-76,1-77">- NAT Gateways, RDS and load balancers can incur ongoing charges. For a learning environment, use the smallest suitable configuration and destroy resources when finished, while preserving Terraform state.</cite>

<cite index="1-32,1-33">- Terraform Apply must be manually triggered
- Terraform Destroy must be manual and include a confirmation safeguard</cite>

## 📧 Support

For issues or questions, please check the troubleshooting guide or review the application logs in CloudWatch.

---

**Built with ❤️ for learning and demonstrating DevOps skills**

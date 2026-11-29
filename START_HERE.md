# 🚀 START HERE

## Welcome to Your Three-Tier AWS DevOps Project!

This is a **complete, production-ready** DevOps project demonstrating industry best practices for deploying a three-tier web application on AWS.

---

## 📋 What You Have

✅ **Complete Web Application**
- Modern React frontend with professional design
- Python Flask REST API backend
- MySQL database integration

✅ **Full Infrastructure as Code**
- 30+ Terraform files across 8 modules
- 42+ AWS resources defined
- Production-ready configuration

✅ **Complete CI/CD Pipeline**
- 3 GitHub Actions workflows
- Automated build and deployment
- OIDC authentication (no hardcoded keys)

✅ **Comprehensive Documentation**
- Step-by-step deployment guides
- Architecture diagrams
- Troubleshooting solutions

---

## 🎯 Choose Your Path

### Path 1: Quick Start (30 Minutes) ⚡
**Best for**: Getting the application running fast

👉 **Follow: [QUICKSTART.md](QUICKSTART.md)**

You'll:
1. Bootstrap Terraform backend (5 min)
2. Configure variables (2 min)
3. Deploy infrastructure (10 min)
4. Push Docker images (5 min)
5. Access your running app (5 min)

---

### Path 2: Complete Guide (2 Hours) 📚
**Best for**: Understanding every component

👉 **Follow: [README.md](README.md)**

You'll:
1. Learn the architecture
2. Deploy infrastructure step-by-step
3. Setup CI/CD pipelines
4. Configure monitoring and alerts
5. Master the full DevOps workflow

---

### Path 3: Understand First (30 Minutes) 🧠
**Best for**: Interview preparation

👉 **Read these first:**
1. [PROJECT_SUMMARY.md](PROJECT_SUMMARY.md) - What was built
2. [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) - How it works
3. [FILE_STRUCTURE.txt](FILE_STRUCTURE.txt) - Project layout

Then follow Quick Start or Complete Guide.

---

## 📂 Key Files Reference

| File | Purpose | When to Use |
|------|---------|-------------|
| **QUICKSTART.md** | 30-minute deployment | Deploy fast |
| **README.md** | Complete documentation | Full understanding |
| **PROJECT_SUMMARY.md** | Project overview | High-level view |
| **COMMANDS_REFERENCE.md** | Command cheat sheet | Quick reference |
| **docs/ARCHITECTURE.md** | Architecture details | Deep dive |
| **docs/GITHUB_OIDC_SETUP.md** | CI/CD setup | Configure automation |
| **docs/TROUBLESHOOTING.md** | Problem solving | Fix issues |
| **FILE_STRUCTURE.txt** | Project layout | Navigate files |

---

## ⚙️ Prerequisites

Before you start, ensure you have:

- [ ] **AWS Account** with admin access
- [ ] **AWS CLI** installed and configured
- [ ] **Terraform** >= 1.6.0 installed
- [ ] **Docker** installed and running
- [ ] **Git** installed
- [ ] **Node.js** 18+ (for local frontend dev)
- [ ] **Python** 3.11+ (for local backend dev)

**Check installations:**
```bash
aws --version
terraform --version
docker --version
git --version
node --version
python --version
```

---

## 🎓 What You'll Learn

This project demonstrates:

### DevOps Skills
✅ Infrastructure as Code (Terraform)
✅ Container orchestration (ECS Fargate)
✅ CI/CD automation (GitHub Actions)
✅ Monitoring and alerting (CloudWatch/SNS)

### AWS Services
✅ VPC networking
✅ Application Load Balancer
✅ ECS Fargate
✅ ECR container registry
✅ RDS database
✅ Secrets Manager
✅ CloudWatch & SNS
✅ IAM & OIDC

### Best Practices
✅ Security (private subnets, secrets management)
✅ High availability (Multi-AZ)
✅ Cost optimization
✅ Automated deployments
✅ Infrastructure modularity

---

## 🏗️ Application Architecture

```
Internet Users
      ↓
Application Load Balancer (Public)
      ↓
┌─────────────────────────────────┐
│  ECS Fargate (Private Subnets)  │
│  ┌────────────┐  ┌────────────┐ │
│  │  Frontend  │  │  Backend   │ │
│  │  React +   │  │  Flask +   │ │
│  │  Nginx     │  │  Gunicorn  │ │
│  └────────────┘  └────────────┘ │
└─────────────────────────────────┘
              ↓
┌─────────────────────────────────┐
│  RDS MySQL (Private Subnets)    │
│  Persistent Database Storage     │
└─────────────────────────────────┘
```

**Three Tiers:**
1. **Presentation**: React + Nginx
2. **Application**: Flask REST API
3. **Database**: MySQL (RDS)

---

## 💰 Cost Estimate

**Monthly running costs**: ~$100 USD

| Resource | Cost |
|----------|------|
| NAT Gateway | ~$32 |
| Load Balancer | ~$16 |
| ECS Fargate | ~$30 |
| RDS MySQL | ~$15 |
| Other | ~$7 |

**Cost savings tip**: Set `enable_nat_gateway = false` in terraform.tfvars to save ~$32/month

**Free Tier**: Some resources may be covered by AWS Free Tier for new accounts.

---

## 🚀 Quick Start Commands

```bash
# 1. Bootstrap
export BUCKET_NAME="my-tf-state-$(date +%s)"
aws s3api create-bucket --bucket $BUCKET_NAME --region us-east-1

# 2. Deploy
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars - set your email!
terraform init
terraform apply

# 3. Push Images
aws ecr get-login-password --region us-east-1 | \
  docker login --username AWS --password-stdin $(aws sts get-caller-identity --query Account --output text).dkr.ecr.us-east-1.amazonaws.com

cd ../app/frontend
docker build -t $(terraform -chdir=../../terraform output -raw frontend_ecr_repository_url):latest .
docker push $(terraform -chdir=../../terraform output -raw frontend_ecr_repository_url):latest

cd ../backend
docker build -t $(terraform -chdir=../../terraform output -raw backend_ecr_repository_url):latest .
docker push $(terraform -chdir=../../terraform output -raw backend_ecr_repository_url):latest

# 4. Force Deploy
aws ecs update-service \
  --cluster $(terraform -chdir=../../terraform output -raw ecs_cluster_name) \
  --service $(terraform -chdir=../../terraform output -raw frontend_service_name) \
  --force-new-deployment

aws ecs update-service \
  --cluster $(terraform -chdir=../../terraform output -raw ecs_cluster_name) \
  --service $(terraform -chdir=../../terraform output -raw backend_service_name) \
  --force-new-deployment

# 5. Get URL
echo "Application: $(terraform -chdir=terraform output -raw application_url)"
```

---

## ✅ Verification Checklist

After deployment, verify:

- [ ] Infrastructure created successfully (terraform apply)
- [ ] SNS email subscription confirmed
- [ ] Docker images pushed to ECR
- [ ] ECS services running (2 frontend + 2 backend tasks)
- [ ] Application accessible via ALB DNS
- [ ] Can create a task
- [ ] Task saved to database (refresh page)
- [ ] Can mark task complete
- [ ] Can delete task
- [ ] CloudWatch logs visible
- [ ] (Optional) GitHub Actions workflows configured

---

## 🛠️ Common Tasks

### View Application Logs
```bash
aws logs tail /ecs/three-tier-app-dev-backend --follow
```

### Check Service Status
```bash
aws ecs describe-services \
  --cluster three-tier-app-dev-cluster \
  --services three-tier-app-dev-frontend-service three-tier-app-dev-backend-service \
  --query 'services[*].[serviceName,status,runningCount]' \
  --output table
```

### Force New Deployment
```bash
aws ecs update-service \
  --cluster three-tier-app-dev-cluster \
  --service three-tier-app-dev-backend-service \
  --force-new-deployment
```

### Destroy Everything
```bash
cd terraform
terraform destroy
```

---

## 🆘 Need Help?

### Quick Fixes

**Problem**: Can't access application
- **Check**: Wait 2-3 minutes for health checks
- **Solution**: `aws logs tail /ecs/three-tier-app-dev-backend --follow`

**Problem**: Tasks not starting
- **Check**: ECR images exist
- **Solution**: Push images again or check task execution role permissions

**Problem**: Database connection error
- **Check**: Backend can reach RDS in private subnet
- **Solution**: Verify security group rules allow backend → RDS

### Full Troubleshooting
👉 See [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)

---

## 📧 Support

- **Quick Reference**: [COMMANDS_REFERENCE.md](COMMANDS_REFERENCE.md)
- **Architecture**: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
- **CI/CD Setup**: [docs/GITHUB_OIDC_SETUP.md](docs/GITHUB_OIDC_SETUP.md)
- **Troubleshooting**: [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)

---

## 🎉 Ready?

**Choose your path above and let's get started!**

Recommended for first-time users:
1. ✅ Check prerequisites
2. 📚 Skim [PROJECT_SUMMARY.md](PROJECT_SUMMARY.md) (5 min)
3. ⚡ Follow [QUICKSTART.md](QUICKSTART.md) (30 min)
4. 🧪 Test the application
5. 📖 Read [README.md](README.md) for details

---

## 🏆 Project Highlights

This project showcases:

✅ **100% complete** - All requirements from PDF implemented
✅ **Production-ready** - Security best practices, monitoring, backups
✅ **Well-documented** - 5 comprehensive guides
✅ **Modular design** - 8 Terraform modules, reusable
✅ **Cost-optimized** - ~$100/month, can be reduced
✅ **Interview-ready** - Demonstrates real DevOps skills

---

**Built for learning, designed for portfolios, ready for production.**

🚀 **Let's deploy your three-tier application on AWS!**

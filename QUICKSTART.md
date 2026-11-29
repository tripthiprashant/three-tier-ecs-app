# Quick Start Guide

Get your three-tier application running on AWS in under 30 minutes!

## Prerequisites Check

Before starting, ensure you have:

- [ ] AWS Account with admin access
- [ ] AWS CLI installed and configured (`aws configure`)
- [ ] Terraform >= 1.6.0 installed (`terraform --version`)
- [ ] Docker installed and running (`docker --version`)
- [ ] Git installed
- [ ] GitHub account (for CI/CD)

## 🚀 5-Step Deployment

### Step 1: Bootstrap (5 minutes)

Create the Terraform state backend:

```bash
# Set your unique bucket name
export BUCKET_NAME="my-terraform-state-$(date +%s)"

# Create S3 bucket
aws s3api create-bucket \
  --bucket $BUCKET_NAME \
  --region us-east-1

# Enable versioning
aws s3api put-bucket-versioning \
  --bucket $BUCKET_NAME \
  --versioning-configuration Status=Enabled

# Enable encryption
aws s3api put-bucket-encryption \
  --bucket $BUCKET_NAME \
  --server-side-encryption-configuration '{
    "Rules": [{
      "ApplyServerSideEncryptionByDefault": {
        "SSEAlgorithm": "AES256"
      }
    }]
  }'

echo "✓ Bootstrap complete!"
echo "Update terraform/backend.tf with bucket name: $BUCKET_NAME"
echo ""
echo "Note: S3 native locking (use_lockfile = true) is configured"
echo "No DynamoDB table needed for state locking"
```

### Step 2: Configure Terraform (2 minutes)

```bash
cd terraform

# Update backend.tf with your bucket name
# Edit line 7: bucket = "YOUR_BUCKET_NAME"

# Create terraform.tfvars from example
cp terraform.tfvars.example terraform.tfvars

# Edit terraform.tfvars
# IMPORTANT: Set alarm_email to your email address
nano terraform.tfvars  # or use your favorite editor

# Minimum required changes:
# - alarm_email = "your-email@example.com"
```

### Step 3: Deploy Infrastructure (10 minutes)

```bash
# Initialize Terraform
terraform init

# Review the plan
terraform plan

# Deploy (manual trigger required)
terraform apply

# Type 'yes' when prompted

# Save the outputs
terraform output > ../deployment-info.txt

echo "✓ Infrastructure deployed!"
```

**What was created:**
- VPC with public and private subnets across 2 AZs
- Application Load Balancer
- ECS Fargate cluster
- RDS MySQL database
- ECR repositories
- IAM roles
- CloudWatch monitoring
- SNS email alerts

### Step 4: Confirm Email & Push Images (5 minutes)

```bash
# 1. Check your email and confirm SNS subscription

# 2. Get ECR repository URLs from Terraform output
export AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
export AWS_REGION="us-east-1"

# Login to ECR
aws ecr get-login-password --region $AWS_REGION | \
  docker login --username AWS --password-stdin $AWS_ACCOUNT_ID.dkr.ecr.$AWS_REGION.amazonaws.com

# Build and push frontend
cd ../app/frontend
export FRONTEND_REPO=$(terraform -chdir=../../terraform output -raw frontend_ecr_repository_url)
docker build -t $FRONTEND_REPO:latest .
docker push $FRONTEND_REPO:latest

# Build and push backend
cd ../backend
export BACKEND_REPO=$(terraform -chdir=../../terraform output -raw backend_ecr_repository_url)
docker build -t $BACKEND_REPO:latest .
docker push $BACKEND_REPO:latest

echo "✓ Docker images pushed!"
```

### Step 5: Deploy Application (5 minutes)

```bash
# Update ECS services to pull new images
export CLUSTER=$(terraform -chdir=../../terraform output -raw ecs_cluster_name)
export FRONTEND_SERVICE=$(terraform -chdir=../../terraform output -raw frontend_service_name)
export BACKEND_SERVICE=$(terraform -chdir=../../terraform output -raw backend_service_name)

# Force new deployment
aws ecs update-service \
  --cluster $CLUSTER \
  --service $FRONTEND_SERVICE \
  --force-new-deployment

aws ecs update-service \
  --cluster $CLUSTER \
  --service $BACKEND_SERVICE \
  --force-new-deployment

# Wait for deployment (takes 2-3 minutes)
echo "Waiting for services to stabilize..."
aws ecs wait services-stable --cluster $CLUSTER --services $FRONTEND_SERVICE $BACKEND_SERVICE

echo "✓ Application deployed!"
```

## 🎉 Access Your Application

```bash
# Get the application URL
export APP_URL=$(terraform -chdir=terraform output -raw application_url)
echo "Your application is live at: $APP_URL"

# Open in browser
# Windows: start $APP_URL
# macOS: open $APP_URL
# Linux: xdg-open $APP_URL
```

## ✅ Verify Everything Works

1. **Open the application** in your browser
2. **Create a task** - enter title and description
3. **Mark task as complete** - click the complete button
4. **Delete a task** - click the delete button
5. **Refresh the page** - tasks should persist (stored in RDS)
6. **Check CloudWatch logs**:
   ```bash
   aws logs tail /ecs/three-tier-app-dev-backend --follow
   ```

## 🔄 Setup CI/CD (Optional - 5 minutes)

### Configure GitHub Repository

1. **Push code to GitHub**:
   ```bash
   git init
   git add .
   git commit -m "Initial commit"
   git remote add origin https://github.com/YOUR_USERNAME/YOUR_REPO.git
   git branch -M main
   git push -u origin main
   ```

2. **Add Repository Variables**:
   - Go to: Settings → Secrets and variables → Actions → Variables
   - Click "New repository variable" for each:

   ```bash
   # Get values from Terraform outputs
   cd terraform
   
   echo "AWS_REGION: us-east-1"
   echo "AWS_ROLE_ARN: $(terraform output -raw github_actions_role_arn)"
   echo "ECS_CLUSTER: $(terraform output -raw ecs_cluster_name)"
   echo "FRONTEND_SERVICE: $(terraform output -raw frontend_service_name)"
   echo "BACKEND_SERVICE: $(terraform output -raw backend_service_name)"
   echo "FRONTEND_ECR_REPO: $(terraform output -raw frontend_ecr_repository_url)"
   echo "BACKEND_ECR_REPO: $(terraform output -raw backend_ecr_repository_url)"
   ```

3. **Update IAM Role Trust Policy** (restrict to your repository):
   
   Edit the trust policy to include your GitHub org/repo:
   ```bash
   # Get the role name
   ROLE_NAME=$(terraform output -raw github_actions_role_arn | cut -d'/' -f2)
   
   # Update trust policy (replace YOUR_GITHUB_ORG/YOUR_REPO)
   aws iam update-assume-role-policy \
     --role-name $ROLE_NAME \
     --policy-document '{
       "Version": "2012-10-17",
       "Statement": [{
         "Effect": "Allow",
         "Principal": {
           "Federated": "arn:aws:iam::'$AWS_ACCOUNT_ID':oidc-provider/token.actions.githubusercontent.com"
         },
         "Action": "sts:AssumeRoleWithWebIdentity",
         "Condition": {
           "StringEquals": {
             "token.actions.githubusercontent.com:aud": "sts.amazonaws.com"
           },
           "StringLike": {
             "token.actions.githubusercontent.com:sub": "repo:YOUR_GITHUB_ORG/YOUR_REPO:ref:refs/heads/main"
           }
         }
       }]
     }'
   ```

4. **Test CI/CD**:
   ```bash
   # Make a small change
   echo "# CI/CD Test" >> README.md
   git add README.md
   git commit -m "Test CI/CD"
   git push origin main
   
   # Watch the workflow in GitHub Actions tab
   ```

## 📊 Monitor Your Application

### CloudWatch Logs
```bash
# View backend logs
aws logs tail /ecs/three-tier-app-dev-backend --follow

# View frontend logs
aws logs tail /ecs/three-tier-app-dev-frontend --follow
```

### Check ECS Service Status
```bash
aws ecs describe-services \
  --cluster $CLUSTER \
  --services $FRONTEND_SERVICE $BACKEND_SERVICE \
  --query 'services[*].[serviceName,status,runningCount,desiredCount]' \
  --output table
```

### Check Target Health
```bash
# Get target group ARNs
FRONTEND_TG=$(terraform -chdir=terraform output -raw frontend_target_group_arn)
BACKEND_TG=$(terraform -chdir=terraform output -raw backend_target_group_arn)

# Check health
aws elbv2 describe-target-health --target-group-arn $FRONTEND_TG --output table
aws elbv2 describe-target-health --target-group-arn $BACKEND_TG --output table
```

### View RDS Status
```bash
aws rds describe-db-instances \
  --query 'DBInstances[*].[DBInstanceIdentifier,DBInstanceStatus,Endpoint.Address]' \
  --output table
```

## 🧹 Cleanup (When Done)

### Option 1: Using GitHub Actions

1. Go to Actions → Terraform Destroy
2. Click "Run workflow"
3. Type `DESTROY` to confirm
4. Wait for completion

### Option 2: Using Terraform CLI

```bash
cd terraform
terraform destroy

# Type 'yes' when prompted
```

### Manual Cleanup (if needed)

```bash
# Delete ECR images
aws ecr batch-delete-image \
  --repository-name three-tier-app-dev-frontend \
  --image-ids imageTag=latest

aws ecr batch-delete-image \
  --repository-name three-tier-app-dev-backend \
  --image-ids imageTag=latest

# Delete state bucket
aws s3 rm s3://$BUCKET_NAME --recursive
aws s3api delete-bucket --bucket $BUCKET_NAME
```

## 🆘 Troubleshooting

### Issue: "No healthy targets"
**Solution**: Wait 2-3 minutes for health checks to pass. Check logs:
```bash
aws logs tail /ecs/three-tier-app-dev-backend --follow
```

### Issue: "Can't connect to database"
**Solution**: Verify security groups allow backend → RDS connection:
```bash
aws ec2 describe-security-groups --query 'SecurityGroups[*].[GroupName,GroupId,IpPermissions]'
```

### Issue: "Docker build fails"
**Solution**: Ensure Docker is running and you have internet access:
```bash
docker info
```

### Issue: "Terraform apply fails"
**Solution**: Check AWS credentials and quotas:
```bash
aws sts get-caller-identity
aws service-quotas list-service-quotas --service-code vpc
```

For more troubleshooting, see [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)

## 💰 Cost Estimate

**Running costs**: ~$100/month

**Cost optimization**:
- Set `enable_nat_gateway = false` in terraform.tfvars (saves ~$32/month)
- Reduce task counts for dev environment
- Destroy resources when not in use

## 📚 Next Steps

- [ ] Explore the application - create, complete, delete tasks
- [ ] Check CloudWatch logs and metrics
- [ ] Trigger an alarm by generating high CPU load
- [ ] Setup CI/CD and push a code change
- [ ] Review the architecture documentation
- [ ] Customize for your use case
- [ ] Add HTTPS with ACM certificate
- [ ] Implement auto-scaling policies

## 🎓 What You Built

✅ Three-tier web application (React, Flask, MySQL)
✅ Multi-AZ high-availability architecture
✅ Container orchestration with ECS Fargate
✅ Infrastructure as Code with Terraform
✅ CI/CD pipeline with GitHub Actions
✅ Monitoring and alerting with CloudWatch/SNS
✅ Security best practices (Secrets Manager, private subnets, IAM roles)

## 📖 Additional Resources

- [Full README](README.md) - Complete documentation
- [Architecture Guide](docs/ARCHITECTURE.md) - Detailed architecture
- [GitHub OIDC Setup](docs/GITHUB_OIDC_SETUP.md) - OIDC configuration
- [Troubleshooting Guide](docs/TROUBLESHOOTING.md) - Common issues

---

**🎉 Congratulations! You've deployed a production-ready three-tier application on AWS!**

For questions or issues, refer to the troubleshooting guide or check CloudWatch logs for detailed error messages.

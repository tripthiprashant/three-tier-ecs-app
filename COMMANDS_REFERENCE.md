# Commands Reference

Quick reference for common commands used in this project.

## AWS CLI Commands

### Configure AWS CLI
```bash
# Configure credentials
aws configure

# Verify credentials
aws sts get-caller-identity

# Get account ID
aws sts get-caller-identity --query Account --output text
```

### S3 (Terraform State)
```bash
# Create bucket
aws s3api create-bucket --bucket BUCKET_NAME --region us-east-1

# Enable versioning
aws s3api put-bucket-versioning --bucket BUCKET_NAME \
  --versioning-configuration Status=Enabled

# List objects
aws s3 ls s3://BUCKET_NAME --recursive

# Delete all objects
aws s3 rm s3://BUCKET_NAME --recursive
```

### ECR (Container Registry)
```bash
# Login to ECR
aws ecr get-login-password --region us-east-1 | \
  docker login --username AWS --password-stdin ACCOUNT_ID.dkr.ecr.us-east-1.amazonaws.com

# List repositories
aws ecr describe-repositories

# List images in repository
aws ecr describe-images --repository-name REPO_NAME

# Delete image
aws ecr batch-delete-image \
  --repository-name REPO_NAME \
  --image-ids imageTag=TAG

# Delete repository
aws ecr delete-repository --repository-name REPO_NAME --force
```

### ECS (Container Service)
```bash
# List clusters
aws ecs list-clusters

# Describe cluster
aws ecs describe-clusters --clusters CLUSTER_NAME

# List services
aws ecs list-services --cluster CLUSTER_NAME

# Describe services
aws ecs describe-services \
  --cluster CLUSTER_NAME \
  --services SERVICE_NAME

# Update service (force new deployment)
aws ecs update-service \
  --cluster CLUSTER_NAME \
  --service SERVICE_NAME \
  --force-new-deployment

# Wait for service to stabilize
aws ecs wait services-stable \
  --cluster CLUSTER_NAME \
  --services SERVICE_NAME

# List tasks
aws ecs list-tasks --cluster CLUSTER_NAME --service-name SERVICE_NAME

# Describe task
aws ecs describe-tasks \
  --cluster CLUSTER_NAME \
  --tasks TASK_ARN

# Stop task
aws ecs stop-task --cluster CLUSTER_NAME --task TASK_ARN

# View task stopped reason
aws ecs describe-tasks \
  --cluster CLUSTER_NAME \
  --tasks TASK_ARN \
  --query 'tasks[0].stoppedReason'
```

### RDS (Database)
```bash
# List DB instances
aws rds describe-db-instances

# Describe specific instance
aws rds describe-db-instances \
  --db-instance-identifier INSTANCE_ID

# Get DB status
aws rds describe-db-instances \
  --db-instance-identifier INSTANCE_ID \
  --query 'DBInstances[0].DBInstanceStatus'

# Create snapshot
aws rds create-db-snapshot \
  --db-instance-identifier INSTANCE_ID \
  --db-snapshot-identifier SNAPSHOT_NAME

# List snapshots
aws rds describe-db-snapshots
```

### Secrets Manager
```bash
# Get secret value
aws secretsmanager get-secret-value \
  --secret-id SECRET_NAME

# Get secret in JSON format
aws secretsmanager get-secret-value \
  --secret-id SECRET_NAME \
  --query 'SecretString' \
  --output text | jq

# List secrets
aws secretsmanager list-secrets
```

### CloudWatch Logs
```bash
# Tail logs (follow)
aws logs tail /ecs/LOG_GROUP_NAME --follow

# Tail logs (last N minutes)
aws logs tail /ecs/LOG_GROUP_NAME --since 10m

# List log groups
aws logs describe-log-groups

# List log streams
aws logs describe-log-streams --log-group-name LOG_GROUP_NAME

# Get log events
aws logs get-log-events \
  --log-group-name LOG_GROUP_NAME \
  --log-stream-name STREAM_NAME
```

### CloudWatch Alarms
```bash
# List alarms
aws cloudwatch describe-alarms

# Get alarm status
aws cloudwatch describe-alarms \
  --alarm-names ALARM_NAME

# Set alarm state (for testing)
aws cloudwatch set-alarm-state \
  --alarm-name ALARM_NAME \
  --state-value ALARM \
  --state-reason "Testing"
```

### Application Load Balancer
```bash
# List load balancers
aws elbv2 describe-load-balancers

# List target groups
aws elbv2 describe-target-groups

# Check target health
aws elbv2 describe-target-health \
  --target-group-arn TARGET_GROUP_ARN

# List listeners
aws elbv2 describe-listeners \
  --load-balancer-arn ALB_ARN

# List listener rules
aws elbv2 describe-rules --listener-arn LISTENER_ARN
```

### IAM
```bash
# List roles
aws iam list-roles

# Get role details
aws iam get-role --role-name ROLE_NAME

# Get role trust policy
aws iam get-role \
  --role-name ROLE_NAME \
  --query 'Role.AssumeRolePolicyDocument'

# List attached policies
aws iam list-attached-role-policies --role-name ROLE_NAME

# Get policy version
aws iam get-role-policy \
  --role-name ROLE_NAME \
  --policy-name POLICY_NAME
```

### SNS
```bash
# List topics
aws sns list-topics

# List subscriptions
aws sns list-subscriptions

# Publish test message
aws sns publish \
  --topic-arn TOPIC_ARN \
  --message "Test message"
```

## Terraform Commands

### Initialize and Plan
```bash
# Navigate to terraform directory
cd terraform

# Initialize Terraform
terraform init

# Format code
terraform fmt -recursive

# Validate configuration
terraform validate

# Plan changes
terraform plan

# Plan with specific variables
terraform plan -var="environment=prod"

# Save plan to file
terraform plan -out=tfplan
```

### Apply and Destroy
```bash
# Apply changes
terraform apply

# Apply without confirmation
terraform apply -auto-approve

# Apply saved plan
terraform apply tfplan

# Apply specific resource
terraform apply -target=module.ecs

# Destroy all resources
terraform destroy

# Destroy without confirmation
terraform destroy -auto-approve

# Destroy specific resource
terraform destroy -target=module.rds
```

### State Management
```bash
# Show state
terraform show

# List resources
terraform state list

# Show specific resource
terraform state show module.ecs.aws_ecs_cluster.main

# Remove resource from state
terraform state rm module.ecs.aws_ecs_service.frontend

# Pull remote state
terraform state pull

# Push local state
terraform state push

# Refresh state
terraform refresh
```

### Outputs
```bash
# Show all outputs
terraform output

# Show specific output
terraform output alb_dns_name

# Output in JSON format
terraform output -json

# Save outputs to file
terraform output -json > outputs.json
```

### Workspace Management
```bash
# List workspaces
terraform workspace list

# Create workspace
terraform workspace new dev

# Switch workspace
terraform workspace select dev

# Delete workspace
terraform workspace delete dev
```

### Import Existing Resources
```bash
# Import VPC
terraform import module.networking.aws_vpc.main vpc-12345678

# Import security group
terraform import module.security.aws_security_group.alb sg-12345678
```

## Docker Commands

### Build and Tag
```bash
# Build image
docker build -t IMAGE_NAME:TAG .

# Build with no cache
docker build --no-cache -t IMAGE_NAME:TAG .

# Build with build args
docker build --build-arg ARG_NAME=value -t IMAGE_NAME:TAG .

# Tag image
docker tag IMAGE_NAME:TAG REGISTRY_URL:TAG

# Multi-platform build
docker buildx build --platform linux/amd64,linux/arm64 -t IMAGE_NAME:TAG .
```

### Run and Test
```bash
# Run container
docker run -p 8080:80 IMAGE_NAME:TAG

# Run in background
docker run -d -p 8080:80 IMAGE_NAME:TAG

# Run with environment variables
docker run -e VAR_NAME=value -p 8080:80 IMAGE_NAME:TAG

# Run with volume mount
docker run -v $(pwd):/app -p 8080:80 IMAGE_NAME:TAG

# Run and remove after exit
docker run --rm -p 8080:80 IMAGE_NAME:TAG
```

### Manage Containers
```bash
# List running containers
docker ps

# List all containers
docker ps -a

# Stop container
docker stop CONTAINER_ID

# Remove container
docker rm CONTAINER_ID

# View logs
docker logs CONTAINER_ID

# Follow logs
docker logs -f CONTAINER_ID

# Execute command in container
docker exec -it CONTAINER_ID /bin/bash

# Inspect container
docker inspect CONTAINER_ID
```

### Manage Images
```bash
# List images
docker images

# Remove image
docker rmi IMAGE_ID

# Remove unused images
docker image prune

# Remove all images
docker image prune -a

# Inspect image
docker inspect IMAGE_NAME:TAG

# View image history
docker history IMAGE_NAME:TAG
```

### Push to Registry
```bash
# Login to registry
docker login REGISTRY_URL

# Push image
docker push REGISTRY_URL:TAG

# Push all tags
docker push --all-tags REGISTRY_URL
```

### Docker Compose (Local Testing)
```bash
# Start services
docker-compose up

# Start in background
docker-compose up -d

# Stop services
docker-compose down

# View logs
docker-compose logs

# Rebuild services
docker-compose up --build
```

## Git Commands

### Basic Operations
```bash
# Initialize repository
git init

# Add files
git add .

# Commit changes
git commit -m "Message"

# Push to remote
git push origin main

# Pull from remote
git pull origin main

# Check status
git status

# View history
git log --oneline
```

### Branch Management
```bash
# Create branch
git branch develop

# Switch branch
git checkout develop

# Create and switch
git checkout -b feature-branch

# List branches
git branch -a

# Delete branch
git branch -d branch-name

# Merge branch
git merge branch-name
```

### Remote Management
```bash
# Add remote
git remote add origin URL

# View remotes
git remote -v

# Change remote URL
git remote set-url origin NEW_URL

# Remove remote
git remote remove origin
```

## NPM Commands (Frontend)

### Install and Build
```bash
cd app/frontend

# Install dependencies
npm install

# Install specific package
npm install package-name

# Install dev dependency
npm install --save-dev package-name

# Update dependencies
npm update

# Audit vulnerabilities
npm audit

# Fix vulnerabilities
npm audit fix
```

### Development
```bash
# Start dev server
npm run dev

# Build for production
npm run build

# Preview production build
npm run preview

# Run linter
npm run lint
```

## Python Commands (Backend)

### Virtual Environment
```bash
cd app/backend

# Create virtual environment
python -m venv venv

# Activate (Linux/Mac)
source venv/bin/activate

# Activate (Windows)
venv\Scripts\activate

# Deactivate
deactivate
```

### Dependencies
```bash
# Install dependencies
pip install -r requirements.txt

# Install specific package
pip install package-name

# Update package
pip install --upgrade package-name

# Generate requirements
pip freeze > requirements.txt

# Install in development mode
pip install -e .
```

### Run Application
```bash
# Run Flask app
python app.py

# Run with Gunicorn
gunicorn --bind 0.0.0.0:5000 app:app

# Run with hot reload
FLASK_ENV=development python app.py
```

## Health Check Commands

### Check Infrastructure
```bash
# ECS services status
aws ecs describe-services \
  --cluster CLUSTER_NAME \
  --services SERVICE1 SERVICE2 \
  --query 'services[*].[serviceName,status,runningCount,desiredCount]' \
  --output table

# Target health
aws elbv2 describe-target-health \
  --target-group-arn TARGET_GROUP_ARN \
  --output table

# RDS status
aws rds describe-db-instances \
  --query 'DBInstances[*].[DBInstanceIdentifier,DBInstanceStatus]' \
  --output table

# CloudWatch alarms
aws cloudwatch describe-alarms \
  --query 'MetricAlarms[*].[AlarmName,StateValue]' \
  --output table
```

### Test Endpoints
```bash
# Test ALB
curl http://ALB_DNS_NAME

# Test health endpoint
curl http://ALB_DNS_NAME/health

# Test API endpoint
curl http://ALB_DNS_NAME/api/health

# Test with verbose output
curl -v http://ALB_DNS_NAME

# Test with headers
curl -H "Content-Type: application/json" http://ALB_DNS_NAME/api/tasks
```

## Monitoring Commands

### View Logs
```bash
# Backend logs (last 10 minutes)
aws logs tail /ecs/three-tier-app-dev-backend --since 10m

# Frontend logs (follow)
aws logs tail /ecs/three-tier-app-dev-frontend --follow

# Filter logs
aws logs filter-log-events \
  --log-group-name /ecs/three-tier-app-dev-backend \
  --filter-pattern "ERROR"
```

### Metrics
```bash
# Get CPU utilization
aws cloudwatch get-metric-statistics \
  --namespace AWS/ECS \
  --metric-name CPUUtilization \
  --dimensions Name=ServiceName,Value=SERVICE_NAME Name=ClusterName,Value=CLUSTER_NAME \
  --start-time $(date -u -d '1 hour ago' +%Y-%m-%dT%H:%M:%S) \
  --end-time $(date -u +%Y-%m-%dT%H:%M:%S) \
  --period 300 \
  --statistics Average
```

## Cleanup Commands

### Remove All Resources
```bash
# Terraform destroy
cd terraform
terraform destroy -auto-approve

# Delete ECR images
aws ecr batch-delete-image \
  --repository-name REPO_NAME \
  --image-ids imageTag=latest

# Delete ECR repositories
aws ecr delete-repository --repository-name REPO_NAME --force

# Empty and delete S3 bucket
aws s3 rm s3://BUCKET_NAME --recursive
aws s3api delete-bucket --bucket BUCKET_NAME

# Delete CloudWatch log groups
aws logs delete-log-group --log-group-name LOG_GROUP_NAME
```

## Troubleshooting Commands

### Debug ECS Tasks
```bash
# Get task definition
aws ecs describe-task-definition \
  --task-definition TASK_DEFINITION_NAME

# Get task details
aws ecs describe-tasks \
  --cluster CLUSTER_NAME \
  --tasks TASK_ARN

# Check stopped tasks
aws ecs list-tasks \
  --cluster CLUSTER_NAME \
  --desired-status STOPPED

# Get stopped reason
aws ecs describe-tasks \
  --cluster CLUSTER_NAME \
  --tasks TASK_ARN \
  --query 'tasks[0].containers[0].reason'
```

### Debug Networking
```bash
# Check security groups
aws ec2 describe-security-groups \
  --group-ids SG_ID

# Check subnets
aws ec2 describe-subnets --subnet-ids SUBNET_ID

# Check route tables
aws ec2 describe-route-tables --route-table-ids RT_ID

# Check NAT gateway
aws ec2 describe-nat-gateways --nat-gateway-ids NAT_ID
```

## Useful Aliases

Add these to your shell profile (~/.bashrc or ~/.zshrc):

```bash
# Terraform
alias tf='terraform'
alias tfi='terraform init'
alias tfp='terraform plan'
alias tfa='terraform apply'
alias tfd='terraform destroy'
alias tfo='terraform output'

# AWS
alias awswho='aws sts get-caller-identity'
alias awsregion='aws configure get region'

# Docker
alias dps='docker ps'
alias dpsa='docker ps -a'
alias di='docker images'
alias dlog='docker logs -f'

# Git
alias gs='git status'
alias ga='git add'
alias gc='git commit -m'
alias gp='git push'
alias gl='git log --oneline'
```

## Quick Diagnosis Script

Save this as `diagnose.sh`:

```bash
#!/bin/bash
echo "=== Three-Tier App Diagnostics ==="
echo ""

echo "1. ECS Services:"
aws ecs describe-services \
  --cluster three-tier-app-dev-cluster \
  --services three-tier-app-dev-frontend-service three-tier-app-dev-backend-service \
  --query 'services[*].[serviceName,status,runningCount,desiredCount]' \
  --output table

echo ""
echo "2. Target Health:"
FRONTEND_TG=$(cd terraform && terraform output -raw frontend_target_group_arn)
BACKEND_TG=$(cd terraform && terraform output -raw backend_target_group_arn)
aws elbv2 describe-target-health --target-group-arn $FRONTEND_TG --output table
aws elbv2 describe-target-health --target-group-arn $BACKEND_TG --output table

echo ""
echo "3. RDS Status:"
aws rds describe-db-instances \
  --query 'DBInstances[*].[DBInstanceIdentifier,DBInstanceStatus]' \
  --output table

echo ""
echo "4. Recent Backend Logs:"
aws logs tail /ecs/three-tier-app-dev-backend --since 5m

echo ""
echo "=== Diagnostics Complete ==="
```

---

**Tip**: Save commonly used commands in a script or add them to your shell aliases for quick access.

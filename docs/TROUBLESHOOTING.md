# Troubleshooting Guide

This guide covers common issues and their solutions for the Three-Tier AWS DevOps Project.

## Table of Contents

- [Terraform Issues](#terraform-issues)
- [Docker Issues](#docker-issues)
- [ECS Issues](#ecs-issues)
- [RDS Database Issues](#rds-database-issues)
- [GitHub Actions Issues](#github-actions-issues)
- [Application Issues](#application-issues)
- [Networking Issues](#networking-issues)

---

## Terraform Issues

### Issue: "Error loading state: BucketNotFound"

**Cause**: S3 backend bucket doesn't exist.

**Solution**:
```bash
# Create the S3 bucket first
aws s3api create-bucket \
  --bucket three-tier-terraform-state-bucket \
  --region us-east-1

aws s3api put-bucket-versioning \
  --bucket three-tier-terraform-state-bucket \
  --versioning-configuration Status=Enabled
```

### Issue: "Error acquiring the state lock"

**Cause**: Previous Terraform operation didn't release the lock.

**Solution**:
```bash
# S3 native locking creates a .tflock file
# Wait a few minutes for the lock to expire automatically

# Or force unlock (use with caution)
terraform force-unlock LOCK_ID
```

### Issue: "Error creating VPC: VpcLimitExceeded"

**Cause**: AWS account VPC limit reached (default: 5 per region).

**Solution**:
1. Delete unused VPCs
2. Request a limit increase from AWS Support
3. Use a different region

### Issue: "InvalidParameterException: The new ARN and resource ID format must be enabled"

**Cause**: ECS needs the new ARN format enabled.

**Solution**:
```bash
aws ecs put-account-setting-default \
  --name serviceLongArnFormat \
  --value enabled \
  --region us-east-1

aws ecs put-account-setting-default \
  --name taskLongArnFormat \
  --value enabled \
  --region us-east-1

aws ecs put-account-setting-default \
  --name containerInstanceLongArnFormat \
  --value enabled \
  --region us-east-1
```

---

## Docker Issues

### Issue: "Cannot connect to the Docker daemon"

**Cause**: Docker service not running.

**Solution**:
```bash
# Windows (Docker Desktop)
# Start Docker Desktop application

# Linux
sudo systemctl start docker
sudo systemctl enable docker
```

### Issue: "denied: Your authorization token has expired"

**Cause**: ECR login token expired (valid for 12 hours).

**Solution**:
```bash
aws ecr get-login-password --region us-east-1 | \
  docker login --username AWS --password-stdin YOUR_ACCOUNT_ID.dkr.ecr.us-east-1.amazonaws.com
```

### Issue: Frontend build fails with "ENOENT: no such file or directory"

**Cause**: Missing dependencies or incorrect file paths.

**Solution**:
```bash
cd app/frontend

# Clean install
rm -rf node_modules package-lock.json
npm install

# Verify files exist
ls -la src/
ls -la public/

# Build locally to test
npm run build
```

### Issue: Backend Docker build fails with "ERROR: Could not find a version"

**Cause**: Package version conflicts in requirements.txt.

**Solution**:
```bash
cd app/backend

# Create virtual environment and test
python -m venv venv
source venv/bin/activate  # Windows: venv\Scripts\activate
pip install -r requirements.txt

# Update requirements if needed
pip freeze > requirements.txt
```

---

## ECS Issues

### Issue: "Service is unable to consistently start tasks successfully"

**Cause**: Health checks failing, insufficient resources, or container crashes.

**Solution**:

1. **Check CloudWatch logs**:
```bash
aws logs tail /ecs/three-tier-app-dev-backend --follow
```

2. **Check task stopped reason**:
```bash
aws ecs describe-tasks \
  --cluster three-tier-app-dev-cluster \
  --tasks TASK_ARN \
  --query 'tasks[0].stoppedReason'
```

3. **Common fixes**:
   - Increase health check grace period
   - Increase task CPU/memory
   - Fix database connection issues
   - Check security group rules

### Issue: "CannotPullContainerError: pull image manifest has been retried"

**Cause**: ECR image doesn't exist or ECS can't access ECR.

**Solution**:

1. **Verify image exists**:
```bash
aws ecr describe-images \
  --repository-name three-tier-app-dev-frontend \
  --image-ids imageTag=latest
```

2. **Verify task execution role has ECR permissions**:
```bash
aws iam get-role-policy \
  --role-name three-tier-app-dev-ecs-exec-xxxxx \
  --policy-name three-tier-app-dev-ecr-access-xxxxx
```

3. **Check VPC endpoints or NAT Gateway** if tasks are in private subnets

### Issue: Tasks start but show "Unhealthy" status

**Cause**: Health check endpoint failing.

**Solution**:

1. **Test health check manually**:
```bash
# Get task ENI private IP
TASK_IP=$(aws ecs describe-tasks \
  --cluster three-tier-app-dev-cluster \
  --tasks TASK_ARN \
  --query 'tasks[0].attachments[0].details[?name==`privateIPv4Address`].value' \
  --output text)

# Test health endpoint (from bastion or VPN)
curl http://$TASK_IP/api/health
```

2. **Increase health check timeouts**:
   - Edit ALB target group health check settings
   - Increase interval and timeout values

### Issue: "Failed to register targets: TargetGroupNotFound"

**Cause**: ALB target group doesn't exist or was deleted.

**Solution**:
```bash
# Verify target groups exist
aws elbv2 describe-target-groups \
  --names three-tier-app-dev-frontend-tg

# Re-run Terraform if deleted
terraform apply -target=module.alb
```

---

## RDS Database Issues

### Issue: "Can't connect to MySQL server"

**Cause**: Security group, network, or credentials issue.

**Solution**:

1. **Verify RDS is running**:
```bash
aws rds describe-db-instances \
  --db-instance-identifier three-tier-app-dev-db-xxxxx \
  --query 'DBInstances[0].DBInstanceStatus'
```

2. **Check security group rules**:
```bash
# Backend security group should allow connection to RDS security group
aws ec2 describe-security-groups \
  --group-ids BACKEND_SG_ID RDS_SG_ID
```

3. **Verify credentials in Secrets Manager**:
```bash
aws secretsmanager get-secret-value \
  --secret-id three-tier-app-dev-db-credentials-xxxxx \
  --query 'SecretString' \
  --output text | jq
```

4. **Test connection from ECS task**:
```bash
# Execute into running backend task
aws ecs execute-command \
  --cluster three-tier-app-dev-cluster \
  --task TASK_ID \
  --container backend \
  --interactive \
  --command "/bin/bash"

# Inside container
python -c "import pymysql; pymysql.connect(host='RDS_ENDPOINT', user='admin', password='PASSWORD', database='taskmanager')"
```

### Issue: "Access denied for user 'admin'@'IP'"

**Cause**: Incorrect database credentials.

**Solution**:
```bash
# Get correct credentials
aws secretsmanager get-secret-value \
  --secret-id three-tier-app-dev-db-credentials-xxxxx \
  --query 'SecretString' \
  --output text | jq -r '.password'

# Update environment variables in ECS task definition
# Or rotate the secret and update application
```

### Issue: RDS instance is in "storage-full" state

**Cause**: Database storage is full.

**Solution**:
```bash
# Increase allocated storage
aws rds modify-db-instance \
  --db-instance-identifier three-tier-app-dev-db-xxxxx \
  --allocated-storage 30 \
  --apply-immediately
```

---

## GitHub Actions Issues

### Issue: "Error: Credentials could not be loaded"

**Cause**: OIDC authentication failed.

**Solution**:

1. **Verify repository variables**:
   - Go to Settings → Secrets and variables → Actions → Variables
   - Ensure `AWS_ROLE_ARN` and `AWS_REGION` are set

2. **Verify IAM role trust policy**:
```bash
aws iam get-role \
  --role-name three-tier-app-dev-github-actions-xxxxx \
  --query 'Role.AssumeRolePolicyDocument'
```

3. **Ensure workflow has correct permissions**:
```yaml
permissions:
  id-token: write
  contents: read
```

### Issue: "Error: Failed to register task definition"

**Cause**: Task definition JSON is invalid or missing required fields.

**Solution**:

1. **Check task definition format**:
```bash
aws ecs describe-task-definition \
  --task-definition three-tier-app-dev-backend \
  --query 'taskDefinition' \
  > task-def.json
```

2. **Validate JSON**:
```bash
cat task-def.json | jq empty
```

3. **Check required fields**: executionRoleArn, taskRoleArn, family, containerDefinitions

### Issue: Workflow succeeds but ECS service doesn't update

**Cause**: Task definition not changed or force deployment not triggered.

**Solution**:
```bash
# Force new deployment manually
aws ecs update-service \
  --cluster three-tier-app-dev-cluster \
  --service three-tier-app-dev-backend-service \
  --force-new-deployment
```

---

## Application Issues

### Issue: Frontend shows "Backend is unavailable"

**Cause**: Backend not running or ALB routing misconfigured.

**Solution**:

1. **Test backend directly**:
```bash
# Get ALB DNS name
ALB_DNS=$(terraform output -raw alb_dns_name)

# Test backend endpoint
curl http://$ALB_DNS/api/health
```

2. **Check ALB listener rules**:
```bash
aws elbv2 describe-rules \
  --listener-arn LISTENER_ARN
```

3. **Verify target group health**:
```bash
aws elbv2 describe-target-health \
  --target-group-arn BACKEND_TG_ARN
```

### Issue: "Failed to fetch tasks" error

**Cause**: Backend can't connect to database.

**Solution**:

1. **Check backend logs**:
```bash
aws logs tail /ecs/three-tier-app-dev-backend --follow
```

2. **Verify database connection**:
   - Check RDS endpoint is correct
   - Verify security groups allow connection
   - Test database credentials

### Issue: Tasks are created but not persisted after refresh

**Cause**: Using SQLite instead of RDS in production.

**Solution**:
Ensure backend uses environment variables for database connection:
```python
# In database.py
db_host = os.getenv('DB_HOST')  # Should use RDS endpoint
# Not: db_path = 'tasks.db'  # SQLite file
```

### Issue: CORS errors in browser console

**Cause**: Backend not allowing frontend origin.

**Solution**:

The backend already has CORS enabled:
```python
from flask_cors import CORS
CORS(app)
```

If issues persist:
```python
# In app.py, configure specific origin
CORS(app, origins=["http://ALB_DNS_NAME"])
```

---

## Networking Issues

### Issue: "Client.RequestLimitExceeded: Request limit exceeded"

**Cause**: Too many API calls to AWS (rate limiting).

**Solution**:
```bash
# Wait a few minutes and retry
# Or use exponential backoff in scripts
```

### Issue: NAT Gateway incurring high costs

**Solution**:
```hcl
# In terraform.tfvars
enable_nat_gateway = false

# Then configure VPC endpoints instead (see networking module)
```

### Issue: Can't access application via ALB DNS name

**Cause**: Security groups, target registration, or DNS propagation.

**Solution**:

1. **Verify ALB is active**:
```bash
aws elbv2 describe-load-balancers \
  --names three-tier-app-dev-alb \
  --query 'LoadBalancers[0].State'
```

2. **Check target registration**:
```bash
aws elbv2 describe-target-health \
  --target-group-arn FRONTEND_TG_ARN
```

3. **Test from local machine**:
```bash
curl -v http://ALB_DNS_NAME
```

---

## Diagnostic Commands

### Quick Health Check

```bash
#!/bin/bash
# health-check.sh

echo "=== Infrastructure Health Check ==="

# ECS Services
echo "ECS Services:"
aws ecs describe-services \
  --cluster three-tier-app-dev-cluster \
  --services three-tier-app-dev-frontend-service three-tier-app-dev-backend-service \
  --query 'services[*].[serviceName,status,runningCount,desiredCount]' \
  --output table

# Target Health
echo "Target Groups:"
FRONTEND_TG=$(terraform output -raw frontend_target_group_arn 2>/dev/null)
BACKEND_TG=$(terraform output -raw backend_target_group_arn 2>/dev/null)

aws elbv2 describe-target-health --target-group-arn $FRONTEND_TG --output table
aws elbv2 describe-target-health --target-group-arn $BACKEND_TG --output table

# RDS Status
echo "RDS Status:"
aws rds describe-db-instances \
  --query 'DBInstances[*].[DBInstanceIdentifier,DBInstanceStatus,Endpoint.Address]' \
  --output table

# CloudWatch Alarms
echo "CloudWatch Alarms:"
aws cloudwatch describe-alarms \
  --alarm-name-prefix three-tier-app \
  --query 'MetricAlarms[*].[AlarmName,StateValue]' \
  --output table
```

### View Recent Logs

```bash
# Backend logs (last 10 minutes)
aws logs tail /ecs/three-tier-app-dev-backend \
  --since 10m \
  --follow

# Frontend logs
aws logs tail /ecs/three-tier-app-dev-frontend \
  --since 10m \
  --follow
```

---

## Getting Help

If you're still experiencing issues:

1. **Check CloudWatch Logs** for detailed error messages
2. **Review Terraform state**: `terraform show`
3. **Verify AWS resource quotas**: Check Service Quotas in AWS Console
4. **Check AWS Service Health Dashboard**: https://health.aws.amazon.com/health/status
5. **Review GitHub Actions logs** for deployment failures

## Prevention Tips

✅ Always run `terraform plan` before `terraform apply`
✅ Test Docker images locally before pushing to ECR
✅ Monitor CloudWatch metrics and set up alarms
✅ Enable detailed CloudWatch logs for debugging
✅ Use `terraform state list` to track managed resources
✅ Keep Terraform state in S3 with versioning enabled
✅ Tag all resources for easy identification
✅ Document any manual changes made outside Terraform

---

**Remember**: Most issues can be diagnosed through CloudWatch Logs and AWS CLI describe commands. Always check logs first!

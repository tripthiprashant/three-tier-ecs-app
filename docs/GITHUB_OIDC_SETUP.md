# GitHub OIDC Setup Guide

This guide explains how to configure GitHub Actions to authenticate with AWS using OpenID Connect (OIDC) instead of long-lived access keys.

## Why GitHub OIDC?

(cite index="1-50">✅ **More Secure**: Use GitHub OIDC with an IAM role instead of long-lived AWS access keys</cite>

- No hardcoded credentials
- Short-lived tokens
- Automatic rotation
- Fine-grained permissions
- Audit trail in CloudTrail

## Prerequisites

- AWS account with administrator access
- GitHub repository for the project
- Terraform infrastructure already deployed (creates OIDC provider and role automatically)

## Step 1: Verify OIDC Provider and Role

The Terraform configuration automatically creates:
1. **GitHub OIDC Provider** in IAM
2. **GitHub Actions IAM Role** with appropriate permissions

After running `terraform apply`, you'll see these outputs:

```bash
terraform output github_actions_role_arn
# Output: arn:aws:iam::123456789012:role/three-tier-app-dev-github-actions-xxxxx
```

## Step 2: Configure GitHub Repository Variables

(cite index="1-49">Go to your GitHub repository and add the following repository variables:</cite>

1. Navigate to: **Settings** → **Secrets and variables** → **Actions** → **Variables** tab

2. Click **New repository variable** and add each of the following:

| Variable Name | Value | Description |
|--------------|-------|-------------|
| `AWS_REGION` | `us-east-1` | AWS region |
| `AWS_ROLE_ARN` | (from Terraform output) | GitHub Actions IAM role ARN |
| `ECS_CLUSTER` | (from Terraform output) | ECS cluster name |
| `FRONTEND_SERVICE` | (from Terraform output) | Frontend ECS service name |
| `BACKEND_SERVICE` | (from Terraform output) | Backend ECS service name |
| `FRONTEND_ECR_REPO` | (from Terraform output) | Frontend ECR repository URL |
| `BACKEND_ECR_REPO` | (from Terraform output) | Backend ECR repository URL |

### Get Values from Terraform

```bash
cd terraform

# Get all required values
terraform output github_actions_role_arn
terraform output ecs_cluster_name
terraform output frontend_service_name
terraform output backend_service_name
terraform output frontend_ecr_repository_url
terraform output backend_ecr_repository_url
```

## Step 3: Update GitHub Actions Workflow (Already Configured)

The workflows in `.github/workflows/` are already configured to use OIDC:

```yaml
permissions:
  id-token: write  # Required for OIDC
  contents: read

jobs:
  deploy:
    steps:
      - name: Configure AWS Credentials
        uses: aws-actions/configure-aws-credentials@v4
        with:
          role-to-assume: ${{ vars.AWS_ROLE_ARN }}
          aws-region: ${{ vars.AWS_REGION }}
          role-session-name: GitHubActions-Deploy
```

## Step 4: Verify Trust Policy

The IAM role trust policy restricts access to your specific GitHub repository and branch:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Federated": "arn:aws:iam::ACCOUNT_ID:oidc-provider/token.actions.githubusercontent.com"
      },
      "Action": "sts:AssumeRoleWithWebIdentity",
      "Condition": {
        "StringEquals": {
          "token.actions.githubusercontent.com:aud": "sts.amazonaws.com"
        },
        "StringLike": {
          "token.actions.githubusercontent.com:sub": "repo:YOUR_ORG/YOUR_REPO:ref:refs/heads/main"
        }
      }
    }
  ]
}
```

**Security Note**: This restricts the role to only be assumed by GitHub Actions running on the `main` branch of your repository.

## Step 5: Test OIDC Authentication

### Test with Terraform Apply Workflow

1. Go to **Actions** tab in your GitHub repository
2. Select **Terraform Apply** workflow
3. Click **Run workflow**
4. Type `APPLY` to confirm
5. Monitor the logs

If OIDC is configured correctly, you'll see:

```
Configure AWS Credentials
✓ Assumed role: arn:aws:iam::123456789012:role/three-tier-app-dev-github-actions-xxxxx
```

### Test with Application CI/CD Workflow

Push a change to the `main` branch:

```bash
# Make a small change
echo "# Test OIDC" >> README.md

git add README.md
git commit -m "Test OIDC authentication"
git push origin main
```

Monitor the workflow execution in GitHub Actions.

## Step 6: Restrict IAM Role (Optional)

For additional security, you can manually update the IAM role trust policy to restrict it to specific GitHub repositories:

```bash
# Replace YOUR_GITHUB_ORG and YOUR_REPO_NAME
aws iam update-assume-role-policy \
  --role-name three-tier-app-dev-github-actions-xxxxx \
  --policy-document '{
    "Version": "2012-10-17",
    "Statement": [{
      "Effect": "Allow",
      "Principal": {
        "Federated": "arn:aws:iam::ACCOUNT_ID:oidc-provider/token.actions.githubusercontent.com"
      },
      "Action": "sts:AssumeRoleWithWebIdentity",
      "Condition": {
        "StringEquals": {
          "token.actions.githubusercontent.com:aud": "sts.amazonaws.com"
        },
        "StringLike": {
          "token.actions.githubusercontent.com:sub": "repo:YOUR_GITHUB_ORG/YOUR_REPO_NAME:ref:refs/heads/main"
        }
      }
    }]
  }'
```

## Troubleshooting OIDC Issues

### Error: "Not authorized to perform sts:AssumeRoleWithWebIdentity"

**Cause**: IAM role trust policy doesn't allow GitHub Actions to assume the role.

**Solution**:
1. Verify the OIDC provider exists in IAM
2. Check the trust policy allows `token.actions.githubusercontent.com`
3. Ensure the repository name in the trust policy is correct
4. Verify you're running the workflow from the `main` branch

### Error: "An error occurred (AccessDenied) when calling the GetAuthorizationToken operation"

**Cause**: IAM role doesn't have ECR permissions.

**Solution**:
Verify the role has the following permissions:
```json
{
  "Effect": "Allow",
  "Action": [
    "ecr:GetAuthorizationToken",
    "ecr:BatchCheckLayerAvailability",
    "ecr:GetDownloadUrlForLayer",
    "ecr:BatchGetImage",
    "ecr:PutImage"
  ],
  "Resource": "*"
}
```

### Error: "Could not assume role"

**Cause**: Missing `id-token: write` permission in workflow.

**Solution**:
Ensure the workflow has:
```yaml
permissions:
  id-token: write
  contents: read
```

## IAM Permissions Overview

The GitHub Actions role created by Terraform has permissions for:

✅ **ECR**: Push and pull Docker images
✅ **ECS**: Update services, describe tasks, register task definitions
✅ **IAM**: Pass ECS task execution role
✅ **CloudWatch Logs**: Create log groups and streams

## Security Best Practices

1. ✅ **Use OIDC instead of access keys** - Already configured
2. ✅ **Restrict to specific repository and branch** - Configure in trust policy
3. ✅ **Least-privilege permissions** - Role has only required permissions
4. ✅ **Monitor CloudTrail logs** - Track all API calls made by the role
5. ✅ **Rotate tokens automatically** - OIDC tokens are short-lived (1 hour)

## Verification Checklist

- [ ] OIDC provider exists in IAM
- [ ] GitHub Actions role exists with correct trust policy
- [ ] All repository variables are configured in GitHub
- [ ] Workflow has `id-token: write` permission
- [ ] Test workflow runs successfully
- [ ] No AWS access keys stored in GitHub Secrets

## Additional Resources

- [GitHub Actions OIDC Documentation](https://docs.github.com/en/actions/deployment/security-hardening-your-deployments/configuring-openid-connect-in-amazon-web-services)
- [AWS IAM OIDC Identity Providers](https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles_providers_create_oidc.html)
- [aws-actions/configure-aws-credentials](https://github.com/aws-actions/configure-aws-credentials)

---

**Security Note**: Never commit AWS access keys to Git. Always use OIDC or IAM roles for GitHub Actions authentication.

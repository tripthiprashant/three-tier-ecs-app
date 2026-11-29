
terraform {
  backend "s3" {
    bucket  = "three-tier-terr-137" # Change this to your unique bucket name
    key     = "three-tier-app/terraform.tfstate"
    region  = "us-east-1"
    encrypt = true

    # Use S3 native locking instead of DynamoDB
    use_lockfile = true
  }
}


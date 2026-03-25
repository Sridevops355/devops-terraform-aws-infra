#!/bin/bash
# bootstrap-backend.sh
# Run this ONCE before terraform init to create the S3 backend and DynamoDB lock table
# Usage: ./scripts/bootstrap-backend.sh

set -euo pipefail

REGION="ap-southeast-2"
BUCKET="devops-terraform-state-sridevops3551"
TABLE="terraform-state-lock"
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

echo "======================================"
echo " Bootstrap Terraform Backend"
echo " Account: ${ACCOUNT_ID}"
echo " Region:  ${REGION}"
echo "======================================"

echo "[1/3] Creating S3 state bucket..."
aws s3api create-bucket \
  --bucket "${BUCKET}" \
  --region "${REGION}" \
  --create-bucket-configuration LocationConstraint="${REGION}" 2>/dev/null || echo "Bucket already exists."

aws s3api put-bucket-versioning \
  --bucket "${BUCKET}" \
  --versioning-configuration Status=Enabled

aws s3api put-bucket-encryption \
  --bucket "${BUCKET}" \
  --server-side-encryption-configuration '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]}'

aws s3api put-public-access-block \
  --bucket "${BUCKET}" \
  --public-access-block-configuration "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true"

echo "[2/3] Creating DynamoDB lock table..."
aws dynamodb create-table \
  --table-name "${TABLE}" \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST \
  --region "${REGION}" 2>/dev/null || echo "Table already exists."

echo "[3/3] Done."
echo ""
echo "Now run:"
echo "  terraform init"
echo "  export TF_VAR_db_password='yourpassword'"
echo "  export TF_VAR_container_image='your-ecr-url/image:tag'"
echo "  terraform plan -var-file=environments/staging/terraform.tfvars"
echo "  terraform apply -var-file=environments/staging/terraform.tfvars"

# Test Evidence — Terraform AWS Infrastructure

Tested on 26 March 2026.
Region: us-east-1 (N. Virginia)
Account: 103855224992

## Resources created by Terraform (35 total)

## 1. S3 Backend — bucket created
![S3 Backend](01-s3-backend-created.png)

## 2. S3 Backend — confirmed in console
![S3 Console](02-s3-backend-console.png)

## 3. Terraform init — all modules loaded
![Init](03-terraform-init.png)

## 4. Terraform validate — configuration valid
![Validate](04-terraform-validate.png)

## 5. Terraform apply — complete
![Apply](05-terraform-apply-complete.png)

## 6. AWS VPC — staging-vpc with subnets
![VPC](06-aws-vpc.png)

## 7. AWS ECS — staging-cluster running
![ECS](07-aws-ecs-cluster.png)

## 8. AWS ECR — devops-demo-staging repository
![ECR](08-aws-ecr.png)

## 9. AWS RDS — staging-postgres available
![RDS](09-aws-rds.png)

## 10. AWS S3 — app bucket
![S3](10-aws-s3-bucket.png)

## 11. AWS ALB — staging-alb active
![ALB](11-aws-alb.png)

## 12. AWS Security Groups — all three created
![SGs](12-aws-security-groups.png)
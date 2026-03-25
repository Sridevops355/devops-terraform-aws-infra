# Terraform AWS Infrastructure

![Terraform](https://img.shields.io/badge/IaC-Terraform-7B42BC?logo=terraform)
![AWS](https://img.shields.io/badge/Cloud-AWS-FF9900?logo=amazonaws)
![Postgres](https://img.shields.io/badge/DB-Postgres-4169E1?logo=postgresql)

**Built by Srikanth Nannapaneni**

---

## Why I built this

Project 1 builds and deploys a containerised app through a GitLab CI/CD pipeline. But where does that app actually run? What network does it live in? Who controls what traffic can reach it?

This project answers all of that. It provisions the entire AWS infrastructure that Project 1 deploys into — using Terraform so every resource is version-controlled, repeatable, and reviewable like any other piece of code.

The goal was to build something that a real team could actually use: modular, environment-aware, and structured so that changing one thing doesn't break everything else.

---

## What gets built

Running `terraform apply` for staging creates all of this:

```
AWS ap-southeast-2
│
├── VPC (10.0.0.0/16)
│   ├── Public Subnets  (10.0.1.0/24, 10.0.2.0/24)  ← ALB, NAT Gateway
│   ├── Private Subnets (10.0.10.0/24, 10.0.11.0/24) ← ECS Tasks, RDS
│   ├── Internet Gateway  ← public internet access
│   └── NAT Gateway       ← private subnet outbound (for ECR pulls)
│
├── Security Groups
│   ├── ALB SG    → accepts 80/443 from internet
│   ├── ECS SG    → accepts 5000 from ALB only
│   └── DB SG     → accepts 5432 from ECS only
│
├── Application Load Balancer
│   └── Target Group → forwards to ECS tasks on /health check
│
├── ECS Fargate Cluster
│   ├── ECR Repository   (stores Docker images, scans on push)
│   ├── Task Definition  (what to run, how much CPU/memory)
│   ├── Service          (keeps desired_count tasks running)
│   └── CloudWatch Logs  (30-day retention)
│
├── RDS Postgres 15.4
│   ├── Private subnet only (never publicly accessible)
│   ├── Encrypted storage
│   ├── Auto-scaling storage (20GB → 100GB)
│   └── 7-day automated backups
│
└── S3 Bucket
    ├── Versioning enabled
    ├── AES256 encryption
    ├── Public access fully blocked
    └── Lifecycle: delete old versions after 30 days
```

---

## The decisions I made and why

### Why modular Terraform instead of one big file?
A single flat Terraform file works fine for a demo. It doesn't work when you need to reuse components, test changes in isolation, or let different teams own different pieces. Breaking things into modules means the VPC team can change networking without touching the ECS config. That separation matters at scale.

### Why separate tfvars for staging and production?
Staging and production should be identical in structure but different in size and resilience. Staging runs 1 ECS task on `db.t3.micro` — cheap, good enough for testing. Production runs 2 tasks minimum on `db.t3.small` with Multi-AZ RDS. Same Terraform code, different inputs. That's the point.

### Why is the RDS instance in a private subnet with no public access?
Because databases should never be reachable from the internet, full stop. The only thing that can talk to RDS is an ECS task — enforced by security groups, not just convention. Even if someone misconfigures the VPC, `publicly_accessible = false` is a hard wall.

### Why `lifecycle { ignore_changes = [task_definition] }` on the ECS service?
The GitLab CI/CD pipeline (Project 1) updates the task definition on every deployment. Without this lifecycle rule, Terraform would try to revert that change the next time someone runs `terraform apply` — overwriting the pipeline's work. This tells Terraform: "you don't own task_definition, the pipeline does."

### Why store Terraform state in S3 with DynamoDB locking?
Local state files are fine when you're the only person touching infrastructure. The moment two people run `terraform apply` at the same time with local state, you get conflicts and potentially corrupted infrastructure. S3 stores the state safely, DynamoDB prevents concurrent applies. Standard practice for any team environment.

### Why `deletion_protection = true` in production?
Because I've seen what happens when someone runs `terraform destroy` in the wrong environment. It's the kind of mistake that ends careers. Deletion protection means you have to manually disable it in the AWS console before Terraform can remove the database — which means you have to think about it twice.

---

## Project structure

```
devops-terraform-aws-infra/
├── main.tf                              ← Wires all modules together
├── variables.tf                         ← All input variable definitions
├── outputs.tf                           ← Values printed after apply (ALB DNS, ECR URL etc.)
├── .gitignore                           ← Excludes state files, .terraform/, secrets
├── environments/
│   ├── staging/terraform.tfvars         ← Staging-specific values
│   └── production/terraform.tfvars      ← Production-specific values
├── modules/
│   ├── vpc/           main.tf           ← VPC, subnets, IGW, NAT, route tables
│   ├── security-groups/main.tf          ← ALB, ECS, DB security groups
│   ├── s3/            main.tf           ← Encrypted versioned private bucket
│   ├── rds/           main.tf           ← Postgres with backups and encryption
│   └── ecs/           main.tf           ← ECR, cluster, ALB, task def, service
└── scripts/
    └── bootstrap-backend.sh             ← Creates S3 bucket + DynamoDB table (run once)
```

---

## How to use it

**Step 1 — Create the Terraform state backend (run once)**
```bash
chmod +x scripts/bootstrap-backend.sh
./scripts/bootstrap-backend.sh
```

**Step 2 — Initialise Terraform**
```bash
terraform init
```

**Step 3 — Set secrets as environment variables (never in tfvars)**
```bash
export TF_VAR_db_password="your-secure-password"
export TF_VAR_container_image="123456789.dkr.ecr.ap-southeast-2.amazonaws.com/devops-demo:latest"
```

**Step 4 — Plan and review**
```bash
terraform plan -var-file=environments/staging/terraform.tfvars
```

**Step 5 — Apply**
```bash
terraform apply -var-file=environments/staging/terraform.tfvars
```

**Step 6 — Note the outputs**
```
alb_dns_name       = "staging-alb-xxxx.ap-southeast-2.elb.amazonaws.com"
ecr_repository_url = "123456789.dkr.ecr.ap-southeast-2.amazonaws.com/devops-demo-staging"
ecs_cluster_name   = "staging-cluster"
```

Copy `alb_dns_name` into GitLab CI/CD variables as `STAGING_ALB_DNS` — this connects Project 1 and Project 2.

---

## Destroying resources

```bash
# Staging — safe to destroy
terraform destroy -var-file=environments/staging/terraform.tfvars

# Production — deletion_protection on RDS will block destroy
# You must manually disable deletion protection in AWS console first
terraform destroy -var-file=environments/production/terraform.tfvars
```

---

## How this connects to the other projects

- **Project 1** (GitLab CI/CD) deploys Docker images into the ECS cluster this creates
- **Project 3** (Docker + ECS) shows the container configuration in detail
- **Project 4** (Monitoring) adds CloudWatch alarms on top of this infrastructure

---

## What I learned building this

The trickiest part was understanding the dependency chain. Terraform figures out most of it automatically — it knows ECS needs the VPC to exist first, so it builds the VPC first. But there are cases where you have to be explicit, like `depends_on = [aws_lb_listener.http]` on the ECS service, because Terraform can't infer that the service needs a working listener before it starts registering tasks.

The other thing I didn't expect: how much the security group design matters. Getting the traffic flow right — internet hits ALB, ALB hits ECS, ECS hits RDS, nothing goes the other way — took more careful thought than the Terraform syntax itself.

---

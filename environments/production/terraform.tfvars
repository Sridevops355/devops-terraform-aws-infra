environment = "production"
aws_region  = "ap-southeast-2"
app_name    = "devops-demo"

vpc_cidr             = "10.1.0.0/16"
availability_zones   = ["ap-southeast-2a", "ap-southeast-2b", "ap-southeast-2c"]
public_subnet_cidrs  = ["10.1.1.0/24", "10.1.2.0/24", "10.1.3.0/24"]
private_subnet_cidrs = ["10.1.10.0/24", "10.1.11.0/24", "10.1.12.0/24"]

db_name           = "appdb"
db_username       = "dbadmin"
db_instance_class = "db.t3.small"
# db_password     → set via: export TF_VAR_db_password="yourpassword"
# container_image → set via: export TF_VAR_container_image="ecr-url/image:tag"

container_port = 5000
task_cpu       = 512
task_memory    = 1024
desired_count  = 2

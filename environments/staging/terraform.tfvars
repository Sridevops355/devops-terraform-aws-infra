environment = "staging"
aws_region  = "ap-southeast-2"
app_name    = "devops-demo"

vpc_cidr             = "10.0.0.0/16"
availability_zones   = ["ap-southeast-2a", "ap-southeast-2b"]
public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24"]
private_subnet_cidrs = ["10.0.10.0/24", "10.0.11.0/24"]

db_name           = "appdb"
db_username       = "dbadmin"
db_instance_class = "db.t3.micro"
# db_password     → set via: export TF_VAR_db_password="yourpassword"
# container_image → set via: export TF_VAR_container_image="ecr-url/image:tag"

container_port = 5000
task_cpu       = 256
task_memory    = 512
desired_count  = 1

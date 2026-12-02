# Terraform 多云自动化部署方案

## 概述

本方案支持 **AWS** 和 **阿里云** 双平台的Terraform基础设施即代码(IaC)管理，实现：
- 基础设施版本化管理
- 多环境隔离（dev/staging/prod）
- CI/CD 全自动化部署
- 状态文件集中管理

---

## 目录结构

```
terraform/
├── modules/
│   ├── network/           # 网络模块
│   │   ├── vpc.tf
│   │   ├── subnet.tf
│   │   └── outputs.tf
│   ├── compute/           # 计算资源模块
│   │   ├── aws_ec2.tf
│   │   └── aliyun_ecs.tf
│   ├── database/          # 数据库模块
│   │   ├── aws_rds.tf
│   │   └── aliyun_rds.tf
│   └── storage/            # 存储模块
│       ├── aws_s3.tf
│       └── aliyun_oss.tf
├── environments/
│   ├── dev/
│   ├── staging/
│   └── prod/
├── providers/
│   ├── provider.tf
│   ├── variables.tf
│   └── terraform.tfvars
└── backend/
    └── backend.tf
```

---

## 一、Provider 配置

### 1.1 AWS Provider

```hcl
# providers/aws/provider.tf

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
  
  default_tags {
    tags = {
      Environment = var.environment
      ManagedBy   = "Terraform"
      Project     = var.project_name
    }
  }
}

# 使用 AWS Profile（可选）
# provider "aws" {
#   region  = var.aws_region
#   profile = var.aws_profile
# }
```

### 1.2 阿里云 Provider

```hcl
# providers/aliyun/provider.tf

terraform {
  required_providers {
    alicloud = {
      source  = "aliyun/alicloud"
      version = "~> 1.200"
    }
  }
}

provider "alicloud" {
  region = var.aliyun_region
  
  configuration_aliases = [alicloud.cn-hangzhou, alicloud.us-west-1]
}

# 多账号配置示例
# provider "alicloud" {
#   alias                = "hz"
#   region               = "cn-hangzhou"
#   access_key           = var.aliyun_access_key
#   secret_key           = var.aliyun_secret_key
#   assume_role_arn      = var.aliyun_ram_role_arn
# }
```

### 1.3 多Provider配置

```hcl
# providers/multi/provider.tf

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    alicloud = {
      source  = "aliyun/alicloud"
      version = "~> 1.200"
    }
  }
}

# AWS Provider
provider "aws" {
  alias  = "aws_primary"
  region = var.aws_region

  default_tags {
    tags = var.common_tags
  }
}

# AWS 备份Region
provider "aws" {
  alias  = "aws_backup"
  region = var.aws_backup_region
}

# 阿里云主区域
provider "alicloud" {
  alias  = "aliyun_primary"
  region = var.aliyun_region
}

# 阿里云异地区域
provider "alicloud" {
  alias  = "aliyun_backup"
  region = var.aliyun_backup_region
}
```

---

## 二、公共变量配置

```hcl
# providers/aliyun/variables.tf

variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-southeast-1"
}

variable "aws_backup_region" {
  description = "AWS backup region for disaster recovery"
  type        = string
  default     = "ap-northeast-1"
}

variable "aliyun_region" {
  description = "Aliyun region"
  type        = string
  default     = "cn-hangzhou"
}

variable "aliyun_backup_region" {
  description = "Aliyun backup region"
  type        = string
  default     = "cn-shanghai"
}

variable "environment" {
  description = "Environment name"
  type        = string
  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be dev, staging, or prod."
  }
}

variable "project_name" {
  description = "Project name"
  type        = string
}

variable "common_tags" {
  description = "Common tags for all resources"
  type        = map(string)
  default = {
    Project     = "my-project"
    Environment = "dev"
    ManagedBy   = "Terraform"
  }
}

# VPC配置
variable "vpc_cidr" {
  description = "VPC CIDR block"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "Public subnet CIDRs"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnet_cidrs" {
  description = "Private subnet CIDRs"
  type        = list(string)
  default     = ["10.0.10.0/24", "10.0.20.0/24"]
}

# EC2配置
variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.medium"
}

variable "ami_id" {
  description = "AMI ID"
  type        = string
  default     = ""  # 需根据实际填写
}
```

---

## 三、后端配置（状态管理）

### 3.1 AWS S3 + DynamoDB 后端

```hcl
# backend/aws_backend.tf

terraform {
  backend "s3" {
    bucket         = "my-terraform-state"
    key            = "project/terraform.tfstate"
    region         = "ap-southeast-1"
    encrypt        = true
    dynamodb_table = "terraform-locks"
  }
}

# 不使用 DynamoDB 锁
# terraform {
#   backend "s3" {
#     bucket         = "my-terraform-state"
#     key            = "project/terraform.tfstate"
#     region         = "ap-southeast-1"
#     encrypt        = true
#   }
# }
```

### 3.2 阿里云 OSS 后端

```hcl
# backend/aliyun_backend.tf

terraform {
  backend "oss" {
    bucket               = "my-terraform-state"
    key                  = "project/terraform.tfstate"
    region               = "cn-hangzhou"
    encrypt              = true
    tablestore_endpoint   = "https://terraform-lock.cn-hangzhou.ots.aliyuncs.com"
    tablestore_table      = "terraform_locks"
  }
}
```

### 3.3 创建后端资源

```bash
# AWS - 创建S3 Bucket和DynamoDB表
aws s3 mb s3://my-terraform-state --region ap-southeast-1
aws dynamodb create-table \
    --table-name terraform-locks \
    --attribute-name LockID \
    --attribute-type S \
    --key-type HASH \
    --billing-mode PAY_PER_REQUEST

# 启用版本控制
aws s3api put-bucket-versioning \
    --bucket my-terraform-state \
    --versioning-configuration Status=Enabled

# 阿里云 - 创建OSS Bucket
aliyun oss mb oss://my-terraform-state --region cn-hangzhou
```

---

## 四、网络模块

### 4.1 AWS VPC

```hcl
# modules/network/aws_vpc.tf

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "${var.project_name}-vpc-${var.environment}"
  }
}

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.project_name}-igw-${var.environment}"
  }
}

# 公有子网
resource "aws_subnet" "public" {
  count                   = length(var.public_subnet_cidrs)
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = var.availability_zones[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.project_name}-public-${count.index + 1}"
    Type = "Public"
  }
}

# 私有子网
resource "aws_subnet" "private" {
  count             = length(var.private_subnet_cidrs)
  vpc_id            = aws_vpc.main.id
  cidr_block         = var.private_subnet_cidrs[count.index]
  availability_zone  = var.availability_zones[count.index]

  tags = {
    Name = "${var.project_name}-private-${count.index + 1}"
    Type = "Private"
  }
}

# 路由表
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = {
    Name = "${var.project_name}-public-rt"
  }
}

resource "aws_route_table_association" "public" {
  count          = length(aws_subnet.public)
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# NAT Gateway（用于私有子网访问外网）
resource "aws_eip" "nat" {
  domain = "vpc"
}

resource "aws_nat_gateway" "main" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public[0].id

  tags = {
    Name = "${var.project_name}-nat"
  }
}

resource "aws_route_table" "private" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.main.id
  }

  tags = {
    Name = "${var.project_name}-private-rt"
  }
}

resource "aws_route_table_association" "private" {
  count          = length(aws_subnet.private)
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private.id
}
```

### 4.2 阿里云 VPC

```hcl
# modules/network/aliyun_vpc.tf

resource "alicloud_vpc" "main" {
  vpc_name = "${var.project_name}-vpc-${var.environment}"
  cidr_block = var.vpc_cidr

  tags = {
    Environment = var.environment
  }
}

resource "alicloud_vswitch" "public" {
  count        = length(var.public_subnet_cidrs)
  vpc_id       = alicloud_vpc.main.id
  cidr_block   = var.public_subnet_cidrs[count.index]
  zone_id      = var.aliyun_zones[count.index]
  vswitch_name = "${var.project_name}-public-${count.index + 1}"
}

resource "alicloud_vswitch" "private" {
  count        = length(var.private_subnet_cidrs)
  vpc_id       = alicloud_vpc.main.id
  cidr_block   = var.private_subnet_cidrs[count.index]
  zone_id      = var.aliyun_zones[count.index]
  vswitch_name = "${var.project_name}-private-${count.index + 1}"
}

# NAT网关
resource "alicloud_nat_gateway" "main" {
  vpc_id      = alicloud_vpc.main.id
  specification = "Small"
  name        = "${var.project_name}-nat-${var.environment}"
}

# EIP
resource "alicloud_eip" "main" {
  bandwidth            = "100"
  internet_charge_type = "PayByTraffic"
}

resource "alicloud_eip_association" "main" {
  ip       = alicloud_eip.main.id
  instance = alicloud_nat_gateway.main.id
}

# 共享带宽包（可选）
resource "alicloud_common_bandwidth_package" "main" {
  bandwidth            = "200"
  internet_charge_type = "PayByBandwidth"
  name                 = "${var.project_name}-cbwp"
}

resource "alicloud_common_bandwidth_package_attachment" "main" {
  bandwidth_package_id = alicloud_common_bandwidth_package.main.id
  eip_id               = alicloud_eip.main.id
}
```

### 4.3 网络模块变量

```hcl
# modules/network/variables.tf

variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "vpc_cidr" {
  type = string
}

variable "public_subnet_cidrs" {
  type = list(string)
}

variable "private_subnet_cidrs" {
  type = list(string)
}

variable "availability_zones" {
  description = "AWS availability zones"
  type        = list(string)
  default     = ["ap-southeast-1a", "ap-southeast-1b"]
}

variable "aliyun_zones" {
  description = "Aliyun zones"
  type        = list(string)
  default     = ["cn-hangzhou-h", "cn-hangzhou-g"]
}
```

### 4.4 网络模块输出

```hcl
# modules/network/outputs.tf

# AWS outputs
output "aws_vpc_id" {
  value = aws_vpc.main.id
}

output "aws_public_subnet_ids" {
  value = aws_subnet.public[*].id
}

output "aws_private_subnet_ids" {
  value = aws_subnet.private[*].id
}

output "aws_nat_gateway_id" {
  value = aws_nat_gateway.main.id
}

# Aliyun outputs
output "aliyun_vpc_id" {
  value = alicloud_vpc.main.id
}

output "aliyun_public_vswitch_ids" {
  value = alicloud_vswitch.public[*].id
}

output "aliyun_private_vswitch_ids" {
  value = alicloud_vswitch.private[*].id
}

output "aliyun_nat_gateway_id" {
  value = alicloud_nat_gateway.main.id
}
```

---

## 五、计算资源模块

### 5.1 AWS EC2

```hcl
# modules/compute/aws_ec2.tf

resource "aws_security_group" "ec2" {
  name        = "${var.project_name}-ec2-sg-${var.environment}"
  description = "Security group for EC2 instances"
  vpc_id      = var.vpc_id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "SSH"
  }

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "HTTP"
  }

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
    description = "HTTPS"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-ec2-sg"
  }
}

resource "aws_instance" "web" {
  count         = var.instance_count
  ami           = var.ami_id
  instance_type = var.instance_type
  subnet_id     = var.public_subnet_ids[count.index % length(var.public_subnet_ids)]

  vpc_security_group_ids = [aws_security_group.ec2.id]
  
  user_data = file("${path.module}/scripts/init.sh")

  root_block_device {
    volume_size = var.root_volume_size
    volume_type = "gp3"
  }

  tags = {
    Name = "${var.project_name}-ec2-${count.index + 1}"
    Role = "WebServer"
  }
}

# 弹性IP
resource "aws_eip" "web" {
  count  = var.instance_count
  instance = aws_instance.web[count.index].id
  domain = "vpc"

  tags = {
    Name = "${var.project_name}-eip-${count.index + 1}"
  }
}

# 自动伸缩组
resource "aws_launch_template" "web" {
  name_prefix   = "${var.project_name}-web"
  image_id      = var.ami_id
  instance_type = var.instance_type

  vpc_security_group_ids = [aws_security_group.ec2.id]

  user_data = base64encode(file("${path.module}/scripts/init.sh"))

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                  = "required"
    http_put_response_hop_limit = 1
  }
}

resource "aws_autoscaling_group" "web" {
  name                = "${var.project_name}-asg-web"
  vpc_zone_identifier = var.private_subnet_ids
  desired_capacity     = 2
  min_size             = 1
  max_size             = 4

  launch_template {
    id      = aws_launch_template.web.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "${var.project_name}-asg-web"
    propagate_at_launch = true
  }
}

resource "aws_autoscaling_policy" "scale_up" {
  name                   = "${var.project_name}-scale-up"
  scaling_adjustment      = 1
  adjustment_type         = "ChangeInCapacity"
  cooldown               = 300
  autoscaling_group_name = aws_autoscaling_group.web.name
}

resource "aws_autoscaling_policy" "scale_down" {
  name                   = "${var.project_name}-scale-down"
  scaling_adjustment      = -1
  adjustment_type         = "ChangeInCapacity"
  cooldown               = 300
  autoscaling_group_name = aws_autoscaling_group.web.name
}

resource "aws_cloudwatch_metric_alarm" "cpu_high" {
  alarm_name          = "${var.project_name}-cpu-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = "120"
  statistic           = "Average"
  threshold           = "70"
  alarm_description   = "CPU utilization high"
  
  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.web.name
  }

  alarm_actions = [aws_autoscaling_policy.scale_up.arn]
}
```

### 5.2 阿里云 ECS

```hcl
# modules/compute/aliyun_ecs.tf

resource "alicloud_security_group" "ecs" {
  name        = "${var.project_name}-ecs-sg-${var.environment}"
  description = "Security group for ECS instances"
  vpc_id      = var.vpc_id
}

resource "alicloud_security_group_rule" "ssh" {
  type              = "ingress"
  ip_protocol       = "tcp"
  nic_type          = "intranet"
  policy            = "accept"
  port_range        = "22/22"
  priority          = 1
  security_group_id = alicloud_security_group.ecs.id
  cidr_ip           = "0.0.0.0/0"
}

resource "alicloud_security_group_rule" "http" {
  type              = "ingress"
  ip_protocol       = "tcp"
  nic_type          = "intranet"
  policy            = "accept"
  port_range        = "80/80"
  priority          = 1
  security_group_id = alicloud_security_group.ecs.id
  cidr_ip           = "0.0.0.0/0"
}

resource "alicloud_security_group_rule" "https" {
  type              = "ingress"
  ip_protocol       = "tcp"
  nic_type          = "intranet"
  policy            = "accept"
  port_range        = "443/443"
  priority          = 1
  security_group_id = alicloud_security_group.ecs.id
  cidr_ip           = "0.0.0.0/0"
}

resource "alicloud_instance" "web" {
  count                = var.instance_count
  image_id             = var.aliyun_image_id
  instance_type        = var.aliyun_instance_type
  vswitch_id           = var.public_vswitch_ids[count.index % length(var.public_vswitch_ids)]
  security_groups      = [alicloud_security_group.ecs.id]
  instance_name        = "${var.project_name}-ecs-${count.index + 1}"
  internet_max_bandwidth_in = 50
  internet_max_bandwidth_out = 50
  
  system_disk {
    category = "cloud_essd"
    size     = 40
  }

  user_data = base64encode(file("${path.module}/scripts/init.sh"))
}

# 弹性伸缩组
resource "alicloud_ess_scaling_group" "web" {
  min_size           = 1
  max_size           = 4
  desired_capacity   = 2
  vswitch_ids        = var.private_vswitch_ids
  multi_az_policy    = "PRIORITY"
}

resource "alicloud_ess_scaling_configuration" "web" {
  scaling_group_id  = alicloud_ess_scaling_group.web.id
  image_id          = var.aliyun_image_id
  instance_type     = var.aliyun_instance_type
  security_group_id = alicloud_security_group.ecs.id
  
  system_disk_category = "cloud_essd"
  system_disk_size     = 40
  
  internet_max_bandwidth_in  = 50
  internet_max_bandwidth_out = 50
  
  user_data = base64encode(file("${path.module}/scripts/init.sh"))
}

resource "alicloud_ess_scaling_rule" "scale_out" {
  scaling_group_id = alicloud_ess_scaling_group.web.id
  adjustment_type  = "QuantityChangeInCapacity"
  adjustment_value = 1
  cooldown         = 300
}

resource "alicloud_ess_scaling_rule" "scale_in" {
  scaling_group_id = alicloud_ess_scaling_group.web.id
  adjustment_type  = "QuantityChangeInCapacity"
  adjustment_value = -1
  cooldown         = 300
}
```

### 5.3 计算模块变量

```hcl
# modules/compute/variables.tf

variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "ami_id" {
  type    = string
  default = ""  # 填写实际AMI ID
}

variable "aliyun_image_id" {
  type    = string
  default = "aliyun_2_3_x86_64_cloud_edw_ulinux_20231220.vhd"
}

variable "instance_type" {
  type    = string
  default = "t3.medium"
}

variable "aliyun_instance_type" {
  type    = string
  default = "ecs.s6-c1m2.large"
}

variable "instance_count" {
  type    = number
  default = 2
}

variable "root_volume_size" {
  type    = number
  default = 50
}

variable "public_subnet_ids" {
  type = list(string)
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "public_vswitch_ids" {
  type = list(string)
}

variable "private_vswitch_ids" {
  type = list(string)
}
```

### 5.4 计算模块输出

```hcl
# modules/compute/outputs.tf

# AWS outputs
output "aws_ec2_public_ips" {
  value = aws_instance.web[*].public_ip
}

output "aws_ec2_private_ips" {
  value = aws_instance.web[*].private_ip
}

output "aws_security_group_id" {
  value = aws_security_group.ec2.id
}

output "aws_asg_name" {
  value = aws_autoscaling_group.web.name
}

# Aliyun outputs
output "aliyun_ecs_public_ips" {
  value = alicloud_instance.web[*].public_ip
}

output "aliyun_ecs_private_ips" {
  value = alicloud_instance.web[*].private_ip
}

output "aliyun_security_group_id" {
  value = alicloud_security_group.ecs.id
}

output "aliyun_ess_group_id" {
  value = alicloud_ess_scaling_group.web.id
}
```

---

## 六、数据库模块

### 6.1 AWS RDS

```hcl
# modules/database/aws_rds.tf

resource "aws_db_subnet_group" "main" {
  name       = "${var.project_name}-db-subnet-${var.environment}"
  subnet_ids = var.private_subnet_ids

  tags = {
    Name = "${var.project_name}-db-subnet"
  }
}

resource "aws_db_instance" "main" {
  identifier     = "${var.project_name}-db-${var.environment}"
  engine         = "mysql"
  engine_version = "8.0"
  instance_class = var.db_instance_class

  allocated_storage     = var.db_allocated_storage
  max_allocated_storage = var.db_max_allocated_storage
  storage_type          = "gp3"
  storage_encrypted     = true

  db_name  = replace(var.project_name, "-", "_")
  username = var.db_username
  password = var.db_password

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [var.security_group_id]

  backup_retention_period = var.db_backup_retention
  backup_window          = "03:00-04:00"
  maintenance_window      = "mon:04:00-mon:05:00"

  skip_final_snapshot       = var.environment != "prod"
  final_snapshot_identifier = var.environment == "prod" ? "${var.project_name}-db-final-snapshot" : null

  enabled_cloudwatch_logs_exports = ["error", "general", "slowquery"]

  tags = {
    Name = "${var.project_name}-db"
  }
}

# RDS Proxy（可选，用于连接池）
resource "aws_db_proxy" "main" {
  name                   = "${var.project_name}-db-proxy"
  engine_family          = "MYSQL"
  role_arn               = var.iam_role_arn
  vpc_security_group_ids = [var.security_group_id]
  vpc_subnet_ids         = var.private_subnet_ids

  auth {
    auth_scheme = "SECRETS"
    secret_arn  = aws_secretsmanager_secret.db.arn
    iam_auth    = "DISABLED"
  }
}

resource "aws_secretsmanager_secret" "db" {
  name = "${var.project_name}-db-credentials"
}

resource "aws_secretsmanager_secret_version" "db" {
  secret_id = aws_secretsmanager_secret.db.id
  secret_string = jsonencode({
    username = var.db_username
    password = var.db_password
    engine   = "mysql"
    host     = aws_db_instance.main.address
    port     = 3306
    dbname   = replace(var.project_name, "-", "_")
  })
}
```

### 6.2 阿里云 RDS

```hcl
# modules/database/aliyun_rds.tf

resource "alicloud_db_instance" "main" {
  engine               = "MySQL"
  engine_version       = "8.0"
  instance_type        = var.aliyun_db_instance_type
  instance_storage     = var.db_allocated_storage
  vswitch_id           = var.private_vswitch_id
  security_ips         = ["0.0.0.0/0"]
  instance_name        = "${var.project_name}-rds-${var.environment}"
  zone_id              = var.aliyun_zone_id
  
  db_instance_storage_type = "cloud_essd"
  category                = "HighAvailability"
  payment_type            = "PayAsYouGo"
  
  tags = {
    Environment = var.environment
  }
}

resource "alicloud_db_account" "main" {
  instance_id = alicloud_db_instance.main.id
  name        = var.db_username
  password    = var.db_password
  type        = "Normal"
}

resource "alicloud_db_database" "main" {
  instance_id = alicloud_db_instance.main.id
  name        = replace(var.project_name, "-", "_")
  description = "Main database"
}

resource "alicloud_db_account_privilege" "main" {
  instance_id  = alicloud_db_instance.main.id
  account_name = alicloud_db_account.main.name
  privilege    = "ReadWrite"
  db_names     = [alicloud_db_database.main.name]
}

# 备份策略
resource "alicloud_db_backup_policy" "main" {
  instance_id        = alicloud_db_instance.main.id
  backup_retention_period_on_destruction = "1"
  recovery_point_retention_window = 7
  backup_log            = "true"
  enable_backup_log     = true
  log_retention_period  = "7"
}

# 连接串
resource "alicloud_db_connection" "main" {
  instance_id = alicloud_db_instance.main.id
  connection_string_prefix = "${var.project_name}-db"
  port = "3306"
}
```

### 6.3 数据库模块变量

```hcl
# modules/database/variables.tf

variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "private_vswitch_id" {
  type = string
}

variable "security_group_id" {
  type = string
}

variable "db_instance_class" {
  type    = string
  default = "db.t3.micro"
}

variable "aliyun_db_instance_type" {
  type    = string
  default = "mysql.n2.small"
}

variable "db_allocated_storage" {
  type    = number
  default = 20
}

variable "db_max_allocated_storage" {
  type    = number
  default = 100
}

variable "db_backup_retention" {
  type    = number
  default = 7
}

variable "db_username" {
  type      = string
  sensitive = true
  default   = "admin"
}

variable "db_password" {
  type      = string
  sensitive = true
}

variable "iam_role_arn" {
  type    = string
  default = ""
}

variable "aliyun_zone_id" {
  type    = string
  default = "cn-hangzhou-h"
}
```

### 6.4 数据库模块输出

```hcl
# modules/database/outputs.tf

# AWS outputs
output "aws_rds_endpoint" {
  value     = aws_db_instance.main.endpoint
  sensitive = true
}

output "aws_rds_port" {
  value = aws_db_instance.main.port
}

output "aws_rds_arn" {
  value = aws_db_instance.main.arn
}

output "aws_db_proxy_endpoint" {
  value = aws_db_proxy.main.endpoint
}

# Aliyun outputs
output "aliyun_rds_connection_string" {
  value     = alicloud_db_connection.main.connection_string
  sensitive = true
}

output "aliyun_rds_port" {
  value = alicloud_db_connection.main.port
}

output "aliyun_rds_instance_id" {
  value = alicloud_db_instance.main.id
}
```

---

## 七、存储模块

### 7.1 AWS S3

```hcl
# modules/storage/aws_s3.tf

resource "aws_s3_bucket" "main" {
  bucket = "${var.project_name}-${var.environment}"

  tags = {
    Environment = var.environment
  }
}

resource "aws_s3_bucket_versioning" "main" {
  bucket = aws_s3_bucket.main.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "main" {
  bucket = aws_s3_bucket.main.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "main" {
  bucket = aws_s3_bucket.main.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "main" {
  bucket = aws_s3_bucket.main.id

  rule {
    id     = "archive-old-versions"
    status = "Enabled"

    noncurrent_version_transition {
      noncurrent_days = 30
      storage_class   = "GLACIER"
    }

    noncurrent_version_expiration {
      noncurrent_days = 90
    }
  }
}

# 静态网站托管
resource "aws_s3_bucket_website_configuration" "static" {
  count  = var.enable_static_website ? 1 : 0
  bucket = aws_s3_bucket.main.id

  index_document {
    suffix = "index.html"
  }

  error_document {
    key = "error.html"
  }
}

resource "aws_s3_bucket_policy" "main" {
  bucket = aws_s3_bucket.main.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "HTTPSOnly"
        Effect    = "Deny"
        Principal = "*"
        Action    = "s3:*"
        Resource = [
          aws_s3_bucket.main.arn,
          "${aws_s3_bucket.main.arn}/*"
        ]
        Condition = {
          Bool = {
            "aws:SecureTransport" = "false"
          }
        }
      }
    ]
  })
}
```

### 7.2 阿里云 OSS

```hcl
# modules/storage/aliyun_oss.tf

resource "alicloud_oss_bucket" "main" {
  bucket = "${var.project_name}-${var.environment}"

  storage_class = "Standard"
  versioning    = "Enabled"

  acl = "private"

  tags = {
    Environment = var.environment
  }
}

resource "alicloud_oss_bucket_lifecycle" "main" {
  bucket = alicloud_oss_bucket.main.id

  rule {
    id            = "archive-rule"
    prefix        = ""
    enabled       = true
    expiration_days = 365
  }
}

resource "alicloud_oss_bucket_policy" "main" {
  bucket = alicloud_oss_bucket.main.id

  policy = jsonencode({
    Version = "1"
    Statement = [
      {
        Action = ["oss:GetObject"]
        Effect = "Allow"
        Principal = "*"
        Resource = [
          "${alicloud_oss_bucket.main.arn}/*"
        ]
        Condition = {
          Bool = {
            "acs:SecureTransport" = ["true"]
          }
        }
      }
    ]
  })
}

# 静态网站托管
resource "alicloud_oss_bucket_website" "main" {
  bucket = alicloud_oss_bucket.main.id

  index_document {
    suffix = "index.html"
  }

  error_document {
    key = "error.html"
  }
}
```

### 7.3 存储模块变量

```hcl
# modules/storage/variables.tf

variable "project_name" {
  type = string
}

variable "environment" {
  type = string
}

variable "enable_static_website" {
  type    = bool
  default = false
}
```

### 7.4 存储模块输出

```hcl
# modules/storage/outputs.tf

# AWS outputs
output "aws_s3_bucket_name" {
  value = aws_s3_bucket.main.id
}

output "aws_s3_bucket_arn" {
  value = aws_s3_bucket.main.arn
}

output "aws_s3_bucket_website_url" {
  value = aws_s3_bucket.main.website_endpoint
}

# Aliyun outputs
output "aliyun_oss_bucket_name" {
  value = alicloud_oss_bucket.main.id
}

output "aliyun_oss_bucket_extranet_endpoint" {
  value = alicloud_oss_bucket.main.extranet_endpoint
}

output "aliyun_oss_bucket_intranet_endpoint" {
  value = alicloud_oss_bucket.main.intranet_endpoint
}
```

---

## 八、主配置示例

### 8.1 AWS 主配置

```hcl
# environments/prod/aws-main.tf

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    bucket         = "my-terraform-state"
    key            = "prod/aws/terraform.tfstate"
    region         = "ap-southeast-1"
    encrypt        = true
    dynamodb_table = "terraform-locks"
  }
}

provider "aws" {
  region = "ap-southeast-1"

  default_tags {
    tags = {
      Environment = "prod"
      ManagedBy   = "Terraform"
      Project     = "my-app"
    }
  }
}

variable "db_password" {
  type      = string
  sensitive = true
}

# 网络模块
module "network" {
  source = "../../modules/network"

  project_name = "my-app"
  environment = "prod"
  vpc_cidr    = "10.0.0.0/16"

  public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24"]
  private_subnet_cidrs = ["10.0.10.0/24", "10.0.20.0/24"]

  availability_zones = ["ap-southeast-1a", "ap-southeast-1b"]
}

# 计算模块
module "compute" {
  source = "../../modules/compute"

  project_name = "my-app"
  environment  = "prod"
  vpc_id       = module.network.aws_vpc_id

  ami_id          = "ami-0c1234567890abcdef0"  # 替换为实际AMI ID
  instance_type   = "t3.medium"
  instance_count  = 2
  root_volume_size = 50

  public_subnet_ids  = module.network.aws_public_subnet_ids
  private_subnet_ids = module.network.aws_private_subnet_ids
}

# 数据库模块
module "database" {
  source = "../../modules/database"

  project_name = "my-app"
  environment  = "prod"

  private_subnet_ids   = module.network.aws_private_subnet_ids
  security_group_id    = module.compute.aws_security_group_id

  db_instance_class    = "db.t3.medium"
  db_allocated_storage = 50
  db_max_allocated_storage = 200
  db_backup_retention  = 7
  db_username          = "admin"
  db_password           = var.db_password
}

# 存储模块
module "storage" {
  source = "../../modules/storage"

  project_name = "my-app"
  environment  = "prod"
}
```

### 8.2 阿里云主配置

```hcl
# environments/prod/aliyun-main.tf

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    alicloud = {
      source  = "aliyun/alicloud"
      version = "~> 1.200"
    }
  }

  backend "oss" {
    bucket               = "my-terraform-state"
    key                  = "prod/aliyun/terraform.tfstate"
    region               = "cn-hangzhou"
    encrypt              = true
    tablestore_endpoint   = "https://terraform-lock.cn-hangzhou.ots.aliyuncs.com"
    tablestore_table      = "terraform_locks"
  }
}

provider "alicloud" {
  region = "cn-hangzhou"
}

variable "db_password" {
  type      = string
  sensitive = true
}

# 网络模块
module "network" {
  source = "../../modules/network"

  project_name = "my-app"
  environment = "prod"
  vpc_cidr    = "10.0.0.0/16"

  public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24"]
  private_subnet_cidrs = ["10.0.10.0/24", "10.0.20.0/24"]

  aliyun_zones = ["cn-hangzhou-h", "cn-hangzhou-g"]
}

# 计算模块
module "compute" {
  source = "../../modules/compute"

  project_name = "my-app"
  environment  = "prod"
  vpc_id       = module.network.aliyun_vpc_id

  aliyun_image_id      = "aliyun_2_3_x86_64_cloud_edw_ulinux_20231220.vhd"
  aliyun_instance_type = "ecs.s6-c1m2.large"
  instance_count       = 2

  public_vswitch_ids  = module.network.aliyun_public_vswitch_ids
  private_vswitch_ids = module.network.aliyun_private_vswitch_ids
}

# 数据库模块
module "database" {
  source = "../../modules/database"

  project_name = "my-app"
  environment  = "prod"

  private_vswitch_id = module.network.aliyun_private_vswitch_ids[0]
  security_group_id  = module.compute.aliyun_security_group_id

  aliyun_db_instance_type = "mysql.n2.small"
  db_allocated_storage   = 50
  db_username             = "admin"
  db_password             = var.db_password
  aliyun_zone_id          = "cn-hangzhou-h"
}

# 存储模块
module "storage" {
  source = "../../modules/storage"

  project_name = "my-app"
  environment  = "prod"
}
```

---

## 九、CI/CD 集成

### 9.1 GitHub Actions - AWS

```yaml
# .github/workflows/terraform-aws.yml

name: Terraform AWS

on:
  push:
    branches:
      - main
    paths:
      - 'terraform/**'
      - '.github/workflows/terraform-aws.yml'
  pull_request:
    paths:
      - 'terraform/**'

env:
  AWS_REGION: ap-southeast-1
  TF_VAR_environment: prod

jobs:
  terraform:
    name: Terraform
    runs-on: ubuntu-latest
    permissions:
      id-token: write
      contents: read

    steps:
      - name: Checkout
        uses: actions/checkout@v4

      - name: Configure AWS credentials
        uses: aws-actions/configure-aws-credentials@v4
        with:
          role-to-assume: arn:aws:iam::123456789012:role/github-actions-role
          aws-region: ${{ env.AWS_REGION }}

      - name: Setup Terraform
        uses: hashicorp/setup-terraform@v3
        with:
          terraform_version: 1.6.0

      - name: Terraform Init
        working-directory: terraform/environments/prod
        run: terraform init

      - name: Terraform Format
        working-directory: terraform/environments/prod
        run: terraform fmt -check

      - name: Terraform Validate
        working-directory: terraform/environments/prod
        run: terraform validate

      - name: Terraform Plan
        working-directory: terraform/environments/prod
        run: terraform plan -no-color
        env:
          TF_VAR_db_password: ${{ secrets.AWS_DB_PASSWORD }}

      - name: Terraform Apply
        if: github.ref == 'refs/heads/main' && github.event_name == 'push'
        working-directory: terraform/environments/prod
        run: terraform apply -auto-approve
        env:
          TF_VAR_db_password: ${{ secrets.AWS_DB_PASSWORD }}
```

### 9.2 GitHub Actions - 阿里云

```yaml
# .github/workflows/terraform-aliyun.yml

name: Terraform Aliyun

on:
  push:
    branches:
      - main
    paths:
      - 'terraform/**'
      - '.github/workflows/terraform-aliyun.yml'
  pull_request:
    paths:
      - 'terraform/**'

env:
  ALICLOUD_REGION: cn-hangzhou
  TF_VAR_environment: prod

jobs:
  terraform:
    name: Terraform
    runs-on: ubuntu-latest

    steps:
      - name: Checkout
        uses: actions/checkout@v4

      - name: Setup Terraform
        uses: hashicorp/setup-terraform@v3
        with:
          terraform_version: 1.6.0

      - name: Configure Aliyun Credentials
        run: |
          cat > provider.tf << EOF
          provider "alicloud" {
            region = "${{ env.ALICLOUD_REGION }}"
            access_key = "${{ secrets.ALIYUN_ACCESS_KEY }}"
            secret_key = "${{ secrets.ALIYUN_SECRET_KEY }}"
          }
          EOF

      - name: Terraform Init
        working-directory: terraform/environments/prod
        run: terraform init

      - name: Terraform Format
        working-directory: terraform/environments/prod
        run: terraform fmt -check

      - name: Terraform Validate
        working-directory: terraform/environments/prod
        run: terraform validate

      - name: Terraform Plan
        working-directory: terraform/environments/prod
        run: terraform plan -no-color
        env:
          TF_VAR_db_password: ${{ secrets.ALIYUN_DB_PASSWORD }}

      - name: Terraform Apply
        if: github.ref == 'refs/heads/main' && github.event_name == 'push'
        working-directory: terraform/environments/prod
        run: terraform apply -auto-approve
        env:
          TF_VAR_db_password: ${{ secrets.ALIYUN_DB_PASSWORD }}
```

### 9.3 阿里云RAM角色配置

```bash
# 1. 创建RAM角色（阿里云）
aliyun ram CreateRole --RoleName github-actions --AssumeRolePolicyDocument '{
  "Statement": [
    {
      "Action": "sts:AssumeRole",
      "Effect": "Allow",
      "Principal": {
        "Service": [
          "github-actions@github.com"
        ]
      }
    }
  ],
  "Version": "1"
}'

# 2. 创建权限策略
aliyun ram CreatePolicy --PolicyName TerraformGitHubActions \
  --PolicyDocument '{
  "Version": "1",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "vpc:*",
        "ecs:*",
        "rds:*",
        "oss:*",
        "slb:*",
        "nat:*",
        "vswitch:*"
      ],
      "Resource": "*"
    }
  ]
}'

# 3. 绑定权限
aliyun ram AttachPolicyByName \
  --PolicyName TerraformGitHubActions \
  --PolicyType Custom \
  --EntityName github-actions

# 4. 获取角色ARN
aliyun ram GetRole --RoleName github-actions
```

---

## 十、最佳实践

### 10.1 敏感信息管理

```bash
# 使用环境变量
export TF_VAR_db_password="your-password"

# 使用 AWS Secrets Manager
data "aws_secretsmanager_secret_version" "db" {
  secret_id = "prod/db-password"
}

# 使用阿里云 RAM
data "alicloud_config" "current" {}

# 获取 RAM 用户的 AccessKey（通过环境变量注入）
# ALIYUN_ACCESS_KEY
# ALIYUN_SECRET_KEY
```

### 10.2 远程状态锁定

```hcl
# AWS DynamoDB 锁
terraform {
  backend "s3" {
    # ... 其他配置 ...
    dynamodb_table = "terraform-locks"
  }
}

# 阿里云 TableStore 锁
terraform {
  backend "oss" {
    # ... 其他配置 ...
    tablestore_endpoint = "https://terraform-lock.cn-hangzhou.ots.aliyuncs.com"
    tablestore_table     = "terraform_locks"
  }
}
```

### 10.3 导入现有资源

```bash
# AWS 导入
terraform import aws_instance.existing i-1234567890abcdef0

# 阿里云导入
terraform import alicloud_instance.existing i-uf6j4******1
```

### 10.4 资源销毁保护

```hcl
# 保护重要资源不被意外删除
resource "aws_db_instance" "protected" {
  # 使用 lifecycle 阻止删除
  lifecycle {
    prevent_destroy = true
  }
}

# 或使用删除保护
resource "alicloud_db_instance" "protected" {
  deletion_protection = "True"
}
```

### 10.5 输出敏感信息

```hcl
output "db_password" {
  value     = var.db_password
  sensitive = true  # 敏感输出，不会显示在 terraform output 中
}
```

---

## 十一、常用命令

```bash
# 初始化
terraform init

# 格式化
terraform fmt -recursive

# 验证配置
terraform validate

# 查看计划
terraform plan -out=tfplan

# 应用更改
terraform apply tfplan

# 销毁资源
terraform destroy

# 导入资源
terraform import <resource> <id>

# 查看状态
terraform show

# 列出资源
terraform state list

# 输出变量
terraform output
terraform output <output_name>

# 刷新远程状态
terraform refresh

# 工作区
terraform workspace list
terraform workspace new dev
terraform workspace select dev

# 图形化展示
terraform graph | dot -Tsvg > graph.svg
```

---

## 十二、环境变量参考

| 变量名 | AWS | 阿里云 |
|--------|-----|--------|
| Access Key | `AWS_ACCESS_KEY_ID` | `ALIYUN_ACCESS_KEY` |
| Secret Key | `AWS_SECRET_ACCESS_KEY` | `ALIYUN_SECRET_KEY` |
| Region | `AWS_REGION` | `ALICLOUD_REGION` |
| Profile | `AWS_PROFILE` | - |
| Session Token | `AWS_SESSION_TOKEN` | - |

---

## 更新日志

- **v2.0** (2024-08): 完善 AWS 和阿里云双平台支持，增加 CI/CD 集成示例
- **v1.0** (2023-01): 初始版本，基于阿里云部署方案

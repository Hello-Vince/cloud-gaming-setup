terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  required_version = ">= 1.2.0"
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "cloud-gaming"
      Environment = "personal"
    }
  }
}

# VPC Configuration
resource "aws_vpc" "gaming_vpc" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "gaming-vpc"
  }
}

# Internet Gateway
resource "aws_internet_gateway" "gaming_igw" {
  vpc_id = aws_vpc.gaming_vpc.id

  tags = {
    Name = "gaming-igw"
  }
}

# Public Subnet
resource "aws_subnet" "gaming_public_subnet" {
  vpc_id                  = aws_vpc.gaming_vpc.id
  cidr_block              = var.public_subnet_cidr
  availability_zone       = var.availability_zone
  map_public_ip_on_launch = true

  tags = {
    Name = "gaming-public-subnet"
  }
}

# Route Table
resource "aws_route_table" "gaming_public_rt" {
  vpc_id = aws_vpc.gaming_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.gaming_igw.id
  }

  tags = {
    Name = "gaming-public-rt"
  }
}

# Route Table Association
resource "aws_route_table_association" "gaming_public_rta" {
  subnet_id      = aws_subnet.gaming_public_subnet.id
  route_table_id = aws_route_table.gaming_public_rt.id
}

# Security Group for Gaming Instance
resource "aws_security_group" "gaming_sg" {
  name_prefix = "gaming-sg-"
  vpc_id      = aws_vpc.gaming_vpc.id

  # SSH access
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_ssh_cidr]
  }

  # Parsec gaming (TCP/UDP)
  ingress {
    from_port   = 8000
    to_port     = 8000
    protocol    = "tcp"
    cidr_blocks = [var.allowed_gaming_cidr]
  }

  ingress {
    from_port   = 8000
    to_port     = 8000
    protocol    = "udp"
    cidr_blocks = [var.allowed_gaming_cidr]
  }

  # Steam Remote Play
  ingress {
    from_port   = 27031
    to_port     = 27036
    protocol    = "tcp"
    cidr_blocks = [var.allowed_gaming_cidr]
  }

  ingress {
    from_port   = 27031
    to_port     = 27036
    protocol    = "udp"
    cidr_blocks = [var.allowed_gaming_cidr]
  }

  # HTTP for updates/downloads
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # HTTPS for updates/downloads
  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Allow all outbound traffic
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "gaming-sg"
  }
}

# IAM Role for EC2
resource "aws_iam_role" "gaming_instance_role" {
  name = "gaming-instance-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })
}

# IAM Policy for GPU access and basic operations
resource "aws_iam_role_policy" "gaming_instance_policy" {
  name = "gaming-instance-policy"
  role = aws_iam_role.gaming_instance_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ec2:DescribeInstances",
          "ec2:DescribeTags",
          "cloudwatch:PutMetricData",
          "cloudwatch:GetMetricData",
          "cloudwatch:ListMetrics"
        ]
        Resource = "*"
      }
    ]
  })
}

# IAM Instance Profile
resource "aws_iam_instance_profile" "gaming_instance_profile" {
  name = "gaming-instance-profile"
  role = aws_iam_role.gaming_instance_role.name
}

# Spot Instance Request (when enabled)
resource "aws_spot_instance_request" "gaming_spot_instance" {
  count = var.use_spot_instances ? 1 : 0

  ami                    = var.gaming_ami_id
  instance_type          = var.instance_type
  key_name               = var.key_pair_name
  vpc_security_group_ids = [aws_security_group.gaming_sg.id]
  subnet_id              = aws_subnet.gaming_public_subnet.id
  iam_instance_profile   = aws_iam_instance_profile.gaming_instance_profile.name

  spot_price             = var.spot_price_max != "" ? var.spot_price_max : null
  wait_for_fulfillment   = true
  spot_type              = "persistent"

  timeouts {
    create = "${var.spot_timeout_duration}m"
    delete = "10m"
  }

  root_block_device {
    volume_size = var.root_volume_size
    volume_type = "gp3"
    encrypted   = true
  }

  user_data = filebase64("${path.module}/user-data.sh")

  tags = {
    Name = "gaming-spot-instance"
  }

  lifecycle {
    ignore_changes = [
      ami,  # Allow AMI updates without Terraform changes
    ]
  }
}

# On-Demand Instance (when spot is disabled)
resource "aws_instance" "gaming_instance" {
  count = var.use_spot_instances ? 0 : 1

  ami                    = var.gaming_ami_id
  instance_type          = var.instance_type
  key_name               = var.key_pair_name
  vpc_security_group_ids = [aws_security_group.gaming_sg.id]
  subnet_id              = aws_subnet.gaming_public_subnet.id
  iam_instance_profile   = aws_iam_instance_profile.gaming_instance_profile.name

  root_block_device {
    volume_size = var.root_volume_size
    volume_type = "gp3"
    encrypted   = true
  }

  user_data = filebase64("${path.module}/user-data.sh")

  tags = {
    Name = "gaming-instance"
  }

  lifecycle {
    ignore_changes = [
      ami,  # Allow AMI updates without Terraform changes
    ]
  }
}

# Locals for instance reference (works with both spot and on-demand)
locals {
  instance_id = var.use_spot_instances ? aws_spot_instance_request.gaming_spot_instance[0].spot_instance_id : aws_instance.gaming_instance[0].id
}

# Persistent EBS volume for games and data
resource "aws_ebs_volume" "gaming_data" {
  availability_zone = var.availability_zone
  size              = var.games_volume_size
  type              = "gp3"
  encrypted         = true

  tags = {
    Name = "gaming-data-volume"
  }
}

# Attach persistent volume to instance
resource "aws_volume_attachment" "gaming_data_attachment" {
  device_name = "/dev/sdf"
  volume_id   = aws_ebs_volume.gaming_data.id
  instance_id = local.instance_id
}

# Elastic IP for consistent public IP
resource "aws_eip" "gaming_eip" {
  instance = local.instance_id
  domain   = "vpc"

  tags = {
    Name = "gaming-eip"
  }
}

# CloudWatch Dashboard for Gaming Instance
resource "aws_cloudwatch_dashboard" "gaming_dashboard" {
  dashboard_name = "Gaming-Instance-Dashboard"

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/EC2", "CPUUtilization", "InstanceId", local.instance_id]
          ]
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          title   = "CPU Utilization"
          period  = 300
        }
      },
      {
        type   = "metric"
        x      = 12
        y      = 0
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/EC2", "NetworkIn", "InstanceId", local.instance_id],
            [".", "NetworkOut", ".", "."]
          ]
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          title   = "Network Traffic"
          period  = 300
        }
      },
      {
        type   = "metric"
        x      = 0
        y      = 6
        width  = 12
        height = 6

        properties = {
          metrics = [
            ["AWS/EBS", "VolumeReadBytes", "VolumeId", aws_ebs_volume.gaming_data.id],
            [".", "VolumeWriteBytes", ".", "."]
          ]
          view    = "timeSeries"
          stacked = false
          region  = var.aws_region
          title   = "EBS Volume I/O"
          period  = 300
        }
      }
    ]
  })
}

# CloudWatch Alarm for High CPU Usage
resource "aws_cloudwatch_metric_alarm" "high_cpu_alarm" {
  alarm_name          = "gaming-high-cpu-alarm"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = "300"
  statistic           = "Average"
  threshold           = "80"
  alarm_description   = "This metric monitors gaming instance CPU utilization"

  dimensions = {
    InstanceId = local.instance_id
  }

  alarm_actions = []  # Add SNS topic ARN here for notifications
}

# AWS Budget for Cost Monitoring
resource "aws_budgets_budget" "gaming_monthly_budget" {
  name         = "gaming-monthly-budget"
  budget_type  = "COST"
  limit_amount = var.monthly_budget_limit
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  cost_types {
    include_credit             = false
    include_discount           = false
    include_other_subscription = false
    include_recurring          = false
    include_refund             = false
    include_subscription       = false
    include_support            = false
    include_tax                = false
    include_upfront            = false
    use_amortized              = false
    use_blended                = false
  }

  dynamic "notification" {
    for_each = var.alert_email != "" ? [1] : []
    content {
      comparison_operator        = "GREATER_THAN"
      threshold                  = 80
      threshold_type            = "PERCENTAGE"
      notification_type         = "ACTUAL"

      subscriber_email_addresses = [var.alert_email]
    }
  }
}

# SNS Topic for Cost Alerts (optional)
resource "aws_sns_topic" "gaming_cost_alerts" {
  name = "gaming-cost-alerts"
}

resource "aws_sns_topic_subscription" "gaming_cost_email" {
  topic_arn = aws_sns_topic.gaming_cost_alerts.arn
  protocol  = "email"
  endpoint  = var.alert_email != "" ? var.alert_email : null

  count = var.alert_email != "" ? 1 : 0
}

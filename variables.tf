variable "aws_region" {
  description = "AWS region to deploy resources"
  type        = string
  default     = "us-east-1"
}

variable "vpc_cidr" {
  description = "CIDR block for VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnet_cidr" {
  description = "CIDR block for public subnet"
  type        = string
  default     = "10.0.1.0/24"
}

variable "availability_zone" {
  description = "Availability zone for resources"
  type        = string
  default     = "us-east-1a"
}

variable "allowed_ssh_cidr" {
  description = "CIDR blocks allowed for SSH access"
  type        = string
  default     = "0.0.0.0/0"  # Change this to your IP for better security
}

variable "allowed_gaming_cidr" {
  description = "CIDR blocks allowed for gaming access"
  type        = string
  default     = "0.0.0.0/0"  # Change this to your IP for better security
}

variable "gaming_ami_id" {
  description = "AMI ID for gaming instance (Ubuntu 22.04 with GPU support)"
  type        = string
  default     = "ami-0c7217cdde317cfec"  # Ubuntu 22.04 LTS in us-east-1
}

variable "instance_type" {
  description = "EC2 instance type with GPU"
  type        = string
  default     = "g4dn.xlarge"  # NVIDIA T4 GPU instance
  # Other options:
  # g4dn.2xlarge - Better performance
  # g4dn.4xlarge - Even better performance
  # p3.2xlarge - V100 GPU (more expensive)
  # p3dn.24xlarge - 8x V100 GPUs (very expensive)
}

variable "key_pair_name" {
  description = "Name of the SSH key pair"
  type        = string
  default     = "gaming-keypair"
}

variable "root_volume_size" {
  description = "Size of root volume in GB"
  type        = number
  default     = 100
}

variable "games_volume_size" {
  description = "Size of persistent games volume in GB"
  type        = number
  default     = 500
}

variable "gaming_user" {
  description = "Username for gaming user"
  type        = string
  default     = "gamer"
}

variable "use_spot_instances" {
  description = "Use Spot Instances for cost savings (true) or On-Demand (false)"
  type        = bool
  default     = true  # Enable spot instances by default for cost savings
}

variable "spot_price_max" {
  description = "Maximum spot price bid (leave empty for default)"
  type        = string
  default     = ""  # Empty means use AWS default pricing
}

variable "spot_timeout_duration" {
  description = "Spot instance timeout duration in minutes"
  type        = string
  default     = "60"  # 1 hour timeout
}

variable "alert_email" {
  description = "Email address for cost alerts (leave empty to disable)"
  type        = string
  default     = ""  # Leave empty if you don't want email alerts
}

variable "monthly_budget_limit" {
  description = "Monthly budget limit in USD for cost alerts"
  type        = string
  default     = "100"  # $100 monthly budget
}

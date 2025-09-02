# Cloud Gaming Setup on AWS

A personal cloud gaming setup using AWS EC2 with GPU support, Terraform infrastructure management, and streaming capabilities.

## 🚀 Features

- **GPU-Powered Gaming**: NVIDIA GPU instances (G4dn, P3, etc.)
- **Flexible Game Installation**: Steam, Lutris, and Wine support
- **Remote Streaming**: Parsec integration for low-latency gaming
- **Infrastructure as Code**: Full Terraform management
- **Cost Control**: Easy start/stop scripts to control billing
- **Headless Operation**: Runs without physical display

## 📋 Prerequisites

1. **AWS Account** with appropriate permissions
2. **AWS CLI** configured (`aws configure`)
3. **Terraform** installed (v1.2.0+)
4. **SSH Key** for instance access
5. **Parsec Account** for streaming (recommended)

### Installing Prerequisites

```bash
# Install AWS CLI
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install

# Install Terraform
wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt update && sudo apt install terraform

# Configure AWS
aws configure
```

## 🛠️ Quick Start

### 1. Clone and Setup

```bash
git clone <repository-url>
cd cloud-gaming-setup
```

### 2. Configure Variables (Optional)

Edit `variables.tf` to customize:

- AWS region
- Instance type (GPU selection)
- Security settings
- Storage size

### 3. Start Gaming Server

```bash
./start-server.sh
```

This will:

- Create AWS infrastructure (VPC, EC2 instance with GPU)
- Install NVIDIA drivers and gaming software
- Configure Parsec for streaming
- Set up Steam and Lutris

### 4. Connect and Play

**Option A: Parsec (Recommended)**

1. Download Parsec from https://parsec.app/
2. Install and login
3. Add the server using the public IP from Terraform output
4. Connect and start gaming!

**Option B: Steam Remote Play**

1. Install Steam on your local machine
2. Enable Remote Play in Steam settings
3. Add the gaming instance as a non-Steam game
4. Use the instance IP for connection

### 5. Stop Server

```bash
./stop-server.sh
```

## 💾 Data Persistence

**Great news!** Your games and data are automatically preserved between server restarts:

- **Persistent Storage**: 500GB dedicated EBS volume for games (configurable)
- **No Reinstallation**: Games stay installed when you stop/start the server
- **Save Files**: Game saves and configurations are preserved
- **Automatic Setup**: Everything mounts automatically on server startup

## ⚙️ Configuration Options

### GPU Instance Types

Choose based on your budget and performance needs:

| Instance Type | GPU  | vCPUs | RAM  | Cost/Hour\* |
| ------------- | ---- | ----- | ---- | ----------- |
| g4dn.xlarge   | T4   | 4     | 16GB | ~$0.71      |
| g4dn.2xlarge  | T4   | 8     | 32GB | ~$1.17      |
| g4dn.4xlarge  | T4   | 16    | 64GB | ~$2.18      |
| p3.2xlarge    | V100 | 8     | 61GB | ~$3.06      |

\*Approximate us-east-1 pricing, varies by region

### Customizing Instance

Edit `variables.tf`:

```hcl
variable "instance_type" {
  default = "g4dn.xlarge"  # Change for different performance/cost
}

variable "games_volume_size" {
  default = 500  # Increase for more game storage
}

variable "allowed_ssh_cidr" {
  default = "YOUR_IP/32"  # Lock down SSH access
}
```

## 🎮 Gaming Setup

### First Time Setup

After connecting via SSH or Parsec:

```bash
# Switch to gaming user
sudo su - gamer

# Start gaming environment
sudo systemctl start gaming

# Launch Steam
steam &

# Or use Lutris for other launchers
lutris &
```

### Installing Games

1. **Steam Games**: Use Steam client normally
2. **Epic Games/Origin**: Use Lutris
3. **Windows Games**: Wine/Proton integration
4. **Native Linux Games**: Direct installation

**All games and data will be saved to the persistent volume and preserved between sessions!**

### Performance Optimization

```bash
# Enable GameMode for better performance
gamemoded -t

# Use MangoHud for performance monitoring
mangohud steam

# Configure NVIDIA settings
nvidia-settings
```

## 💰 Cost Management

### Estimated Monthly Costs

Based on 20 hours/week usage:

| Instance Type | Weekly Cost | Monthly Cost |
| ------------- | ----------- | ------------ |
| g4dn.xlarge   | ~$14.20     | ~$60.80      |
| g4dn.2xlarge  | ~$23.40     | ~$100.40     |
| g4dn.4xlarge  | ~$43.60     | ~$187.20     |

### Cost Saving Tips

1. **Use spot instances** for significant savings (up to 70% off)
2. **Stop when not gaming** - use the stop script
3. **Choose appropriate instance size** for your games
4. **Set up billing alerts** in AWS Console

## 🔒 Security

### Network Security

- SSH access restricted to your IP (configure in variables.tf)
- Gaming ports (Parsec, Steam) accessible
- All outbound traffic allowed for game downloads

### Best Practices

1. **Use strong passwords** for the gaming user
2. **Regularly update** the instance
3. **Monitor AWS costs** and usage
4. **Backup important game saves** locally

## 📊 Monitoring

### AWS Console

- EC2 instance metrics (CPU, Memory, Network)
- CloudWatch logs
- Cost and billing dashboard

### Instance Monitoring

```bash
# System resources
htop
nvidia-smi

# Gaming service status
sudo systemctl status gaming

# Network connectivity
ping -c 4 8.8.8.8
```

## 🛠️ Troubleshooting

### Connection Issues

```bash
# Check instance status
aws ec2 describe-instances --instance-ids $(terraform output instance_id)

# View logs
ssh ubuntu@INSTANCE_IP "tail -f /var/log/user-data.log"

# Restart gaming service
ssh ubuntu@INSTANCE_IP "sudo systemctl restart gaming"
```

### GPU Issues

```bash
# Check GPU status
ssh ubuntu@INSTANCE_IP "nvidia-smi"

# Reinstall drivers if needed
ssh ubuntu@INSTANCE_IP "sudo ubuntu-drivers autoinstall"
```

### Performance Issues

1. Check network latency to AWS region
2. Verify GPU utilization with `nvidia-smi`
3. Monitor CPU/memory usage
4. Consider upgrading instance type

## 🔧 Advanced Configuration

### Using Spot Instances

Spot Instances can save you up to 90% on costs:

```hcl
# In main.tf, change aws_instance to aws_spot_instance_request
resource "aws_spot_instance_request" "gaming_instance" {
  ami                    = var.gaming_ami_id
  instance_type          = var.instance_type
  spot_price             = "0.30"  # Max bid price
  wait_for_fulfillment   = true

  # ... rest of configuration
}
```

### Custom GPU Drivers

For specific GPU requirements:

```bash
# In user-data.sh, customize NVIDIA driver installation
# Choose specific driver version
ubuntu-drivers install nvidia:470-server
```

### Multiple Gaming Users

Set up multiple gaming accounts:

```bash
# Create additional users
sudo useradd -m -s /bin/bash gamer2
sudo usermod -aG sudo,audio,video gamer2
```

## 📄 License

This project is open source. Feel free to use and modify as needed.

---

**Happy Gaming! 🎮**

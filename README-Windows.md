# 🚀 **Cloud Gaming Setup Guide - Windows**

A personal cloud gaming setup using AWS EC2 with GPU support, Terraform infrastructure management, and streaming capabilities.

## **📋 Windows Requirements**

### **Minimum System Requirements**

- ✅ Windows 10/11 (64-bit)
- ✅ 8GB RAM (16GB recommended)
- ✅ 10GB free disk space
- ✅ Internet connection (25+ Mbps recommended for gaming)

### **Required Software**

- ✅ PowerShell (pre-installed on Windows 10+)
- ✅ Windows Terminal (recommended)
- ✅ SSH Client (built-in or PuTTY)

---

## **⚡ Quick Start (5 minutes)**

### **Step 1: Install Prerequisites**

#### **Install AWS CLI v2**

```powershell
# Download AWS CLI MSI installer
# Visit: https://awscli.amazonaws.com/AWSCLIV2.msi
# Run the installer as Administrator

# Verify installation
aws --version
```

#### **Install Terraform**

```powershell
# Download from: https://www.terraform.io/downloads
# Choose Windows 64-bit version
# Extract to: C:\terraform\

# Add to PATH environment variable:
# System Properties → Advanced → Environment Variables
# Edit "Path" → Add: C:\terraform\

# Verify installation
terraform --version
```

#### **Install Git (if not installed)**

```powershell
# Download from: https://git-scm.com/download/win
# Run installer with default options

# Verify installation
git --version
```

### **Step 2: Configure AWS**

```powershell
# Open PowerShell as Administrator
aws configure

# Enter your credentials:
# AWS Access Key ID: [Your access key]
# AWS Secret Access Key: [Your secret key]
# Default region name: us-east-1
# Default output format: json
```

### **Step 3: Clone & Setup**

```powershell
# Clone the repository
cd C:\
git clone https://github.com/yourusername/cloud-gaming-setup.git
cd cloud-gaming-setup
```

### **Step 4: Launch Gaming Server**

```powershell
# Start the server (this may take 5-10 minutes)
.\start-server.sh

# Or run manually:
terraform init
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
```

### **Step 5: Connect & Play**

```powershell
# Get connection info
terraform output instance_public_ip
```

---

## **🎮 Gaming Client Setup**

### **Option A: Parsec (Recommended)**

#### **Download & Install**

1. **Visit**: https://parsec.app/downloads
2. **Download**: Windows version
3. **Install**: Run the installer
4. **Login**: Create account or sign in

#### **Connect to Server**

1. **Open Parsec**
2. **Click**: "Add Computer"
3. **Enter**: Public IP from Terraform output
4. **Connect**: Click to start gaming!

### **Option B: Steam Remote Play**

#### **Setup Steam**

1. **Open Steam**
2. **Go to**: Steam → Settings → Remote Play
3. **Check**: "Enable Remote Play"
4. **Add Computer**: Click "Add a Computer"
5. **Enter**: Public IP address

#### **Gaming Setup**

1. **Connect** via Steam Remote Play
2. **Install games** on the server
3. **Launch games** from your Steam library

---

## **🔧 Detailed Windows Setup**

### **PowerShell Configuration**

#### **Enable Script Execution**

```powershell
# Open PowerShell as Administrator
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser

# Verify
Get-ExecutionPolicy
```

#### **Update PowerShell (if needed)**

```powershell
# Check version
$PSVersionTable.PSVersion

# Install latest from Microsoft Store or:
# https://github.com/PowerShell/PowerShell/releases
```

### **SSH Key Setup**

#### **Generate SSH Key**

```powershell
# Open PowerShell
ssh-keygen -t rsa -b 4096 -C "gaming-server"

# Press Enter for default location
# Optional: Add passphrase for security
```

#### **SSH Client Setup**

```powershell
# Test SSH connection
ssh -i ~/.ssh/id_rsa ubuntu@YOUR_PUBLIC_IP

# Copy SSH key to server (after server is running)
ssh-copy-id -i ~/.ssh/id_rsa ubuntu@YOUR_PUBLIC_IP
```

### **Environment Variables**

#### **Set AWS Credentials**

```powershell
# Set environment variables (alternative to aws configure)
$env:AWS_ACCESS_KEY_ID = "your-access-key"
$env:AWS_SECRET_ACCESS_KEY = "your-secret-key"
$env:AWS_DEFAULT_REGION = "us-east-1"
```

#### **Terraform Variables**

```powershell
# Set Terraform variables
$env:TF_VAR_aws_region = "us-east-1"
$env:TF_VAR_use_spot_instances = "true"
```

---

## **📊 Monitoring & Management**

### **Check Server Status**

```powershell
# Run in PowerShell
.\monitor-server.sh
```

### **View Costs**

```powershell
# Check current costs
.\monitor-server.sh

# Or visit: https://console.aws.amazon.com/billing/
```

### **Stop Server**

```powershell
# Save costs when not gaming
.\stop-server.sh
```

---

## **🔧 Troubleshooting**

### **Common Windows Issues**

#### **❌ PowerShell Execution Policy**

```powershell
# Fix execution policy
Set-ExecutionPolicy -ExecutionPolicy Unrestricted -Scope CurrentUser
```

#### **❌ AWS CLI Not Found**

```powershell
# Add AWS CLI to PATH
# Check: C:\Program Files\Amazon\AWSCLIV2\
# Add to system PATH environment variable
```

#### **❌ Terraform Not Found**

```powershell
# Check PATH
echo $env:PATH

# Add Terraform to PATH
# Edit environment variables → Path → Add: C:\terraform\
```

#### **❌ Permission Denied (SSH)**

```powershell
# Fix SSH key permissions
icacls ~/.ssh/id_rsa /inheritance:r
icacls ~/.ssh/id_rsa /grant:r "$($env:USERNAME):(R)"

# Or use PuTTY:
# Convert key: puttygen ~/.ssh/id_rsa -o ~/.ssh/id_rsa.ppk
# Connect with: putty.exe -ssh ubuntu@IP -i ~/.ssh/id_rsa.ppk
```

#### **❌ Connection Timeout**

```powershell
# Check firewall
# Windows Defender Firewall → Advanced Settings
# Allow inbound SSH (port 22) if needed

# Test network
ping YOUR_PUBLIC_IP
```

### **Gaming Client Issues**

#### **❌ Parsec Connection Failed**

- **Check IP**: Ensure correct public IP
- **Firewall**: Allow Parsec through Windows Firewall
- **Server Status**: Verify server is running with `.\monitor-server.sh`

#### **❌ Steam Remote Play Issues**

- **Network**: Check internet connection stability
- **Firewall**: Allow Steam through Windows Firewall
- **Server**: Ensure Steam is running on server

---

## **⚙️ Advanced Configuration**

### **Custom Instance Types**

Edit `variables.tf`:

```hcl
# Better performance
instance_type = "g4dn.2xlarge"

# Professional GPU
instance_type = "p3.2xlarge"
```

### **Spot Instance Settings**

```hcl
# Maximize savings
use_spot_instances = true
spot_price_max = "0.30"  # Max $0.30/hour
```

### **Security Settings**

```hcl
# Restrict access to your IP
allowed_ssh_cidr = "YOUR_PUBLIC_IP/32"
alert_email = "your@email.com"
```

---

## **💰 Windows-Specific Cost Notes**

### **Local Resource Usage**

- **Minimal**: Scripts use ~50MB RAM
- **No gaming load**: Games run on cloud server
- **Network**: 25-100 Mbps gaming traffic

### **Gaming Performance**

- **Parsec**: Best performance, lowest latency
- **Steam Remote Play**: Good performance, higher latency
- **Direct Connection**: For troubleshooting only

---

## **🔄 Updates & Maintenance**

### **Update Scripts**

```powershell
# Pull latest changes
cd C:\cloud-gaming-setup
git pull origin main
```

### **Update AWS CLI**

```powershell
# Download latest MSI
# Run installer
aws --version
```

### **Update Terraform**

```powershell
# Download latest version
# Replace files in C:\terraform\
terraform --version
```

---

## **📞 Windows Support**

### **Useful Commands**

```powershell
# Check versions
aws --version
terraform --version
git --version

# List AWS resources
aws ec2 describe-instances

# Check disk space
Get-PSDrive C
```

### **Log Files**

- **PowerShell**: `$HOME\Documents\PowerShell_logs\`
- **AWS CLI**: `%USERPROFILE%\.aws\logs\`
- **Terraform**: `terraform.log` in project directory

### **Community Resources**

- **AWS Documentation**: https://docs.aws.amazon.com/
- **Terraform Windows Guide**: https://learn.hashicorp.com/terraform/getting-started/install
- **PowerShell Documentation**: https://docs.microsoft.com/powershell/

---

**🎮 Ready to game on Windows? Your cloud gaming server is optimized for Windows clients!**

**Pro tip**: Use Parsec for the best gaming experience with lowest latency! 🚀

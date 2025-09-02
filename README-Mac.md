# 🚀 **Cloud Gaming Setup Guide - macOS**

A personal cloud gaming setup using AWS EC2 with GPU support, Terraform infrastructure management, and streaming capabilities.

## **📋 macOS Requirements**

### **Minimum System Requirements**

- ✅ macOS 10.15+ (Catalina or later)
- ✅ Intel or Apple Silicon (M1/M2/M3)
- ✅ 8GB RAM (16GB recommended)
- ✅ 10GB free disk space
- ✅ Internet connection (25+ Mbps recommended for gaming)

### **Required Software**

- ✅ Terminal (pre-installed)
- ✅ Homebrew (package manager)
- ✅ SSH Client (built-in)

---

## **⚡ Quick Start (5 minutes)**

### **Step 1: Install Prerequisites**

#### **Install Homebrew**

```bash
# Open Terminal and run:
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Add Homebrew to PATH (follow the instructions shown)
echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zshrc
source ~/.zshrc

# Verify installation
brew --version
```

#### **Install AWS CLI v2**

```bash
# Install via Homebrew
brew install awscli

# Or install manually
curl "https://awscli.amazonaws.com/AWSCLIV2.pkg" -o "AWSCLIV2.pkg"
sudo installer -pkg AWSCLIV2.pkg -target /

# Verify installation
aws --version
```

#### **Install Terraform**

```bash
# Install via Homebrew (recommended)
brew tap hashicorp/tap
brew install hashicorp/tap/terraform

# Or install manually
brew install terraform

# Verify installation
terraform --version
```

#### **Install Git (if not installed)**

```bash
# Install via Homebrew
brew install git

# Verify installation
git --version
```

### **Step 2: Configure AWS**

```bash
# Configure AWS credentials
aws configure

# Enter your credentials:
# AWS Access Key ID: [Your access key]
# AWS Secret Access Key: [Your secret key]
# Default region name: us-east-1
# Default output format: json
```

### **Step 3: Clone & Setup**

```bash
# Clone the repository
cd ~
git clone https://github.com/yourusername/cloud-gaming-setup.git
cd cloud-gaming-setup
```

### **Step 4: Launch Gaming Server**

```bash
# Make scripts executable
chmod +x *.sh

# Start the server (this may take 5-10 minutes)
./start-server.sh

# Or run manually:
terraform init
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
```

### **Step 5: Connect & Play**

```bash
# Get connection info
terraform output instance_public_ip
```

---

## **🎮 Gaming Client Setup**

### **Option A: Parsec (Recommended)**

#### **Download & Install**

1. **Visit**: https://parsec.app/downloads
2. **Download**: macOS version
3. **Install**: Drag to Applications folder
4. **Login**: Create account or sign in

#### **Connect to Server**

1. **Open Parsec** from Applications
2. **Click**: "Add Computer"
3. **Enter**: Public IP from Terraform output
4. **Connect**: Click to start gaming!

### **Option B: Steam Remote Play**

#### **Setup Steam**

1. **Download Steam** from https://store.steampowered.com/about/
2. **Install** and login to Steam
3. **Go to**: Steam → Settings → Remote Play
4. **Check**: "Enable Remote Play"
5. **Add Computer**: Click "Add a Computer"
6. **Enter**: Public IP address

#### **Gaming Setup**

1. **Connect** via Steam Remote Play
2. **Install games** on the server
3. **Launch games** from your Steam library

---

## **🔧 Detailed macOS Setup**

### **Terminal Configuration**

#### **Update Shell (zsh)**

```bash
# Check current shell
echo $SHELL

# Update shell configuration
nano ~/.zshrc

# Add these lines:
export PATH="/opt/homebrew/bin:$PATH"
export PATH="/usr/local/bin:$PATH"

# Save and exit (Ctrl+X, Y, Enter)
source ~/.zshrc
```

#### **Enable Rosetta (for Intel apps on Apple Silicon)**

```bash
# If you have Apple Silicon Mac and need Intel apps
softwareupdate --install-rosetta
```

### **SSH Key Setup**

#### **Generate SSH Key**

```bash
# Generate RSA key
ssh-keygen -t rsa -b 4096 -C "gaming-server"

# Press Enter for default location (/Users/username/.ssh/id_rsa)
# Optional: Add passphrase for security
```

#### **SSH Client Setup**

```bash
# Test SSH connection
ssh -i ~/.ssh/id_rsa ubuntu@YOUR_PUBLIC_IP

# Copy SSH key to server (after server is running)
ssh-copy-id -i ~/.ssh/id_rsa ubuntu@YOUR_PUBLIC_IP
```

### **Environment Variables**

#### **Set AWS Credentials**

```bash
# Edit shell profile
nano ~/.zshrc

# Add these lines:
export AWS_ACCESS_KEY_ID="your-access-key"
export AWS_SECRET_ACCESS_KEY="your-secret-key"
export AWS_DEFAULT_REGION="us-east-1"

# Save and reload
source ~/.zshrc
```

#### **Terraform Variables**

```bash
# Set Terraform variables
export TF_VAR_aws_region="us-east-1"
export TF_VAR_use_spot_instances="true"
```

---

## **📊 Monitoring & Management**

### **Check Server Status**

```bash
# Run in Terminal
./monitor-server.sh
```

### **View Costs**

```bash
# Check current costs
./monitor-server.sh

# Or visit: https://console.aws.amazon.com/billing/
```

### **Stop Server**

```bash
# Save costs when not gaming
./stop-server.sh
```

---

## **🔧 Troubleshooting**

### **Common macOS Issues**

#### **❌ Homebrew Not Found**

```bash
# Reinstall Homebrew
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Add to PATH
echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> ~/.zshrc
source ~/.zshrc
```

#### **❌ AWS CLI Not Found**

```bash
# Check PATH
echo $PATH

# Reinstall AWS CLI
brew reinstall awscli

# Or add to PATH manually
export PATH="/opt/homebrew/bin:$PATH"
```

#### **❌ Terraform Not Found**

```bash
# Check installation
brew list terraform

# Reinstall if needed
brew reinstall hashicorp/tap/terraform

# Check PATH
which terraform
```

#### **❌ Permission Denied (SSH)**

```bash
# Fix SSH key permissions
chmod 600 ~/.ssh/id_rsa
chmod 644 ~/.ssh/id_rsa.pub

# Test connection
ssh -v -i ~/.ssh/id_rsa ubuntu@YOUR_PUBLIC_IP
```

#### **❌ Connection Timeout**

```bash
# Check network connectivity
ping YOUR_PUBLIC_IP

# Check if SSH service is running on server
ssh ubuntu@YOUR_PUBLIC_IP "systemctl status ssh"
```

### **Gaming Client Issues**

#### **❌ Parsec Connection Failed**

- **Check IP**: Ensure correct public IP
- **Firewall**: Allow Parsec through macOS Firewall (System Settings → Security & Privacy)
- **Server Status**: Verify server is running with `./monitor-server.sh`

#### **❌ Steam Remote Play Issues**

- **Network**: Check internet connection stability
- **Firewall**: Allow Steam through macOS Firewall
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

## **💰 macOS-Specific Cost Notes**

### **Local Resource Usage**

- **Minimal**: Scripts use ~30MB RAM
- **No gaming load**: Games run on cloud server
- **Network**: 25-100 Mbps gaming traffic
- **Battery**: Low power consumption for monitoring

### **Gaming Performance**

- **Parsec**: Excellent performance, very low latency
- **Steam Remote Play**: Good performance, slightly higher latency
- **Apple Silicon**: Native performance with Apple Silicon Macs

### **M1/M2/M3 Chip Optimization**

- **Native Apps**: AWS CLI and Terraform run natively
- **Gaming Clients**: Parsec and Steam optimized for Apple Silicon
- **Performance**: Generally better than Intel Macs for these workloads

---

## **🔄 Updates & Maintenance**

### **Update Scripts**

```bash
# Pull latest changes
cd ~/cloud-gaming-setup
git pull origin main
```

### **Update Homebrew**

```bash
# Update Homebrew
brew update
brew upgrade

# Update specific packages
brew upgrade awscli
brew upgrade hashicorp/tap/terraform
```

### **Update macOS**

```bash
# Check for system updates
softwareupdate -l

# Install all updates
softwareupdate -i -a
```

---

## **📞 macOS Support**

### **Useful Commands**

```bash
# Check versions
aws --version
terraform --version
git --version

# List AWS resources
aws ec2 describe-instances

# Check disk space
df -h

# System information
system_profiler SPSoftwareDataType
```

### **Log Files**

- **Terminal**: ~/Library/Logs/Terminal.log
- **AWS CLI**: ~/.aws/logs/
- **Terraform**: terraform.log in project directory
- **System Logs**: /var/log/system.log

### **macOS-Specific Features**

```bash
# Use Keychain for AWS credentials (more secure)
# Edit ~/.zshrc and add:
export AWS_ACCESS_KEY_ID=$(security find-generic-password -s "AWS_ACCESS_KEY" -w)
export AWS_SECRET_ACCESS_KEY=$(security find-generic-password -s "AWS_SECRET_KEY" -w)

# Enable Touch ID for sudo (if supported)
# Edit /etc/pam.d/sudo and add:
# auth sufficient pam_tid.so
```

### **Community Resources**

- **Homebrew Documentation**: https://docs.brew.sh/
- **AWS macOS Guide**: https://docs.aws.amazon.com/cli/latest/userguide/install-cliv2-mac.html
- **Terraform macOS Guide**: https://learn.hashicorp.com/terraform/getting-started/install
- **macOS Developer Documentation**: https://developer.apple.com/documentation/

---

## **🍺 Homebrew Package Management**

### **Essential Gaming Packages**

```bash
# Install gaming-related tools
brew install --cask steam          # Steam client
brew install --cask parsec         # Parsec client
brew install --cask discord        # Gaming communication

# Development tools
brew install --cask visual-studio-code  # Code editor
brew install --cask iterm2             # Better terminal
```

### **Troubleshooting Homebrew**

```bash
# Fix common issues
brew doctor
brew cleanup
brew autoremove

# Reset Homebrew
rm -rf /opt/homebrew
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

---

**🎮 Ready to game on macOS? Your cloud gaming server works perfectly with Apple Silicon and Intel Macs!**

**Pro tip**: macOS has excellent native support for both AWS CLI and Terraform through Homebrew! 🚀

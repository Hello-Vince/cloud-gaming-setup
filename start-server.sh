#!/bin/bash
set -e

echo "🚀 Starting Cloud Gaming Server..."

# Check if AWS CLI is configured
if ! aws sts get-caller-identity &> /dev/null; then
    echo "❌ AWS CLI is not configured. Please run 'aws configure' first."
    exit 1
fi

# Check if Terraform is installed
if ! command -v terraform &> /dev/null; then
    echo "❌ Terraform is not installed. Please install Terraform first."
    echo "Visit: https://www.terraform.io/downloads"
    exit 1
fi

# Initialize Terraform if not already initialized
if [ ! -d ".terraform" ]; then
    echo "📦 Initializing Terraform..."
    terraform init
fi

# Check for existing persistent volume
GAMES_VOLUME_ID=$(aws ec2 describe-volumes \
    --filters "Name=tag:Name,Values=gaming-data-volume" "Name=status,Values=available" \
    --query 'Volumes[0].VolumeId' \
    --output text 2>/dev/null || echo "none")

if [ "$GAMES_VOLUME_ID" != "none" ]; then
    echo "💾 Found existing games volume: $GAMES_VOLUME_ID"
    echo "   Your installed games will be preserved!"
else
    echo "💾 No existing games volume found - will create new one"
    echo "   First time setup - games will be preserved for future sessions"
fi

# Create SSH key pair if it doesn't exist
KEY_NAME=$(terraform output -raw key_pair_name 2>/dev/null || echo "gaming-keypair")
if [ ! -f "~/.ssh/${KEY_NAME}.pem" ]; then
    echo "🔑 Creating SSH key pair..."
    mkdir -p ~/.ssh
    aws ec2 create-key-pair \
        --key-name "$KEY_NAME" \
        --query 'KeyMaterial' \
        --output text > ~/.ssh/${KEY_NAME}.pem
    chmod 400 ~/.ssh/${KEY_NAME}.pem
    echo "SSH key created: ~/.ssh/${KEY_NAME}.pem"
fi

# Validate Terraform configuration
echo "✅ Validating Terraform configuration..."
terraform validate

# Plan Terraform deployment
echo "📋 Planning infrastructure deployment..."
terraform plan -out=tfplan

# Apply Terraform configuration
echo "🏗️  Deploying infrastructure..."
terraform apply tfplan

# Get instance information
echo "📊 Getting instance information..."
INSTANCE_IP=$(terraform output -raw instance_public_ip)
INSTANCE_ID=$(terraform output -raw instance_id)

echo ""
echo "🎮 Cloud Gaming Server Started Successfully!"
echo "=========================================="
echo "📍 Instance ID: $INSTANCE_ID"
echo "🌐 Public IP: $INSTANCE_IP"
echo ""
echo "🔧 Connection Information:"
echo "   SSH: ssh -i ~/.ssh/${KEY_NAME}.pem ubuntu@$INSTANCE_IP"
echo "   Gaming User: ssh -i ~/.ssh/${KEY_NAME}.pem gamer@$INSTANCE_IP"
echo ""
echo "🎯 Gaming Setup:"
echo "   1. Connect via SSH as gamer user"
echo "   2. Use Parsec app on your local machine"
echo "   3. Connect to: $INSTANCE_IP"
echo "   4. Install games via Steam or Lutris"
echo ""
echo "💾 Data Persistence:"
echo "   ✅ Games volume: $(terraform output -raw games_volume_size)GB"
echo "   ✅ Your installed games will be saved between sessions!"
echo "   ✅ No need to reinstall games when you restart the server"
echo ""
echo "💰 Current Costs:"
echo "   Instance Type: $(terraform output -json | jq -r '.instance_type.value')"
echo "   Storage: $(terraform output -raw games_volume_size)GB persistent"
echo "   Instance Mode: $([ "$(terraform output -json | jq -r '.use_spot_instances.value')" = "true" ] && echo "Spot Instance 💰" || echo "On-Demand 💸")"
echo "   Check AWS Console for real-time costs"
echo ""
echo "💡 Spot Instance Tips:"
echo "   - Spot instances save 60-90% on costs"
echo "   - Occasional interruptions (5-10% chance)"
echo "   - Automatic fallback to On-Demand if needed"
echo ""
echo "🛑 To stop the server, run: ./stop-server.sh"
echo ""
echo "⏱️  Server will continue running until you stop it."

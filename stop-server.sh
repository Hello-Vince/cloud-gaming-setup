#!/bin/bash
set -e

echo "🛑 Stopping Cloud Gaming Server..."

# Check if AWS CLI is configured
if ! aws sts get-caller-identity &> /dev/null; then
    echo "❌ AWS CLI is not configured."
    exit 1
fi

# Check if Terraform is installed
if ! command -v terraform &> /dev/null; then
    echo "❌ Terraform is not installed."
    exit 1
fi

# Get current instance information before destroying
echo "📊 Getting current instance information..."
INSTANCE_IP=$(terraform output -raw instance_public_ip 2>/dev/null || echo "N/A")
INSTANCE_ID=$(terraform output -raw instance_id 2>/dev/null || echo "N/A")

if [ "$INSTANCE_IP" != "N/A" ]; then
    echo "🌐 Instance Public IP: $INSTANCE_IP"
    echo "🆔 Instance ID: $INSTANCE_ID"
    echo ""
fi

# Confirm destruction
echo "⚠️  WARNING: This will destroy the gaming server and all data on it!"
echo "💰 You will stop being charged for the instance."
read -p "Are you sure you want to continue? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "❌ Operation cancelled."
    exit 0
fi

# Stop the gaming service on the instance (if still accessible)
if [ "$INSTANCE_IP" != "N/A" ]; then
    echo "🔄 Stopping gaming services on instance..."
    KEY_NAME=$(terraform output -raw key_pair_name 2>/dev/null || echo "gaming-keypair")
    ssh -i ~/.ssh/${KEY_NAME}.pem -o StrictHostKeyChecking=no ubuntu@$INSTANCE_IP \
        "sudo systemctl stop gaming.service" 2>/dev/null || true

    # Unmount the persistent volume safely before shutdown
    ssh -i ~/.ssh/${KEY_NAME}.pem -o StrictHostKeyChecking=no ubuntu@$INSTANCE_IP \
        "sudo umount /mnt/games-data" 2>/dev/null || true
fi

# Get persistent volume information before destroying
GAMES_VOLUME_ID=$(terraform output -raw games_volume_id 2>/dev/null || echo "none")
if [ "$GAMES_VOLUME_ID" != "none" ]; then
    echo "💾 Preserving games volume: $GAMES_VOLUME_ID"
    echo "   Your installed games and data will be saved!"
fi

# Destroy Terraform infrastructure
echo "🏗️  Destroying infrastructure..."
terraform destroy -auto-approve

# Clean up SSH key pair
KEY_NAME=$(terraform output -raw key_pair_name 2>/dev/null || echo "gaming-keypair")
if aws ec2 describe-key-pairs --key-names "$KEY_NAME" &>/dev/null; then
    echo "🗑️  Deleting SSH key pair..."
    aws ec2 delete-key-pair --key-name "$KEY_NAME"
    rm -f ~/.ssh/${KEY_NAME}.pem
fi

# Clean up Terraform plan files
echo "🧹 Cleaning up local files..."
rm -f tfplan
rm -rf .terraform*

echo ""
echo "✅ Cloud Gaming Server Stopped Successfully!"
echo "=========================================="
echo "🏁 Infrastructure destroyed"
echo "🗑️  SSH key pair deleted"
echo "💰 Billing stopped for gaming instance"
echo ""
echo "🚀 To start again, run: ./start-server.sh"

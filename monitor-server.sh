#!/bin/bash

echo "📊 Cloud Gaming Server Status & Cost Monitor"
echo "=============================================="

# Check if Terraform state exists
if [ ! -f "terraform.tfstate" ]; then
    echo "❌ No Terraform state found. Server may not be running."
    echo "Run ./start-server.sh to start the server."
    exit 1
fi

# Get instance information
INSTANCE_ID=$(terraform output -raw instance_id 2>/dev/null || echo "N/A")
INSTANCE_IP=$(terraform output -raw instance_public_ip 2>/dev/null || echo "N/A")

if [ "$INSTANCE_ID" = "N/A" ]; then
    echo "❌ Unable to get instance information."
    exit 1
fi

echo "🆔 Instance ID: $INSTANCE_ID"
echo "🌐 Public IP: $INSTANCE_IP"
echo ""

# Check AWS instance state
echo "🔍 Checking AWS instance status..."
INSTANCE_STATE=$(aws ec2 describe-instances \
    --instance-ids "$INSTANCE_ID" \
    --query 'Reservations[0].Instances[0].State.Name' \
    --output text 2>/dev/null || echo "unknown")

echo "📊 Instance State: $INSTANCE_STATE"

if [ "$INSTANCE_STATE" = "running" ]; then
    echo "✅ Server is running"

    # Get instance details
    INSTANCE_TYPE=$(aws ec2 describe-instances \
        --instance-ids "$INSTANCE_ID" \
        --query 'Reservations[0].Instances[0].InstanceType' \
        --output text 2>/dev/null)

    LAUNCH_TIME=$(aws ec2 describe-instances \
        --instance-ids "$INSTANCE_ID" \
        --query 'Reservations[0].Instances[0].LaunchTime' \
        --output text 2>/dev/null)

    echo "💻 Instance Type: $INSTANCE_TYPE"
    echo "🕐 Launched: $LAUNCH_TIME"
    echo ""

    # Test connectivity
    echo "🌐 Testing connectivity..."
    if ping -c 2 -W 2 "$INSTANCE_IP" &>/dev/null; then
        echo "✅ Network: Reachable"
    else
        echo "❌ Network: Unreachable"
    fi

    # Test SSH connection
    KEY_NAME=$(terraform output -raw key_pair_name 2>/dev/null || echo "gaming-keypair")
    if [ -f ~/.ssh/${KEY_NAME}.pem ]; then
        if ssh -i ~/.ssh/${KEY_NAME}.pem -o ConnectTimeout=5 -o StrictHostKeyChecking=no ubuntu@"$INSTANCE_IP" "echo 'SSH OK'" &>/dev/null; then
            echo "✅ SSH: Accessible"
        else
            echo "❌ SSH: Connection failed"
        fi
    else
        echo "❌ SSH: Key file not found (~/.ssh/${KEY_NAME}.pem)"
    fi

    echo ""
    echo "🎮 Gaming Connection Info:"
    echo "   Parsec: Connect to $INSTANCE_IP"
    echo "   SSH Gaming User: ssh -i ~/.ssh/${KEY_NAME}.pem gamer@$INSTANCE_IP"

elif [ "$INSTANCE_STATE" = "stopped" ]; then
    echo "⏹️  Server is stopped"
    echo "💰 Not incurring compute costs"
    echo ""
    echo "🚀 To start: ./start-server.sh"

elif [ "$INSTANCE_STATE" = "terminated" ]; then
    echo "❌ Server is terminated"
    echo "🗑️  Resources have been cleaned up"
    echo ""
    echo "🚀 To restart: ./start-server.sh"

else
    echo "❓ Unknown instance state: $INSTANCE_STATE"
fi

# Cost Monitoring Section
echo ""
echo "💰 Cost Monitoring:"
echo "------------------"

# Get instance details for cost calculation
if [ "$INSTANCE_STATE" = "running" ]; then
    INSTANCE_TYPE=$(aws ec2 describe-instances \
        --instance-ids "$INSTANCE_ID" \
        --query 'Reservations[0].Instances[0].InstanceType' \
        --output text 2>/dev/null)

    LAUNCH_TIME=$(aws ec2 describe-instances \
        --instance-ids "$INSTANCE_ID" \
        --query 'Reservations[0].Instances[0].LaunchTime' \
        --output text 2>/dev/null)

    # Calculate runtime
    if [ -n "$LAUNCH_TIME" ]; then
        LAUNCH_EPOCH=$(date -j -f "%Y-%m-%dT%H:%M:%S" "${LAUNCH_TIME%.*}" "+%s" 2>/dev/null || date -d "$LAUNCH_TIME" +%s)
        CURRENT_EPOCH=$(date +%s)
        RUNTIME_HOURS=$(( (CURRENT_EPOCH - LAUNCH_EPOCH) / 3600 ))

        echo "⏱️  Runtime: ${RUNTIME_HOURS} hours"
        echo "🏷️  Instance Type: $INSTANCE_TYPE"
        echo "🚀 Launched: $LAUNCH_TIME"
    fi

    # Check if spot instance
    SPOT_REQUEST_ID=$(aws ec2 describe-spot-instance-requests \
        --filters "Name=instance-id,Values=$INSTANCE_ID" \
        --query 'SpotInstanceRequests[0].SpotInstanceRequestId' \
        --output text 2>/dev/null || echo "none")

    if [ "$SPOT_REQUEST_ID" != "none" ]; then
        echo "💰 Instance Mode: Spot Instance"
        # Get current spot price
        SPOT_PRICE=$(aws ec2 describe-spot-price-history \
            --instance-types "$INSTANCE_TYPE" \
            --product-descriptions "Linux/UNIX" \
            --start-time $(date -u +%Y-%m-%dT%H:%M:%S) \
            --query 'SpotPriceHistory[0].SpotPrice' \
            --output text 2>/dev/null)
        if [ -n "$SPOT_PRICE" ]; then
            echo "💸 Current Spot Price: $${SPOT_PRICE}/hour"
            if [ -n "$RUNTIME_HOURS" ]; then
                COST_SO_FAR=$(echo "scale=2; $SPOT_PRICE * $RUNTIME_HOURS" | bc 2>/dev/null || echo "N/A")
                echo "💵 Cost so far: $${COST_SO_FAR}"
            fi
        fi
    else
        echo "💸 Instance Mode: On-Demand"
        # On-demand pricing (approximate)
        case $INSTANCE_TYPE in
            "g4dn.xlarge") HOUR_RATE="0.71" ;;
            "g4dn.2xlarge") HOUR_RATE="1.17" ;;
            "g4dn.4xlarge") HOUR_RATE="2.18" ;;
            "p3.2xlarge") HOUR_RATE="3.06" ;;
            *) HOUR_RATE="0.71" ;;
        esac
        echo "💸 On-Demand Rate: $${HOUR_RATE}/hour"
        if [ -n "$RUNTIME_HOURS" ]; then
            COST_SO_FAR=$(echo "scale=2; $HOUR_RATE * $RUNTIME_HOURS" | bc 2>/dev/null || echo "N/A")
            echo "💵 Cost so far: $${COST_SO_FAR}"
        fi
    fi
fi

# Budget information
BUDGET_LIMIT=$(terraform output -json | jq -r '.monthly_budget_limit.value' 2>/dev/null || echo "100")
echo ""
echo "📊 Budget Information:"
echo "   Monthly Limit: $${BUDGET_LIMIT}"
echo "   View dashboard: https://${AWS_REGION}.console.aws.amazon.com/cloudwatch/home?region=${AWS_REGION}#dashboards:name=Gaming-Instance-Dashboard"

echo ""
echo "💡 Tips:"
echo "   - Use ./start-server.sh to start the server"
echo "   - Use ./stop-server.sh to stop and cleanup"
echo "   - Check AWS Console for detailed metrics and billing"

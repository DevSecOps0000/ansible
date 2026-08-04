#!/bin/bash
# Script to delete EC2 instances and their Route 53 DNS records (public or private IP)

export AWS_PAGER=""

# Configuration
Zone_ID="Z076530819LXGLTWHWU72"
DOMAIN_NAME="nwin.space"

# List of instance tags to delete
INSTANCES=("frontend" "catalogue" "user" "cart" "shipping")

for TAG_NAME in "${INSTANCES[@]}"; do
  echo "🔍 Searching for instance tagged: $TAG_NAME"

  # Get the Instance ID
  Instance_ID=$(aws ec2 describe-instances \
    --filters "Name=tag:Name,Values=$TAG_NAME" \
    --query "Reservations[*].Instances[*].InstanceId" \
    --output text)

  if [ -z "$Instance_ID" ]; then
    echo "❌ No instance found with tag Name=$TAG_NAME"
    continue
  fi

  # Get Public and Private IPs
  PUBLIC_IP=$(aws ec2 describe-instances \
    --instance-ids $Instance_ID \
    --query "Reservations[*].Instances[*].PublicIpAddress" \
    --output text)

  PRIVATE_IP=$(aws ec2 describe-instances \
    --instance-ids $Instance_ID \
    --query "Reservations[*].Instances[*].PrivateIpAddress" \
    --output text)

  RECORD_NAME="$TAG_NAME.$DOMAIN_NAME"

  # Determine which IP to use for DNS deletion
  if [ "$TAG_NAME" == "frontend" ] && [ -n "$PUBLIC_IP" ]; then
    IP_TO_DELETE="$PUBLIC_IP"
    echo "🗑️ Deleting PUBLIC DNS record: $RECORD_NAME → $IP_TO_DELETE"
  elif [ -n "$PRIVATE_IP" ]; then
    IP_TO_DELETE="$PRIVATE_IP"
    echo "🗑️ Deleting PRIVATE DNS record: $RECORD_NAME → $IP_TO_DELETE"
  else
    echo "⚠️ No valid IP found for $TAG_NAME. Skipping DNS deletion."
    continue
  fi

  # Delete DNS record
  aws route53 change-resource-record-sets \
    --hosted-zone-id $Zone_ID \
    --change-batch "$(cat <<EOF
{
  "Comment": "Deleting DNS record for $TAG_NAME",
  "Changes": [{
    "Action": "DELETE",
    "ResourceRecordSet": {
      "Name": "$RECORD_NAME",
      "Type": "A",
      "TTL": 1,
      "ResourceRecords": [{
        "Value": "$IP_TO_DELETE"
      }]
    }
  }]
}
EOF
  )"

  # Terminate EC2 instance
  echo "🗑️ Terminating EC2 instance: $Instance_ID"
  aws ec2 terminate-instances --instance-ids $Instance_ID

  echo "✅ Deleted $TAG_NAME instance and DNS record"
  echo "--------------------------------------------"
done

# Show remaining instances
echo -e "\n📋 Remaining EC2 Instances:"
aws ec2 describe-instances \
  --query "Reservations[*].Instances[*].[InstanceId,State.Name,Tags[?Key=='Name']|[0].Value,InstanceType,PrivateIpAddress,PublicIpAddress]" \
  --output table

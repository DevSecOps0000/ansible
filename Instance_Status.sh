#!/bin/bash

# Interactive AWS EC2 status checker

while true; do    ####"while true" creates an infinite loop so the menu keeps showing until you choose to exit.
  echo "=============================="
  echo " AWS EC2 Instance Status Menu"
  echo "=============================="
  echo "1. View ALL instances"
  echo "2. View RUNNING instances only"
  echo "3. Exit"
  echo -n "Enter your choice [1-3]: "
  read choice

  case $choice in
    1)
      echo -e "\nFetching ALL EC2 instances...\n"
      aws ec2 describe-instances \
        --query "Reservations[*].Instances[*].[InstanceId,State.Name,Tags[?Key=='Name']|[0].Value,InstanceType,PrivateIpAddress,PublicIpAddress]" \
        --output table
      ;;
    2)
      echo -e "\nFetching only RUNNING EC2 instances...\n"
      aws ec2 describe-instances \
        --filters Name=instance-state-name,Values=running \
        --query "Reservations[*].Instances[*].[InstanceId,State.Name,Tags[?Key=='Name']|[0].Value,InstanceType,PrivateIpAddress,PublicIpAddress]" \
        --output table
      ;;
    3)
      echo "Exiting. Goodbye!"
      break
      ;;
    *)
      echo "Invalid choice. Please enter 1, 2, or 3."
      ;;
  esac

  echo -e "\nPress Enter to continue..."
  read
done
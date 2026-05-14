#!/usr/bin/env bash
# scripts/stress_test.sh
# SSH into EC2 and spike CPU to trigger the CloudWatch alarm
# Usage: bash scripts/stress_test.sh <EC2_PUBLIC_IP>


set -euo pipefail

EC2_IP="${1:-}"
KEY_PATH="$(dirname "$0")/ec2_key"

if [ -z "$EC2_IP" ]; then
  echo "Usage: $0 <EC2_PUBLIC_IP>"
  echo "Example: $0 54.12.34.56"
  exit 1
fi

echo "Connecting to EC2 at $EC2_IP..."
echo "Will run CPU stress for 5 minutes to trigger CloudWatch alarm."
echo ""
echo "While this runs, open your CloudWatch dashboard and watch the CPU graph."
echo ""

ssh -i "$KEY_PATH" \
    -o StrictHostKeyChecking=no \
    ubuntu@"$EC2_IP" \
    'sudo apt-get install -y stress-ng -q && \
     echo "Stressing CPU for 5 minutes..." && \
     stress-ng --cpu 0 --timeout 300s && \
     echo "Stress test complete."'

# scripts/generate_key.sh
# Generates an SSH key pair for EC2 access

set -euo pipefail

KEY_PATH="$(dirname "$0")/ec2_key"

if [ -f "$KEY_PATH" ]; then
  echo "Key already exists at $KEY_PATH - skipping generation."
  echo "Public key: $KEY_PATH.pub"
  exit 0
fi

echo "Generating SSH key pair..."
ssh-keygen -t rsa -b 4096 -f "$KEY_PATH" -N "" -C "iac-monitoring-ec2"

chmod 400 "$KEY_PATH"
echo ""
echo "Keys generated:"
echo "  Private key: $KEY_PATH"
echo "  Public key:  $KEY_PATH.pub"
echo ""
echo "Your IP address: $(curl -s ifconfig.me)/32"
echo "Use this as the --var your_ip value."

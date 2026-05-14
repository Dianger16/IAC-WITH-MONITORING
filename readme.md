# Infrastructure as Code with Monitoring
### Stack: Terraform + AWS (VPC + EC2) + CloudWatch

> Project #2 from the DevOps + AI Project Sheet

---

## What This Provisions

```
Terraform
    │
    ├── VPC (10.0.0.0/16)
    │     └── Public Subnet (10.0.1.0/24)
    │           ├── Internet Gateway
    │           └── Route Table (0.0.0.0/0 → IGW)
    │
    ├── Security Group
    │     ├── Inbound: SSH port 22 (your IP only)
    │     ├── Inbound: HTTP port 3000 (anywhere)
    │     └── Outbound: all allowed
    │
    ├── EC2 Instance (t2.micro — free tier)
    │     ├── Ubuntu 22.04 LTS
    │     ├── Node.js demo app (auto-starts via systemd)
    │     └── 8GB EBS volume (delete_on_termination = true)
    │
    └── CloudWatch
          ├── CPU alarm (fires at 80% for 10 minutes)
          ├── Instance status alarm (fires on hardware failure)
          ├── SNS topic → email notification
          ├── Dashboard (CPU graph + alarm status)
          └── Log group (3-day retention)
```

---

## Project Structure

```
iac-monitoring/
├── terraform/
│   ├── main.tf              → VPC, Subnet, IGW, SG, EC2, IAM
│   ├── cloudwatch.tf        → Alarms, SNS, Dashboard, Log Group
│   ├── variables.tf         → All configurable values
│   ├── outputs.tf           → IPs, URLs, SSH command printed after apply
│   ├── userdata.sh          → Runs on EC2 boot: installs Node.js + app
│   └── terraform.tfvars.example  → Template — copy and fill in
├── scripts/
│   ├── generate_key.sh      → Creates SSH key pair for EC2 access
│   └── stress_test.sh       → Spikes CPU to demo the CloudWatch alarm
└── .gitignore               → Excludes keys, state, tfvars
```

---

## Prerequisites

- AWS account with IAM user (AdministratorAccess or EC2+VPC+CloudWatch permissions)
- AWS CLI configured: `aws configure`
- Terraform installed: https://developer.hashicorp.com/terraform/install

---

## Setup (Step by Step)

### Step 1 — Configure AWS CLI
```bash
aws configure
# AWS Access Key ID: (from IAM → Users → Security credentials)
# AWS Secret Access Key: (same place)
# Default region: us-east-1
# Default output format: json
```

### Step 2 — Generate SSH key
```bash
chmod +x scripts/generate_key.sh
bash scripts/generate_key.sh
# Prints your IP address — save it for Step 3
```

### Step 3 — Create your tfvars file
```bash
cp terraform/terraform.tfvars.example terraform/terraform.tfvars
# Edit terraform/terraform.tfvars:
#   your_ip     = "YOUR_IP/32"       ← from Step 2 output
#   alert_email = "you@example.com"  ← your real email
```

### Step 4 — Initialize Terraform
```bash
cd terraform
terraform init
```

### Step 5 — Preview what will be created
```bash
terraform plan -var-file=terraform.tfvars
# Review: should show ~12 resources to add, 0 to change, 0 to destroy
```

### Step 6 — Apply (provision everything)
```bash
terraform apply -var-file=terraform.tfvars
# Type 'yes' when prompted
# Takes ~2 minutes
```

After apply, Terraform prints:
- `app_url` — open this in browser
- `ssh_command` — paste this to SSH in
- `cloudwatch_dashboard_url` — your live monitoring dashboard

### Step 7 — Confirm SNS email subscription
Check your inbox for an email from AWS SNS titled "AWS Notification - Subscription Confirmation".
**Must click Confirm** — without this, alarm emails won't arrive.

---

## Demo: Trigger the CloudWatch Alarm

This is the impressive part to show in interviews:

```bash
# Terminal 1 — watch the CloudWatch dashboard
# Open cloudwatch_dashboard_url in browser

# Terminal 2 — spike the CPU
bash scripts/stress_test.sh YOUR_EC2_IP
```

Within ~10 minutes you'll see:
- CPU graph spike to 100% on the dashboard
- Alarm state change from OK → ALARM
- Email notification from SNS

---

## Verify Everything Works

```bash
# Hit the app
curl http://YOUR_EC2_IP:3000

# Check health endpoint
curl http://YOUR_EC2_IP:3000/health

# SSH in and check app status
ssh -i scripts/ec2_key ubuntu@YOUR_EC2_IP
sudo systemctl status demo-app
sudo journalctl -u demo-app -f
```

---

## IMPORTANT: Destroy When Done

```bash
cd terraform
terraform destroy -var-file=terraform.tfvars
# Type 'yes'
# This deletes ALL resources — no more charges
```

Estimated cost for 3 days of testing: ~$0.50

---

## What This Demonstrates

| Skill | Evidence |
|---|---|
| Terraform | VPC, Subnet, IGW, SG, EC2, IAM all in code |
| AWS Networking | VPC, public subnet, route tables, IGW |
| AWS Compute | EC2 provisioning, userdata, IAM roles |
| Observability | CloudWatch alarms, dashboards, log groups |
| Alerting | SNS → email notifications |
| IaC best practices | Variables, outputs, tags, delete_on_termination |
| Security | SSH restricted to IP, no NAT Gateway, no Elastic IP |
| Cost awareness | t2.micro, 3-day log retention, terraform destroy habit |

# terraform/main.tf
# Provisions: VPC → Subnet → Internet Gateway → Route Table → Security Group → EC2

terraform {
  required_version = ">= 1.5"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "Terraform"
    }
  }
}

# ── VPC ──────────────────────────────────────────────────────────────────────
# A VPC is your private network on AWS — all resources live inside it
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "${var.project_name}-vpc" }
}

# ── Public Subnet ─────────────────────────────────────────────────────────────
# A subnet is a range of IPs inside the VPC
# Public = resources here can have a public IP (no NAT Gateway needed → free)
resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = var.public_subnet_cidr
  availability_zone       = "${var.aws_region}a"
  map_public_ip_on_launch = true   # auto-assigns public IP → no Elastic IP charge

  tags = { Name = "${var.project_name}-public-subnet" }
}

# ── Internet Gateway ──────────────────────────────────────────────────────────
# Connects the VPC to the public internet
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id
  tags   = { Name = "${var.project_name}-igw" }
}

# ── Route Table ───────────────────────────────────────────────────────────────
# Tells the subnet to send all outbound traffic through the internet gateway
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  tags = { Name = "${var.project_name}-public-rt" }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

# ── Security Group ────────────────────────────────────────────────────────────
# A firewall for the EC2 instance — controls what traffic is allowed in/out
resource "aws_security_group" "ec2" {
  name        = "${var.project_name}-ec2-sg"
  description = "Allow SSH from your IP and HTTP from anywhere"
  vpc_id      = aws_vpc.main.id

  # SSH — only from YOUR IP (never 0.0.0.0/0 for SSH)
  ingress {
    description = "SSH from my IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.your_ip]
  }

  # HTTP — open to world (for the demo app)
  ingress {
    description = "HTTP from anywhere"
    from_port   = 3000
    to_port     = 3000
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # All outbound traffic allowed
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project_name}-sg" }
}

# ── Key Pair ──────────────────────────────────────────────────────────────────
# SSH key for connecting to the EC2 instance
resource "aws_key_pair" "deployer" {
  key_name   = "${var.project_name}-key"
  public_key = file("${path.module}/../scripts/ec2_key.pub")

  tags = { Name = "${var.project_name}-keypair" }
}

# ── EC2 Instance ──────────────────────────────────────────────────────────────
# The actual server — t2.micro is free tier eligible
resource "aws_instance" "app" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.ec2.id]
  key_name               = aws_key_pair.deployer.key_name

  # Install Node.js + start the demo app on boot
  user_data = base64encode(file("${path.module}/userdata.sh"))

  # Root volume — 8GB is enough, stays within free tier 30GB limit
  root_block_device {
    volume_type           = "gp3"
    volume_size           = 8
    delete_on_termination = true   # IMPORTANT: deletes EBS when instance terminates
  }

  # Enable detailed monitoring for CloudWatch (1-minute intervals)
  monitoring = true

  tags = { Name = "${var.project_name}-server" }
}

# ── IAM Role for CloudWatch Agent ─────────────────────────────────────────────
# Allows the EC2 instance to push metrics to CloudWatch
resource "aws_iam_role" "ec2_cloudwatch" {
  name = "${var.project_name}-ec2-cw-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "cloudwatch_agent" {
  role       = aws_iam_role.ec2_cloudwatch.name
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
}

resource "aws_iam_instance_profile" "ec2_cloudwatch" {
  name = "${var.project_name}-ec2-profile"
  role = aws_iam_role.ec2_cloudwatch.name
}

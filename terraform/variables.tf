variable "aws_region"{
    description = "AWS REGION"
    default = "us-east-1" 
}

variable "project_name" {
    description = "Used to prefix all resource names"
    default = "iac-monitoring"
  
}

variable "environment" {
    description = "Environment tag"
    default     = "dev"
}

variable "instance_type" {
    description = "instance_type"
    default     = "t2.micro"
}

variable "ami_id" {
    description = "ami_id"
    default     = "ami-0c7217cdde317cfec"
}

variable "vpc_cidr" {
    description = "CIDR block for the vpc"
    default     = "10.0.1.0/24"
}

variable "public_subnet_cidr" {
    description = "CIDR block for public subnet"
    default     = "10.0.1.0/24"
}

variable "your_ip" {
    description = "IP Address for SSH Access"
    type = string
}

variable "cpu_alarm_threshold" {
    description = "CPU % that triggers the cloudwatch alarm"
    default =  80
}

variable "alert_email" {
    description = "Email address for Cloudwatch alarm notifications"
    type = string 
}

# terraform/terraform.tfvars.example
# Copy this file to terraform.tfvars and fill in your values
# Then run: terraform apply
#
# Find your IP: curl ifconfig.me
# NEVER commit terraform.tfvars to git (it contains your IP and email)

your_ip     = "103.3.207.135/32"     # replace with: curl ifconfig.me
alert_email = "dgclg91@gmail.com"    # replace with your email


 aws_region          = "us-east-1"
 project_name        = "iac_with_monitoring" 
 instance_type       = "t2.micro"
 environment         = "dev"  
 #cpu_alarm_threshold = 80

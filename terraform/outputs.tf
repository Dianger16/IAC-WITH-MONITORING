output "ec2_public_ip" {
    description = "Public IP of your EC2 instance"
    value       = aws_instance.app.public_ip
}

output "ec2_public_dns" {
    description = "Public DNS of your EC2 instance"
    value       = aws_instance.app.public_dns
}

output "ec2_instance_id" {
    description = "EC2 instance id for cloudwatch"
    value       = aws_instance.app.id
}

output "app_url" {
    description = "URL of the demo app"
    value       = "http://${aws_instance.app.public_ip}:3000"
}

output "cloudwatch_dashboard_url" {
    description = "link to dashboard"
    value       = "https://${var.aws_region}.console.aws.amazon.com/cloudwatch/home?region=${var.aws_region}#dashboards:name=${aws_cloudwatch_dashboard.main.dashboard_name}"
}

output "ssh_command" {
    description = "cmd to ssh into your EC2 instance"
    value       = "ssh -i scripts/ec2_key ubuntu@${aws_instance.app.public_ip}"
}

output "sns_topic_arn" {
    description = "SNS topic ARN for CloudWatch alarms"
    value       = aws_sns_topic.alerts.arn
}

output "cost_reminder" {
  description = "IMPORTANT — run this when done to avoid charges"
  value       = "When finished: cd terraform && terraform destroy -var='your_ip=x.x.x.x/32' -var='alert_email=you@email.com'"
}


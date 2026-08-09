output "control_api_url" {
  value       = aws_api_gateway_stage.prod.invoke_url
  description = "Base URL for the EC2 Email Control API Gateway stage"
}

output "sns_topic_arn" {
  value       = aws_sns_topic.ec2_notifications.arn
  description = "ARN of the SNS notification topic"
}

output "dynamodb_table_name" {
  value       = aws_dynamodb_table.tokens.name
  description = "DynamoDB table storing single-use control tokens"
}

output "workstation_info" {
  value = {
    for k, v in aws_instance.workstation : k => {
      instance_id = v.id
      public_ip   = v.public_ip
      private_ip  = v.private_ip
    }
  }
  description = "Map of user workstation IPs and Instance IDs"
}

variable "aws_region" {
  type        = string
  default     = "us-east-1"
  description = "AWS region for deployment"
}

variable "resource_prefix" {
  type        = string
  default     = "demo"
  description = "Prefix for all resource names"
}

variable "notification_sender_email" {
  type        = string
  description = "Verified SES email address for sending notifications"
}

variable "users" {
  type = list(object({
    username = string
    email    = string
    password = string
  }))
  description = "List of user accounts and workstations to create"
}

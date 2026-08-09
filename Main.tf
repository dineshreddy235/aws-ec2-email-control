# AWS EC2 Email Notification & Control System - Terraform Configuration
# Author: Dinesh Reddy G

terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.4"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# ------------------------------------------------------------------------------
# DynamoDB Table for Token Authentication
# ------------------------------------------------------------------------------
resource "aws_dynamodb_table" "tokens" {
  name         = "${var.resource_prefix}-ec2-control-tokens"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "token"

  attribute {
    name = "token"
    type = "S"
  }

  ttl {
    attribute_name = "expires_at"
    enabled        = true
  }

  tags = {
    Environment = "Production"
    Project     = "EC2-Email-Control"
  }
}

# ------------------------------------------------------------------------------
# SNS Topic for Email Notifications
# ------------------------------------------------------------------------------
resource "aws_sns_topic" "ec2_notifications" {
  name = "${var.resource_prefix}-ec2-notifications"
}

resource "aws_sns_topic_subscription" "user_subscriptions" {
  for_each  = { for u in var.users : u.username => u }
  topic_arn = aws_sns_topic.ec2_notifications.arn
  protocol  = "email"
  endpoint  = each.value.email
}

# ------------------------------------------------------------------------------
# VPC & Security Groups
# ------------------------------------------------------------------------------
resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Name = "${var.resource_prefix}-vpc"
  }
}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.1.0/24"
  map_public_ip_on_launch = true
  availability_zone       = "${var.aws_region}a"

  tags = {
    Name = "${var.resource_prefix}-public-subnet"
  }
}

resource "aws_internet_gateway" "gw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "${var.resource_prefix}-igw"
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.gw.id
  }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

resource "aws_security_group" "workstation_sg" {
  name        = "${var.resource_prefix}-workstation-sg"
  description = "Allow RDP traffic"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "RDP from anywhere"
    from_port   = 3389
    to_port     = 3389
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# ------------------------------------------------------------------------------
# Workstation EC2 Instances
# ------------------------------------------------------------------------------
data "aws_ami" "windows" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["Windows_Server-2022-English-Full-Base-*"]
  }
}

resource "aws_instance" "workstation" {
  for_each              = { for u in var.users : u.username => u }
  ami                   = data.aws_ami.windows.id
  instance_type         = "t3.micro"
  subnet_id             = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.workstation_sg.id]

  tags = {
    Name     = "${var.resource_prefix}-workstation-${each.value.username}"
    Username = each.value.username
    Email    = each.value.email
  }
}

# ------------------------------------------------------------------------------
# IAM Roles & Lambda Functions
# ------------------------------------------------------------------------------
resource "aws_iam_role" "lambda_exec" {
  name = "${var.resource_prefix}-lambda-exec-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_policy" "lambda_permissions" {
  name = "${var.resource_prefix}-lambda-permissions"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ec2:StartInstances",
          "ec2:StopInstances",
          "ec2:DescribeInstances",
          "ec2:DescribeTags"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "dynamodb:PutItem",
          "dynamodb:GetItem",
          "dynamodb:DeleteItem",
          "dynamodb:Query"
        ]
        Resource = aws_dynamodb_table.tokens.arn
      },
      {
        Effect = "Allow"
        Action = [
          "sns:Publish"
        ]
        Resource = aws_sns_topic.ec2_notifications.arn
      },
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "lambda_attach" {
  role       = aws_iam_role.lambda_exec.name
  policy_arn = aws_iam_policy.lambda_permissions.arn
}

# ------------------------------------------------------------------------------
# API Gateway for Email Link Controls
# ------------------------------------------------------------------------------
resource "aws_api_gateway_rest_api" "control_api" {
  name        = "${var.resource_prefix}-ec2-control-api"
  description = "REST API for handling email link EC2 start/stop commands"
}

resource "aws_api_gateway_resource" "control_resource" {
  rest_api_id = aws_api_gateway_rest_api.control_api.id
  parent_id   = aws_api_gateway_rest_api.control_api.root_resource_id
  path_part   = "control"
}

resource "aws_api_gateway_method" "control_get" {
  rest_api_id   = aws_api_gateway_rest_api.control_api.id
  resource_id   = aws_api_gateway_resource.control_resource.id
  http_method   = "GET"
  authorization = "NONE"
}

resource "aws_api_gateway_deployment" "deployment" {
  rest_api_id = aws_api_gateway_rest_api.control_api.id

  depends_on = [
    aws_api_gateway_method.control_get
  ]
}

resource "aws_api_gateway_stage" "prod" {
  deployment_id = aws_api_gateway_deployment.deployment.id
  rest_api_id   = aws_api_gateway_rest_api.control_api.id
  stage_name    = "prod"
}

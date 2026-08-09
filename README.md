# AWS EC2 Email Notification & Control System

> **Enterprise-Grade Instance Management via Email** — Secure, user-friendly EC2 control system with email-integrated commands

![Terraform](https://img.shields.io/badge/Terraform-1.0+-purple.svg)
![AWS](https://img.shields.io/badge/AWS-Lambda%20%7C%20EC2%20%7C%20API%20Gateway-orange.svg)
![Python](https://img.shields.io/badge/Python-3.9+-blue.svg)
![License](https://img.shields.io/badge/License-MIT-green.svg)

## 🎯 Overview

A production-ready AWS infrastructure solution that enables non-technical users to manage EC2 instances through clickable email links. This system eliminates AWS console friction, reduces operational overhead, and provides enterprise-grade security with token-based authentication.

### 🚀 Business Problem Solved
- **Operational Friction:** Technical users needed to access AWS console to manage workstations
- **User Empowerment:** Non-technical stakeholders couldn't control their own resources
- **Scale:** Manual management of instances across multiple users becomes unmanageable
- **Audit Trail:** Limited visibility into who performed what action and when

### ✅ Solution Delivered
- **Email-Based Control:** Users click links in email notifications to start/stop instances
- **Zero AWS Console:** No need for AWS credentials or console access
- **Secure Authentication:** Token-based system with 24-hour expiration
- **Full Audit Trail:** Comprehensive logging of all actions and state changes

---

## 🌟 Key Features

### User-Friendly Instance Control
```
User receives email → "Your workstation is running"
                   ↓
              Click "STOP" link
                   ↓
              Lambda verifies token
                   ↓
              EC2 instance stops
                   ↓
              Confirmation email sent
```

### Intelligent Notifications
- **State Change Detection:** Automatic notifications when instances start/stop
- **Connection Details:** Email includes public IP, private IP, and RDP credentials
- **Quick Controls:** One-click links to start/stop from email interface
- **Beautiful HTML:** Professional formatted emails with status colors and details

### Enterprise Security
- **Secure Tokens:** Cryptographically secure one-time tokens
- **Token Expiration:** 24-hour TTL prevents unauthorized access
- **One-Time Use:** Tokens deleted after consumption
- **User Authentication:** User-specific instance access and credentials
- **API Gateway:** HTTPS-only endpoints with proper IAM policies
- **Encrypted Storage:** Credentials stored in SSM Parameter Store with encryption

### Complete Audit Trail
- **Action Logging:** Every start/stop logged with timestamp and user
- **CloudWatch Integration:** Full logs available for compliance and debugging
- **Exception Tracking:** Failed actions logged with details
- **State History:** DynamoDB tracks token lifecycle and actions

---

## 🏗️ Architecture

### System Diagram
```
┌─────────────────────────────────────────────────────────────┐
│                      EC2 Instances                          │
│   (with Username and Email tags for identification)         │
└──────────────────┬──────────────────────────────────────────┘
                   │ State change event
                   ↓
        ┌──────────────────────┐
        │  CloudWatch Events   │
        │  (EC2 state changes) │
        └──────────┬───────────┘
                   │
         ┌─────────▼─────────┐
         │  Lambda Notification
         │  Function         │
         │  (notification_)  │
         └────────┬──────────┘
                  │ Generates tokens
                  │ Stores in DynamoDB
                  │
       ┌──────────▼──────────┐
       │   DynamoDB Table    │
       │  (control_tokens)   │
       │  - token ID         │
       │  - action           │
       │  - TTL (24h)        │
       └─────────────────────┘
       
       ┌──────────────────────┐
       │    SNS Topic         │
       │  (email notification)│
       └────────┬─────────────┘
                │
                ↓
       ┌─────────────────────┐
       │   User Email        │
       │  (with action links)│
       └─────────────────────┘
                │
                │ User clicks link
                ↓
       ┌─────────────────────────┐
       │   API Gateway           │
       │   (control endpoint)    │
       └────────┬────────────────┘
                │
       ┌────────▼──────────┐
       │  Lambda Control   │
       │  Function         │
       │  (ec2_control)    │
       └────────┬──────────┘
                │
                ├─→ Verify token in DynamoDB
                ├─→ Check instance state
                ├─→ Execute action
                └─→ Send confirmation
```

### AWS Services Used

| Service | Purpose | Configuration |
|---------|---------|---------------|
| **EC2** | Compute instances | t3.micro, RDP access via security group |
| **Lambda** | Serverless processing | Notification + Control functions, Python 3.9 |
| **API Gateway** | REST endpoints | Regional, HTTP GET for token verification |
| **SNS** | Email notifications | Topic with email subscriptions |
| **DynamoDB** | Token storage | On-demand billing, 24h TTL |
| **CloudWatch Events** | State detection | Triggers Lambda on instance state changes |
| **IAM** | Access control | Least-privilege role-based policies |
| **SSM Parameter Store** | Credential storage | SecureString encryption |

---

## 🚀 Deployment

### Prerequisites
- AWS Account with appropriate permissions
- Terraform 1.0+
- AWS CLI configured with credentials
- SES verified sender email (for production)

### Quick Deploy

```bash
# 1. Clone repository
git clone https://github.com/dineshreddy235/aws-ec2-email-control.git
cd aws-ec2-email-control

# 2. Initialize Terraform
terraform init

# 3. Review configuration
# Edit terraform.tfvars with:
# - resource_prefix (e.g., "demo")
# - aws_region (e.g., "us-east-1")
# - notification_sender_email (SES verified)
# - users list with email addresses

# 4. Plan deployment
terraform plan

# 5. Deploy infrastructure
terraform apply

# 6. Confirm email subscriptions
# Users will receive SNS confirmation emails - must click to activate
```

### Configuration Example

Create `terraform.tfvars`:
```hcl
aws_region = "us-east-1"
resource_prefix = "demo"
notification_sender_email = "your-verified-ses-email@company.com"

users = [
  {
    username = "john"
    email    = "john@company.com"
    password = "TempPassword123!"
  },
  {
    username = "jane"
    email    = "jane@company.com"
    password = "TempPassword456!"
  }
]
```

### Post-Deployment

```bash
# Retrieve API endpoint
terraform output control_api_url

# Get workstation information
terraform output workstation_info

# Verify EC2 instances created
aws ec2 describe-instances --region us-east-1

# Check Lambda functions
aws lambda list-functions --region us-east-1
```

---

## 📊 Operational Workflow

### 1. Instance Startup
```
Admin/User: Start instance via AWS console or automated schedule
            ↓
CloudWatch: Detects state change to "running"
            ↓
Lambda:     - Gets instance details (name, IP, owner)
            - Generates secure START and STOP tokens
            - Stores tokens in DynamoDB (24h TTL)
            ↓
SNS:        Sends email notification with:
            - Connection details (IP, credentials)
            - "STOP" clickable link
            - RDP connection instructions
            ↓
User:       Receives professional HTML email with instance ready notification
```

### 2. User Controls Instance via Email
```
User: Clicks "STOP" link in email
      ↓
API: Validates token
     ↓
Lambda: - Verifies token exists and matches instance
        - Checks token expiration
        - Verifies user authorization
        - Executes stop-instance command
        - Deletes token (one-time use)
        ↓
SNS: Sends confirmation email with action status
     ↓
User: Receives confirmation that instance is stopping
```

### 3. Instance Stops
```
EC2: Instance transitions to "stopped" state
     ↓
CloudWatch: Detects state change to "stopped"
            ↓
Lambda: - Generates new START token
        - Sends notification with connection status
        - Includes "START" clickable link
        ↓
SNS: Notifies user instance is now stopped
```

---

## 🔐 Security Features

### Token-Based Authentication
```python
# Token Generation
token = str(uuid.uuid4())  # Cryptographically secure
expires_at = datetime.now() + timedelta(hours=24)

# Storage in DynamoDB
{
  "token": "550e8400-e29b-41d4-a716-446655440000",
  "action": "stop",
  "instance_id": "i-1234567890abcdef0",
  "username": "john",
  "expires_at": 1694328000  # Unix timestamp
}

# Verification
- Check token exists in DynamoDB
- Verify user still matches
- Confirm expiration hasn't passed
- Delete token immediately after use
```

### IAM Least Privilege
```hcl
# Notification Lambda only:
- DescribeInstances (read instance info)
- DescribeTags (read instance tags)
- DynamoDB PutItem (store tokens)
- SNS Publish (send emails)
- SSM GetParameter (read credentials)

# Control Lambda only:
- StartInstances / StopInstances (control instances)
- DescribeInstances (verify state)
- DynamoDB GetItem / DeleteItem (manage tokens)
- SNS Publish (send confirmations)
```

### Credential Management
- User credentials stored in SSM Parameter Store
- SecureString encryption (KMS managed)
- Per-user credential isolation
- Credentials never exposed in logs or emails

---

## 📈 Outputs and Monitoring

### Deployment Outputs
```bash
terraform output -json

{
  "control_api_url": "https://abc123.execute-api.us-east-1.amazonaws.com/prod",
  "sns_topic_arn": "arn:aws:sns:us-east-1:123456789:demo-ec2-notifications",
  "workstation_info": {
    "john": {
      "instance_id": "i-0123456789abcdef0",
      "public_ip": "54.123.45.67",
      "private_ip": "10.0.1.42"
    }
  }
}
```

### CloudWatch Monitoring
```bash
# View Lambda logs
aws logs tail /aws/lambda/demo-ec2-notification --follow

# Query metrics
aws cloudwatch get-metric-statistics \
  --namespace AWS/Lambda \
  --metric-name Duration \
  --start-time 2024-01-01T00:00:00Z \
  --end-time 2024-01-31T23:59:59Z \
  --period 3600 \
  --statistics Average,Maximum
```

---

## 🧪 Testing

### Test Scenario 1: Start Instance via Email
```bash
# 1. Stop instance via AWS console
aws ec2 stop-instances --instance-ids i-xxxxx

# 2. Check email for notification
# You should receive an email with connection details and START/STOP links

# 3. Click START link in email
# Watch CloudWatch logs for execution
aws logs tail /aws/lambda/demo-ec2-control --follow

# 4. Verify instance started
aws ec2 describe-instances --instance-ids i-xxxxx
```

### Test Scenario 2: Token Security
```bash
# 1. Extract token from email notification
TOKEN="550e8400-e29b-41d4-a716-446655440000"

# 2. Try to use same token twice
curl "https://abc123.execute-api.us-east-1.amazonaws.com/prod/control?token=$TOKEN"
# First request: SUCCESS, token deleted

# 3. Try to use expired token
# After 24 hours: ERROR, token expired
```

---

## 📚 Code Structure

```
aws-ec2-email-control/
├── Main.tf                          # Complete infrastructure
│   ├── VPC and Networking
│   ├── EC2 Instances
│   ├── Lambda Functions (inline)
│   ├── API Gateway
│   ├── DynamoDB Table
│   ├── SNS Topic
│   └── IAM Roles & Policies
│
├── terraform.tfvars                 # Configuration (rename .example)
├── outputs.tf                       # Output definitions
├── variables.tf                     # Variable definitions
│
└── README.md                        # This file
```

### Lambda Functions (inline in Main.tf)

**Notification Function** (`ec2_notification.zip`)
- Triggered by CloudWatch Events on EC2 state change
- Generates secure tokens
- Sends formatted HTML email notifications
- Handles start/stop/stopping/terminated states

**Control Function** (`ec2_control.zip`)
- Triggered by API Gateway
- Validates security token
- Executes start/stop commands
- Returns HTML response page
- Sends confirmation email

---

## 💰 Cost Estimation (Monthly)

| Service | Estimate | Notes |
|---------|----------|-------|
| **EC2 (t3.micro)** | $5-10 | 1 instance, on-demand |
| **Lambda** | <$1 | Well within free tier |
| **DynamoDB** | <$1 | On-demand, minimal usage |
| **SNS** | <$1 | Email delivery |
| **API Gateway** | <$1 | < 1M requests/month |
| **CloudWatch** | <$1 | Logs included in free tier |
| **Total** | ~$10-15 | Very cost-effective |

---

## 🛠️ Troubleshooting

### Users not receiving emails
1. Check SNS subscriptions - user must confirm
2. Verify SES sender email is verified (not sandbox mode)
3. Check Lambda logs: `aws logs tail /aws/lambda/demo-ec2-notification`
4. Confirm email isn't in spam folder

### Token verification fails
1. Ensure DynamoDB table exists and has items
2. Check token hasn't expired (24h TTL)
3. Verify Lambda control function IAM permissions
4. Check CloudWatch logs for error details

### Instance not starting/stopping
1. Verify instance ID in DynamoDB matches EC2
2. Check security group allows traffic
3. Confirm IAM policy allows ec2:StartInstances / ec2:StopInstances
4. Review CloudWatch Events rule is properly configured

---

## 📖 Documentation

- **Setup Instructions:** See deployment section above
- **Security Considerations:** See security features section
- **Operational Guide:** See operational workflow section
- **API Reference:** Check Lambda function code in Main.tf

---

## 🔄 Future Enhancements

- [ ] Web dashboard for managing multiple instances
- [ ] Reboot instance action
- [ ] Scheduled start/stop policies
- [ ] Cost tracking and reporting
- [ ] Custom webhook integrations
- [ ] Slack/Teams notification alternative to email
- [ ] Multi-region deployment
- [ ] Backup and disaster recovery

---

## 📞 Support

- **Issues:** Open GitHub issue
- **AWS Support:** AWS Premium Support for production deployments
- **Documentation:** See inline comments in Main.tf

---

## 📄 License

MIT License - See LICENSE file

---

**⭐ Found this useful? Give it a star to help others discover this solution!**

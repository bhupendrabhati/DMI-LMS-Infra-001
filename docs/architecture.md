# DMI-LMS Architecture

## Overview

This document describes the architecture of the DMI-LMS development environment deployed on AWS.

## Network Architecture

### VPC Configuration
- **CIDR Block**: 10.0.0.0/16
- **Region**: eu-north-1 (Stockholm)
- **Availability Zones**: Single AZ (eu-north-1a)

### Subnets
- **Public Subnet**: 10.0.1.0/24
  - Contains the EC2 instance
  - Has direct internet access via Internet Gateway
  - Auto-assign public IP enabled

### Internet Gateway
- Provides internet access to the public subnet
- Allows inbound traffic to EC2 (SSH, HTTP)
- Allows outbound traffic from EC2 (package updates, Git clone)

### Route Tables
- Public route table with default route (0.0.0.0/0) pointing to Internet Gateway

### Security Groups

#### EC2 Security Group
- **Inbound**:
  - SSH (22) from anywhere (restrict in production)
  - HTTP (80) from anywhere
- **Outbound**:
  - All traffic allowed

#### Database Security Group
- **Inbound**:
  - MySQL/Aurora (3306) from EC2 Security Group only
- **Outbound**:
  - All traffic allowed

## Compute Architecture

### EC2 Instance
- **Instance Type**: t4g.small (ARM64, Graviton2)
- **AMI**: Ubuntu 22.04 LTS (ARM64)
- **Storage**: 20 GB GP3 EBS volume
- **Network**: Public subnet with Elastic IP

### Software Stack
- **Web Server**: Apache 2.4
- **PHP**: 8.3 with required extensions
- **Application**: Moodle 5.2.1 (MOODLE_502_STABLE branch)
- **Data Directory**: /var/www/dmi_lms_data

### User Data Script
The instance bootstraps itself via user-data.sh which:
1. Updates Ubuntu packages
2. Installs Apache, PHP 8.3, and extensions
3. Installs Git, unzip, jq, AWS CLI
4. Clones Moodle from official repository
5. Sets up directory structure and permissions
6. Configures Apache virtual host
7. Retrieves database credentials from Secrets Manager
8. Configures cron jobs for Moodle

## Database Architecture

### Aurora MySQL Serverless v2
- **Engine**: Aurora MySQL compatible with MySQL 8.0
- **Scaling**: Serverless v2 (automatic scaling based on load)
- **Capacity**: 0.5 to 2 ACUs (Adjustable Capacity Units)
- **Storage**: Automatic storage scaling
- **Backup**: Automated backups enabled (7 days retention)
- **Deletion Protection**: Disabled for DEV environment

### DB Subnet Group
- Uses the public subnet (single AZ for DEV)
- Note: In production, use private subnets across multiple AZs

## Security Architecture

### IAM Roles and Policies

#### EC2 Instance Profile
- **Role**: dmi-lms-dev-ec2-role
- **Permissions**:
  - Secrets Manager: Read access to specific secrets
  - CloudWatch Logs: Create log groups and put log events
  - SSM: Session Manager access (optional)

### Secrets Manager
- **DB Secret**: Stores database credentials (username, password, host, port)
- **Admin Secret**: Stores Moodle admin credentials (created during installation)
- Secrets are encrypted at rest using AWS managed keys
- Access controlled via IAM policies

### Security Best Practices
- No hardcoded credentials in code or user data
- Security groups follow least privilege principle
- Secrets retrieved at runtime via AWS CLI
- SSH access should be restricted to specific IPs in production

## Monitoring Architecture

### CloudWatch
- **Log Group**: /aws/ec2/dmi-lms-dev
- **Alarms**:
  - CPU utilization > 80% for 5 minutes
  - Status check failures

### Logging
- Apache logs to CloudWatch via user data configuration
- Application logs can be configured in Moodle

## Cost Optimization

- **Spot Instances**: Not used (DEV environment needs stability)
- **Graviton2**: t4g instances are ~20% cheaper than x86 equivalents
- **Serverless DB**: Aurora Serverless scales down when not in use
- **Single AZ**: Reduced cost for development environment
- **No NAT Gateway**: Saves ~$32/month per AZ

## Limitations (DEV Environment)

This architecture intentionally omits production features:
- No Application Load Balancer
- No Auto Scaling Group
- No CloudFront CDN
- No WAF
- No EFS for shared storage
- No Redis cache
- No Multi-AZ deployment
- No NAT Gateway (public subnet used)
- No backup automation beyond Aurora native backups

These should be added when promoting to staging/production.
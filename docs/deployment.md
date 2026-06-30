# Deployment Guide

This guide provides step-by-step instructions for deploying the DMI-LMS infrastructure.

## Prerequisites

### AWS CLI Setup

1. Install AWS CLI v2
2. Configure credentials:
aws configure
aws sts get-caller-identity

### Terraform Setup
### Install Terraform >= 1.5:

### Ubuntu/Debian
wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt update && sudo apt install terraform

### Verify
terraform version

### Create SSH key pair in eu-north-1:
aws ec2 create-key-pair \
  --key-name dmi-lms-dev-key \
  --region eu-north-1 \
  --query 'KeyMaterial' \
  --output text > dmi-lms-dev-key.pem

chmod 400 dmi-lms-dev-key.pem

## Step 1: Clone Repository
git clone <repository-url>
cd dmi-lms-infrastructure

## Step 2: Configure Variables
### Navigate to dev environment:
cd envs/dev

### Copy example variables:
cp terraform.tfvars.example terraform.tfvars

### Edit terraform.tfvars with your values:
region          = "eu-north-1"
environment     = "dev"
project         = "dmi-lms"
key_name        = "dmi-lms-dev-key"  # Your SSH key name
vpc_cidr        = "10.0.0.0/16"
subnet_cidr     = "10.0.1.0/24"
instance_type   = "t4g.small"
db_min_capacity = 0.5
db_max_capacity = 2.0

Important: Ensure key_name matches an existing EC2 key pair in eu-north-1.

## Step 3: Initialize Terraform
terraform init

### Expected Output
Initializing modules...
Initializing the backend...
Initializing provider plugins...
- Finding latest version of hashicorp/aws...
- Installing hashicorp/aws vX.X.X...
- Installed hashicorp/aws vX.X.X (signed by HashiCorp)

Terraform has been successfully initialized!

## Step 4: Validate Configuration
terraform validate
### Expected Output
### Success! The configuration is valid.

## Step 5: Review Plan
terraform plan -var-file="terraform.tfvars"

Review the plan carefully. Expected resources:
1 VPC
1 Subnet
1 Internet Gateway
1 Route Table
1 Route Table Association
2 Security Groups
1 Aurora Serverless Cluster
1 DB Subnet Group
2 Secrets Manager Secrets
1 IAM Role
1 IAM Policy
1 Instance Profile
1 EC2 Instance
1 Elastic IP
1 CloudWatch Log Group
1 CloudWatch Alarm

## Step 6: Apply Infrastructure
terraform apply -var-file="terraform.tfvars"

Type yes when prompted.
Deployment takes approximately 10-15 minutes due to:
Aurora cluster provisioning
EC2 instance initialization and software installation

## Step 7: Capture Outputs
### After successful apply, note the outputs:
terraform output

Key outputs:
ec2_public_ip: Use this to access Moodle
ec2_public_dns: Alternative way to access
db_endpoint: Database connection endpoint
ssh_command: Ready-to-use SSH command
moodle_url: Direct URL to Moodle installer


## Step 8: SSH into EC2 Instance
### Use the SSH command from outputs:
ssh -i /path/to/your/key.pem ubuntu@<public-ip>

### Check Apache
sudo systemctl status apache2

### Check PHP
php -v

### Check Moodle directory
ls -la /var/www/html/dmi-lms

### Check data directory
ls -la /var/www/dmi_lms_data

### Verify secrets retrieval
aws secretsmanager get-secret-value --secret-id dmi-lms-dev-db-secret --region eu-north-1


## Step 9: Complete Moodle Installation
### Option A: Web Installer (Recommended)
1. Open browser and navigate to:
http://<public-ip>/dmi-lms/install.php

2. Follow the installation wizard:
Language: English
Confirm requirements (should all pass)
Database driver: Improved MySQL (native/mysqli)
Database host: Use value from db_endpoint output
Database name: moodle
Database user: Retrieved from Secrets Manager
Database password: Retrieved from Secrets Manager
Tables prefix: mdl_
Site settings: Configure as needed

3. Create admin account

### Option B: Command Line Installation
### From the EC2 instance:
### Retrieve database credentials
DB_CREDS=$(aws secretsmanager get-secret-value \
  --secret-id dmi-lms-dev-db-secret \
  --region eu-north-1 \
  --query 'SecretString' \
  --output text)

DB_HOST=$(echo $DB_CREDS | jq -r '.host')
DB_USER=$(echo $DB_CREDS | jq -r '.username')
DB_PASS=$(echo $DB_CREDS | jq -r '.password')

### Run Moodle CLI installer
sudo -u www-data php /var/www/html/dmi-lms/admin/cli/install_database.php \
  --agree-license \
  --fullname="DMI Learning Management System" \
  --shortname="DMI-LMS" \
  --summary="Development environment for DMI LMS" \
  --adminuser=admin \
  --adminpass="YourSecurePassword123!" \
  --adminemail="admin@dmi.example.com"

## Step 10: Verify Deployment
### Apache
curl http://localhost/dmi-lms/
### Should return HTML content.

### PHP
php -r "echo phpversion();"
### Should return 8.3.x.

### Database Connection
mysql -h <db-endpoint> -u <db-user> -p'<db-password>' -e "SHOW DATABASES;"
### Should show moodle database.

### Moodle Cron
### Verify cron is configured:
crontab -l
### Should show Moodle cron entry.

## Post-Deployment Tasks
1. Restrict SSH Access: Update security group to allow SSH only from your IP
2. Enable HTTPS: Configure SSL certificate (Let's Encrypt or ACM)
3. Configure Backup: Set up automated backups for Moodle data directory
4. Monitor Logs: Check CloudWatch logs for any errors
5. Test Performance: Verify the application meets performance requirements

## Troubleshooting
If deployment fails, see troubleshooting.md

## Cleanup
### To destroy the infrastructure:
terraform destroy -var-file="terraform.tfvars"
### Type yes when prompted.
### Note: This will delete all resources including the database. Ensure you have backups if needed.




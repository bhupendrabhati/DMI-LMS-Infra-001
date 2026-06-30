# Validation Checklist

Use this checklist to validate the DMI-LMS infrastructure after deployment.

## Infrastructure Validation

### EC2 Instance
- [ ] Instance is in "running" state
- [ ] Instance type is t4g.small
- [ ] Instance is in eu-north-1a availability zone
- [ ] Instance has public IP address
- [ ] Instance has Elastic IP attached (if configured)
- [ ] Security group allows SSH (22) and HTTP (80)
- [ ] IAM instance profile is attached
- [ ] Tags are correctly applied:
  - [ ] Project: dmi-lms
  - [ ] Environment: dev
  - [ ] ManagedBy: terraform
  - [ ] Owner: dmi-devops-team

### Networking
- [ ] VPC exists with correct CIDR (10.0.0.0/16)
- [ ] Public subnet exists with correct CIDR (10.0.1.0/24)
- [ ] Internet Gateway is attached to VPC
- [ ] Route table has default route to IGW
- [ ] Subnet is associated with route table
- [ ] Security groups are properly configured

### Database
- [ ] Aurora cluster is in "available" state
- [ ] Cluster engine is aurora-mysql
- [ ] Serverless v2 scaling is enabled
- [ ] Min/max capacity are set correctly
- [ ] DB subnet group exists
- [ ] Database security group allows traffic from EC2
- [ ] Automated backups are enabled
- [ ] Tags are correctly applied

### Secrets Manager
- [ ] DB secret exists and is accessible
- [ ] Admin secret exists and is accessible
- [ ] Secrets contain valid JSON with required fields
- [ ] IAM policy allows EC2 to read secrets
- [ ] Secrets are encrypted at rest

### IAM
- [ ] IAM role exists with correct trust policy
- [ ] IAM policy grants least privilege access
- [ ] Instance profile is created and attached to role
- [ ] EC2 instance uses the instance profile

### Monitoring
- [ ] CloudWatch log group exists
- [ ] CloudWatch alarm is created
- [ ] Alarm actions are configured (if SNS topic provided)

## Application Validation

### SSH Access
- [ ] Can SSH into instance using provided key
- [ ] SSH command from Terraform output works
- [ ] Connection is established without errors

### System Packages
- [ ] Ubuntu 22.04 is installed

lsb_release -a

### Apache is installed and running
sudo systemctl status apache2

### PHP 8.3 is installed
php -v

### Required PHP extensions are enabled
php -m | grep -E "mysqli|xml|curl|gd|intl|soap|zip|mbstring|tokenizer"

### Git is installed
git --version

### AWS CLI is installed
aws --version

### jq is installed
jq --version

### Moodle Installation
1. Moodle directory exists at /var/www/html/dmi-lms
ls -la /var/www/html/dmi-lms

2. Moodle version is 5.2.1 (MOODLE_502_STABLE)
cat /var/www/html/dmi-lms/version.php

3. Data directory exists at /var/www/dmi_lms_data
ls -la /var/www/dmi_lms_data

4. Correct ownership (www-data:www-data)
stat -c '%U:%G' /var/www/html/dmi-lms
stat -c '%U:%G' /var/www/dmi_lms_data

5. Correct permissions
ls -ld /var/www/html/dmi-lms
ls -ld /var/www/dmi_lms_data

### Apache Configuration
1. Virtual host configuration exists
cat /etc/apache2/sites-available/dmi-lms.conf

2. Site is enabled
ls -la /etc/apache2/sites-enabled/dmi-lms.conf

3. mod_rewrite is enabled
apache2ctl -M | grep rewrite

4. Apache configuration test passes
sudo apachectl configtest

### Database Connection
1. Can retrieve database credentials from Secrets Manager
aws secretsmanager get-secret-value \
  --secret-id dmi-lms-dev-db-secret \
  --region eu-north-1

2. Can connect to database from EC2
mysql -h <endpoint> -u <username> -p'<password>' -e "SHOW DATABASES;"

3. Moodle database exists (after installation)
mysql -h <endpoint> -u <username> -p'<password>' -e "USE moodle; SHOW TABLES;"

### Cron Configuration
1. Cron daemon is running
sudo systemctl status cron

2. Moodle cron job is configured
crontab -l

3. Cron job runs every minute
4. Manual cron execution works
sudo -u www-data php /var/www/html/dmi-lms/admin/cli/cron.php


### Web Access
1. Can access Moodle from browser
http://<public-ip>/dmi-lms/

2. Apache serves pages correctly
curl -I http://localhost/dmi-lms/

3. PHP files are executed (not downloaded)
curl http://localhost/dmi-lms/version.php

4. Moodle installer is accessible
http://<public-ip>/dmi-lms/install.php

### Security Validation
1. No hardcoded passwords in user data
2. Secrets are retrieved dynamically
3. Security groups follow least privilege
4. SSH access is restricted (in production)
5. Database is not publicly accessible

### Performance Validation
1. Page load time is acceptable (< 3 seconds)
2. CPU utilization is normal (< 50%)
3. Memory usage is normal (< 80%)
4. Database connections are stable

### Automated Validation Script
**Create and run this script on the EC2 instance**:

```bash
#!/bin/bash

echo "=== DMI-LMS Validation ==="
echo ""

# Check Apache
echo "1. Apache Status:"
sudo systemctl is-active apache2 && echo "✓ Apache is running" || echo "✗ Apache is NOT running"

# Check PHP
echo ""
echo "2. PHP Version:"
php -v | head -n 1

# Check Moodle directory
echo ""
echo "3. Moodle Directory:"
[ -d "/var/www/html/dmi-lms" ] && echo "✓ Moodle directory exists" || echo "✗ Moodle directory missing"

# Check data directory
echo ""
echo "4. Data Directory:"
[ -d "/var/www/dmi_lms_data" ] && echo "✓ Data directory exists" || echo "✗ Data directory missing"

# Check permissions
echo ""
echo "5. Permissions:"
stat -c '%U:%G %a' /var/www/html/dmi-lms
stat -c '%U:%G %a' /var/www/dmi_lms_data

# Check secrets
echo ""
echo "6. Secrets Manager:"
aws secretsmanager get-secret-value \
  --secret-id dmi-lms-dev-db-secret \
  --region eu-north-1 \
  --query 'Name' \
  --output text && echo "✓ Can access secrets" || echo "✗ Cannot access secrets"

# Check cron
echo ""
echo "7. Cron Jobs:"
crontab -l | grep -q "cron.php" && echo "✓ Moodle cron configured" || echo "✗ Moodle cron NOT configured"

# Check database connectivity
echo ""
echo "8. Database Connection:"
DB_CREDS=$(aws secretsmanager get-secret-value \
  --secret-id dmi-lms-dev-db-secret \
  --region eu-north-1 \
  --query 'SecretString' \
  --output text)
DB_HOST=$(echo $DB_CREDS | jq -r '.host')
DB_USER=$(echo $DB_CREDS | jq -r '.username')
DB_PASS=$(echo $DB_CREDS | jq -r '.password')

mysql -h "$DB_HOST" -u "$DB_USER" -p"$DB_PASS" -e "SELECT 1;" > /dev/null 2>&1 && \
  echo "✓ Database connection successful" || \
  echo "✗ Database connection failed"

echo ""
echo "=== Validation Complete ==="
```

### Sign-off
Once all checks pass, the infrastructure is ready for use.
Validator: _________________
Date: ______________________
Status: □ PASS □ FAIL


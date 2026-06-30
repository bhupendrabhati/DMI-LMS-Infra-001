# Troubleshooting Guide
Common issues and solutions for DMI-LMS infrastructure.

## Terraform Issues :

### 1.Error: Provider configuration not present
**Problem**: Backend configuration mismatch.

**Solution**:
```bash
rm -rf .terraform
terraform init
```

### 2.Error: Invalid AMI ID
**Problem**: The Ubuntu 22.04 ARM64 AMI ID is incorrect or not available in eu-north-1.
**Solution**: Find the correct AMI:

```bash
aws ec2 describe-images \
  --owners 099720109477 \
  --filters "Name=name,Values=ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-arm64-server-*" \
  --query 'sort_by(Images, &CreationDate)[-1].ImageId' \
  --region eu-north-1
```

### Update the AMI in modules/compute/variables.tf or use a data source.

### 3.Error: Key pair does not exist
**Problem**: The specified key_name doesn't exist in eu-north-1.
**Solution**:
```bash
# List existing key pairs
aws ec2 describe-key-pairs --region eu-north-1

# Create new key pair
aws ec2 create-key-pair \
  --key-name dmi-lms-dev-key \
  --region eu-north-1 \
  --query 'KeyMaterial' \
  --output text > dmi-lms-dev-key.pem

chmod 400 dmi-lms-dev-key.pem
```

### 4.Error: Insufficient capacity for Aurora Serverless
**Problem**: Aurora Serverless v2 capacity range is invalid.
**Solution**: Ensure min_capacity <= max_capacity and both are valid values (0.5, 1, 2, 4, 8, 16, 32, 64, 128, 192, 256, 384).

## EC2 Issues :

### Instance stuck in "initializing" state
**Problem**: User data script is taking too long or has errors.
**Solution**:
1. Check system log in EC2 console
2. SSH into instance and check:
```bash
sudo cat /var/log/cloud-init-output.log
sudo cat /var/log/cloud-init.log
```

### Cannot SSH into instance
**Problem**: SSH connection refused or times out.
**Solutions**:
1. Verify security group allows SSH (port 22) from your IP
2. Check instance is in running state
3. Verify key pair permissions:
```bash
chmod 400 your-key.pem
```
4. Check instance has public IP:
```bash
terraform output ec2_public_ip
```

### Apache not starting
**Problem**: Apache service failed to start.
**Solution**:
```bash
sudo systemctl status apache2
sudo journalctl -u apache2 -f
sudo apachectl configtest
```
### Check for port conflicts or configuration errors.

### PHP not working
**Problem**: PHP files are downloaded instead of executed.
**Solution**:
1. Verify PHP module is enabled:
```bash
apache2ctl -M | grep php
```

2. Check Apache configuration:
```bash
sudo cat /etc/apache2/sites-available/dmi-lms.conf
```

3. Restart Apache:
```bash
sudo systemctl restart apache2
```

## Database Issues
### Cannot connect to Aurora
**Problem**: Connection timeout or access denied.
**Solutions**:
1. Verify database security group allows traffic from EC2 security group
2. Check Aurora cluster status in RDS console
3. Verify credentials from Secrets Manager:
```bash
aws secretsmanager get-secret-value \
  --secret-id dmi-lms-dev-db-secret \
  --region eu-north-1
```
4. Test connection from EC2:
```bash
mysql -h <endpoint> -u <username> -p'<password>' -e "SELECT 1;"
```

## Aurora cluster not creating
**Problem**: Cluster creation fails or hangs.
**Solution**:
1. Check RDS events in AWS console
2. Verify subnet has enough IP addresses
3. Check service quotas for Aurora in eu-north-1
4. Review CloudWatch logs for errors

## Moodle Issues
### White screen or 500 error
**Problem**: Moodle fails to load.
**Solutions**:
1. Check Apache error logs:
```bash
sudo tail -f /var/log/apache2/error.log
```
2. Verify file permissions:
```bash
sudo chown -R www-data:www-data /var/www/html/dmi-lms
sudo chown -R www-data:www-data /var/www/dmi_lms_data
```
3. Check PHP requirements:
```bash
php /var/www/html/dmi-lms/admin/cli/check_requirements.php
```

## Database connection error during installation
**Problem**: Moodle cannot connect to database.
**Solution**:
1. Verify database endpoint is correct
2. Check database user has proper permissions
3. Ensure database security group allows connections
4. Test connection manually:
```bash
mysql -h <endpoint> -u <username> -p
```

## Cron not running
**Problem**: Moodle cron job is not executing.
**Solution**:
1. Verify cron is installed:
```bash
which cron
```
2. Check crontab:
```bash
crontab -l
```
3. Manually run cron to test:
```bash
sudo -u www-data php /var/www/html/dmi-lms/admin/cli/cron.php
```
4. Check cron logs:
```bash
grep CRON /var/log/syslog
```

## Permissions Issues
### Permission denied errors
**Problem**: Files or directories have incorrect ownership.
**Solution**:
```bash
# Fix Moodle directory
sudo chown -R www-data:www-data /var/www/html/dmi-lms
sudo chmod -R 755 /var/www/html/dmi-lms

# Fix data directory
sudo chown -R www-data:www-data /var/www/dmi_lms_data
sudo chmod -R 750 /var/www/dmi_lms_data
```

## Networking Issues
### Cannot access Moodle from browser
**Problem**: HTTP connection fails.
**Solutions**:
1. Verify security group allows HTTP (port 80) from your IP or 0.0.0.0/0
2. Check instance has public IP
3. Test from EC2 itself:
```bash
curl http://localhost/dmi-lms/
```
4. Check Apache is listening:
```bash
sudo ss -tlnp | grep :80
```

## Secrets Manager Issues
### Cannot retrieve secrets
**Problem**: AWS CLI command to get secrets fails.
**Solutions**:
1. Verify IAM role has proper permissions
2. Check instance profile is attached:
```bash
curl http://169.254.169.254/latest/meta-data/iam/info
```
3. Test secret retrieval:
```bash
aws secretsmanager get-secret-value \
  --secret-id dmi-lms-dev-db-secret \
  --region eu-north-1
```
4. Check CloudTrail for access denied errors.

## Performance Issues
### Slow page loads
**Problem**: Moodle is slow to respond.
**Solutions**:
1. Check CPU utilization in CloudWatch
2. Verify Aurora capacity is sufficient
3. Enable OPcache in PHP:
```bash
sudo nano /etc/php/8.3/apache2/conf.d/10-opcache.ini
```
4. Consider upgrading instance type

## High memory usage
**Problem**: Instance runs out of memory.
**Solutions**:
1. Check memory usage:
```bash
free -h
```
2. Add swap space:
```bash
sudo fallocate -l 2G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile
```
3. Consider upgrading to larger instance type

## Getting Help
### If issues persist:
1. Check CloudWatch logs for detailed error messages
2. Review AWS Console for resource status
3. Examine Terraform state:
```bash
terraform state list
terraform show
```
4. Enable debug logging:
```bash
export TF_LOG=DEBUG
terraform apply
```

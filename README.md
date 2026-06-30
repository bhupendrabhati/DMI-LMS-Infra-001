# DMI-LMS Infrastructure

Production-ready Terraform infrastructure for deploying Moodle LMS 5.2.1 on AWS.

## Architecture

This infrastructure deploys a single-AZ development environment in `eu-north-1` consisting of:

- **VPC**: Isolated network with public subnet
- **EC2**: Ubuntu 22.04 ARM64 (t4g.small) running Apache, PHP 8.3, and Moodle
- **Aurora MySQL Serverless v2**: Managed database service
- **Secrets Manager**: Secure storage for database credentials
- **IAM**: Least-privilege roles and policies
- **CloudWatch**: Monitoring and logging

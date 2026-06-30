# DMI-LMS Infrastructure Execution Guide

This guide provides step-by-step instructions to deploy, test, and manage the DMI-LMS infrastructure on AWS.

## 1. Prerequisites

Before starting, ensure you have the following installed and configured:

*   **AWS CLI**: Configured with credentials that have permissions to create VPC, EC2, RDS, IAM, and Secrets Manager resources.
    ```bash
    aws configure
    aws sts get-caller-identity
    ```
*   **Terraform**: Version 1.5 or higher.
    ```bash
    terraform version
    ```
*   **SSH Key Pair**: You must have an EC2 key pair created in the `eu-north-1` region.
    *   If you don't have one, create it now:
        ```bash
        aws ec2 create-key-pair \
          --key-name dmi-lms-dev-key \
          --region eu-north-1 \
          --query 'KeyMaterial' \
          --output text > dmi-lms-dev-key.pem
        
        chmod 400 dmi-lms-dev-key.pem
        ```

## 2. Configuration Setup

1.  Navigate to the development environment directory:
    ```bash
    cd envs/dev
    ```

2.  Create your local variable file from the example:
    ```bash
    cp terraform.tfvars.example terraform.tfvars
    ```

3.  Edit `terraform.tfvars` to match your environment:
    ```bash
    vi terraform.tfvars
    ```
    
    **Required Changes:**
    *   `key_name`: Ensure this matches the name of your existing SSH key in `eu-north-1`.
    *   `allowed_ssh_cidrs`: For security, replace `["0.0.0.0/0"]` with your specific public IP address (e.g., `["203.0.113.5/32"]`).

    **To save the file and exit**:
    ```bash
    esc : wq enter
    ```

## 3. Initialize and Validate

Run the following commands inside the `envs/dev` directory:

1.  **Initialize Terraform** (downloads providers and modules):
    ```bash
    terraform init
    ```

2.  **Validate Configuration** (checks for syntax errors):
    ```bash
    terraform validate
    ```
    *Expected Output:* `Success! The configuration is valid.`

3.  **Format Code** (ensures consistent styling):
    ```bash
    terraform fmt -recursive
    ```

## 4. Deploy Infrastructure

1.  **Review the Plan** (see what resources will be created):
    ```bash
    terraform plan -var-file="terraform.tfvars"
    ```
    *Check that ~20 resources are being added.*

2.  **Apply the Configuration**:
    ```bash
    terraform apply -var-file="terraform.tfvars"
    ```
    Type `yes` when prompted.

    ⏳ **Deployment Time:** This process typically takes **10–15 minutes**.
    *   Aurora Serverless v2 provisioning is the longest step.
    *   The EC2 instance will run a user-data script to install Apache, PHP, and Moodle.

## 5. Post-Deployment Verification

Once `terraform apply` completes successfully, you will see a list of outputs.

### A. Connect via SSH
**Use the provided SSH command from the output**:
```bash
ssh -i /path/to/your/dmi-lms-dev-key.pem ubuntu@<EC2_PUBLIC_IP>
```

### B. Verify Services
Inside the EC2 instance, run these checks:
1.  **Check Apache Status**:
    ```bash
    sudo systemctl status apache2
    ```

2. **Check PHP**:
    ```bash
    php -v
    ```

3. **Check Moodle directory & version**:
    ```bash
    ls -la /var/www/html/dmi-lms
    ls -la /var/www/html/dmi-lms/version.php
    ```

4. **Check data directory**:
    ```bash
    ls -la /var/www/dmi_lms_data
    ```

5. **Verify secrets retrieval**:
    ```bash
    aws secretsmanager get-secret-value --secret-id dmi-lms-dev-db-secret --region eu-north-1
    ```

6. **Check Data logs**:
    ```bash
    grep "Database credentials retrieved" /var/log/user-data.log
    ```

### C. Access Moodle Web Interface
1. Copy the moodle_url from the Terraform outputs.
2. Open it in your browser: http://<EC2_PUBLIC_IP>/dmi-lms/
3. You should see the Moodle Installation Wizard.

## 6. Complete Moodle Setup
1. Click Next through the language and requirements checks.

2. Database Driver: Select Improved MySQL (native/mysqli).

3. Database Settings:
```bash
    (a) Host: Copy the db_endpoint from Terraform outputs.
    (b) Name: moodle
    (c) User & Password:
        (i)   Go to AWS Console → Secrets Manager.
        (ii)  Find the secret named dmi-lms-dev-db-secret.
        (iii) Click Retrieve secret value.
        (iv)  Copy the username and password from the JSON.
```

4. Admin Account: Create your admin username and password.

5. Finish the setup.

## 7. Cleanup (Destroy)
**To avoid ongoing AWS charges, destroy the infrastructure when finished**:
1. Navigate to envs/dev.

2. Run:
    ```bash
    terraform destroy -var-file="terraform.tfvars"
    ```

3. Type **_"yes"_** when prompted.

## Troubleshooting
1. "Key pair does not exist": Verify the key_name in terraform.tfvars matches a key in eu-north-1.
2. "Timeout waiting for Aurora": Aurora Serverless can take up to 15 minutes. If it fails, wait 10 minutes and run terraform apply again.
3. "White Screen" on Moodle: Usually a permission issue. SSH into the instance and run:
    ```bash
    sudo chown -R www-data:www-data /var/www/html/dmi-lms
    sudo chown -R www-data:www-data /var/www/dmi_lms_data
    ```

4. "Cannot connect to Database": Ensure you are using the correct endpoint and credentials from Secrets Manager. Check that the EC2 Security Group allows outbound traffic and the DB Security Group allows inbound from the EC2 Security Group.


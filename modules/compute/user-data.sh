#!/bin/bash
set -e

# DMI-LMS User Data Script
# This script bootstraps the EC2 instance with Moodle LMS

# Variables (passed from Terraform)
MOODLE_BRANCH="${moodle_branch}"
MOODLE_DIRECTORY="${moodle_directory}"
DB_SECRET_ARN="${db_secret_arn}"
REGION="${region}"

# Logging
exec > >(tee /var/log/user-data.log) 2>&1
echo "Starting DMI-LMS user data script at $(date)"

# Update system packages
echo "Updating system packages..."
apt-get update -y
apt-get upgrade -y
apt-get dist-upgrade -y

# Install required packages
echo "Installing required packages..."
DEBIAN_FRONTEND=noninteractive apt-get install -y \
    apache2 \
    git \
    unzip \
    jq \
    curl \
    wget \
    mysql-client \
    cron

# Install PHP 8.3 and extensions
echo "Installing PHP 8.3..."
apt-get install -y software-properties-common
add-apt-repository ppa:ondrej/php -y
apt-get update -y
DEBIAN_FRONTEND=noninteractive apt-get install -y \
    php8.3 \
    php8.3-cli \
    php8.3-common \
    php8.3-mysql \
    php8.3-xml \
    php8.3-curl \
    php8.3-gd \
    php8.3-intl \
    php8.3-soap \
    php8.3-zip \
    php8.3-mbstring \
    php8.3-tokenizer \
    php8.3-json \
    libapache2-mod-php8.3

# Install AWS CLI
echo "Installing AWS CLI..."
curl "https://awscli.amazonaws.com/awscli-exe-linux-aarch64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
./aws/install
rm -rf aws awscliv2.zip

# Enable Apache modules
echo "Enabling Apache modules..."
a2enmod rewrite
a2enmod headers

# Create Moodle directory
echo "Setting up Moodle directories..."
mkdir -p /var/www/html/${MOODLE_DIRECTORY}
mkdir -p /var/www/${MOODLE_DIRECTORY}_data

# Clone Moodle
echo "Cloning Moodle from Git..."
cd /var/www/html/${MOODLE_DIRECTORY}
git clone --branch ${MOODLE_BRANCH} --depth 1 https://github.com/moodle/moodle.git .

# Set permissions
echo "Setting permissions..."
chown -R www-data:www-data /var/www/html/${MOODLE_DIRECTORY}
chown -R www-data:www-data /var/www/${MOODLE_DIRECTORY}_data
chmod -R 755 /var/www/html/${MOODLE_DIRECTORY}
chmod -R 750 /var/www/${MOODLE_DIRECTORY}_data

# Configure Apache Virtual Host
echo "Configuring Apache virtual host..."
cat > /etc/apache2/sites-available/${MOODLE_DIRECTORY}.conf << EOF
<VirtualHost *:80>
    ServerAdmin webmaster@localhost
    DocumentRoot /var/www/html/${MOODLE_DIRECTORY}
    ServerName localhost

    <Directory /var/www/html/${MOODLE_DIRECTORY}>
        Options Indexes FollowSymLinks
        AllowOverride All
        Require all granted
    </Directory>

    ErrorLog \${APACHE_LOG_DIR}/${MOODLE_DIRECTORY}-error.log
    CustomLog \${APACHE_LOG_DIR}/${MOODLE_DIRECTORY}-access.log combined
</VirtualHost>
EOF

# Enable the site and disable default
a2ensite ${MOODLE_DIRECTORY}.conf
a2dissite 000-default.conf

# Configure PHP
echo "Configuring PHP..."
cat > /etc/php/8.3/apache2/conf.d/99-dmi-lms.ini << EOF
memory_limit = 256M
max_execution_time = 300
max_input_vars = 5000
post_max_size = 50M
upload_max_filesize = 50M
date.timezone = UTC
opcache.enable = 1
opcache.memory_consumption = 128
opcache.max_accelerated_files = 10000
opcache.revalidate_freq = 60
EOF

# Restart Apache
echo "Restarting Apache..."
systemctl restart apache2
systemctl enable apache2

# Retrieve database credentials from Secrets Manager
echo "Retrieving database credentials from Secrets Manager..."
DB_CREDS=$(aws secretsmanager get-secret-value \
    --secret-id ${DB_SECRET_ARN} \
    --region ${REGION} \
    --query 'SecretString' \
    --output text)

DB_HOST=$(echo $DB_CREDS | jq -r '.host // empty')
DB_PORT=$(echo $DB_CREDS | jq -r '.port // 3306')
DB_USERNAME=$(echo $DB_CREDS | jq -r '.username // empty')
DB_PASSWORD=$(echo $DB_CREDS | jq -r '.password // empty')

# If Aurora hasn't created the secret yet, wait and retry
RETRIES=0
MAX_RETRIES=30
while [ -z "$DB_HOST" ] && [ $RETRIES -lt $MAX_RETRIES ]; do
    echo "Waiting for database credentials... (attempt $((RETRIES+1))/$MAX_RETRIES)"
    sleep 10
    DB_CREDS=$(aws secretsmanager get-secret-value \
        --secret-id ${DB_SECRET_ARN} \
        --region ${REGION} \
        --query 'SecretString' \
        --output text 2>/dev/null || echo "")
    DB_HOST=$(echo $DB_CREDS | jq -r '.host // empty')
    RETRIES=$((RETRIES+1))
done

if [ -z "$DB_HOST" ]; then
    echo "ERROR: Failed to retrieve database credentials after $MAX_RETRIES attempts"
    exit 1
fi

echo "Database credentials retrieved successfully"

# Configure Moodle cron job
echo "Configuring Moodle cron..."
(crontab -l 2>/dev/null; echo "* * * * * sudo -u www-data /usr/bin/php /var/www/html/${MOODLE_DIRECTORY}/admin/cli/cron.php > /dev/null") | crontab -
systemctl restart cron
systemctl enable cron

# Create Moodle config directory
mkdir -p /var/www/html/${MOODLE_DIRECTORY}/config

# Log completion
echo "DMI-LMS user data script completed successfully at $(date)"
echo "Moodle is installed at: /var/www/html/${MOODLE_DIRECTORY}"
echo "Moodle data directory: /var/www/${MOODLE_DIRECTORY}_data"
echo "Access Moodle at: http://$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4)/${MOODLE_DIRECTORY}/"
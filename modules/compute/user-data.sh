#!/bin/bash
set -e

# DMI-LMS User Data Script
# This script bootstraps the EC2 instance with Moodle LMS
# Runs once on first boot (user_data is replaced via lifecycle ignore_changes)
#
# TEMPLATE NOTE: Terraform's templatefile() replaces lowercase vars below.
# Bash-only variables (DB_CREDS, DB_USERNAME, etc.) use dollar-dollar-brace
# escaping so Terraform passes them through for the shell to evaluate.

# Variables passed from Terraform via templatefile
MOODLE_BRANCH="${moodle_branch}"
MOODLE_DIRECTORY="${moodle_directory}"
DB_SECRET_ARN="${db_secret_arn}"
REGION="${region}"
DB_ENDPOINT="${db_endpoint}"
DB_PORT="${db_port}"
DATA_DIRECTORY="${data_directory}"

# Logging
exec > >(tee /var/log/user-data.log) 2>&1
echo "Starting DMI-LMS user data script at $(date)"

# Update system packages (upgrade only, NOT dist-upgrade to avoid kernel prompts)
echo "Updating system packages..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get upgrade -y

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
    libapache2-mod-php8.3

# Install AWS CLI
echo "Installing AWS CLI..."
#curl "https://awscli.amazonaws.com/awscli-exe-linux-aarch64.zip" -o "awscliv2.zip"
#unzip awscliv2.zip
#./aws/install
#rm -rf aws awscliv2.zip

if ! command -v aws >/dev/null 2>&1; then
    curl "https://awscli.amazonaws.com/awscli-exe-linux-aarch64.zip" -o awscliv2.zip
    unzip awscliv2.zip
    ./aws/install
    rm -rf aws awscliv2.zip
else
    echo "AWS CLI already installed. Skipping."
fi


# Enable Apache modules
echo "Enabling Apache modules..."
a2enmod rewrite
a2enmod headers

# Create Moodle directories
echo "Setting up Moodle directories..."
mkdir -p "/var/www/html/${MOODLE_DIRECTORY}"
mkdir -p "/var/www/${DATA_DIRECTORY}"

# Clone Moodle (idempotent: skip if .git already exists)
echo "Cloning Moodle from Git..."
cd "/var/www/html/${MOODLE_DIRECTORY}"
if [ ! -d ".git" ]; then
    git clone --branch "${MOODLE_BRANCH}" --depth 1 https://github.com/moodle/moodle.git .
else
    echo "Moodle already cloned, skipping clone step."
fi

# Set permissions
echo "Setting permissions..."
chown -R www-data:www-data "/var/www/html/${MOODLE_DIRECTORY}"
chown -R www-data:www-data "/var/www/${DATA_DIRECTORY}"
chmod -R 755 "/var/www/html/${MOODLE_DIRECTORY}"
chmod -R 750 "/var/www/${DATA_DIRECTORY}"

# Configure Apache Virtual Host
echo "Configuring Apache virtual host..."
cat > "/etc/apache2/sites-available/${MOODLE_DIRECTORY}.conf" <<APACHEEOF
<VirtualHost *:80>
    ServerAdmin webmaster@localhost
    DocumentRoot /var/www/html/${MOODLE_DIRECTORY}
    ServerName localhost

    <Directory /var/www/html/${MOODLE_DIRECTORY}>
        Options Indexes FollowSymLinks
        AllowOverride All
        Require all granted
    </Directory>

    ErrorLog $${APACHE_LOG_DIR}/${MOODLE_DIRECTORY}-error.log
    CustomLog $${APACHE_LOG_DIR}/${MOODLE_DIRECTORY}-access.log combined
</VirtualHost>
APACHEEOF

# Enable the site and disable default
a2ensite "${MOODLE_DIRECTORY}.conf"
a2dissite 000-default.conf

# Configure PHP
echo "Configuring PHP..."
cat > /etc/php/8.3/apache2/conf.d/99-dmi-lms.ini << 'PHPEOF'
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
PHPEOF

# Restart Apache
echo "Restarting Apache..."
systemctl restart apache2
systemctl enable apache2

# Retrieve database credentials from Secrets Manager
# Note: The secret is managed by Aurora (manage_master_user_password = true).
# It contains username and password. Host/port come from Terraform variables.
echo "Retrieving database credentials from Secrets Manager..."
DB_CREDS="$(aws secretsmanager get-secret-value \
    --secret-id "${DB_SECRET_ARN}" \
    --region "${REGION}" \
    --query 'SecretString' \
    --output text 2>/dev/null || echo "")"

DB_USERNAME="$(echo "$${DB_CREDS}" | jq -r '.username // empty')"
DB_PASSWORD="$(echo "$${DB_CREDS}" | jq -r '.password // empty')"

# If Aurora hasn't created the secret yet, wait and retry
RETRIES=0
MAX_RETRIES=30
while [ -z "$${DB_USERNAME}" ] && [ "$${RETRIES}" -lt "$${MAX_RETRIES}" ]; do
    echo "Waiting for database credentials... (attempt $((RETRIES+1))/$${MAX_RETRIES})"
    sleep 10
    DB_CREDS="$(aws secretsmanager get-secret-value \
        --secret-id "${DB_SECRET_ARN}" \
        --region "${REGION}" \
        --query 'SecretString' \
        --output text 2>/dev/null || echo "")"
    DB_USERNAME="$(echo "$${DB_CREDS}" | jq -r '.username // empty')"
    DB_PASSWORD="$(echo "$${DB_CREDS}" | jq -r '.password // empty')"
    RETRIES=$((RETRIES+1))
done

if [ -z "$${DB_USERNAME}" ]; then
    echo "ERROR: Failed to retrieve database credentials after $${MAX_RETRIES} attempts"
    exit 1
fi

echo "Database credentials retrieved successfully"

# Wait for Aurora cluster to be reachable (separate from secret retrieval)
echo "Waiting for database to be reachable..."
for i in $(seq 1 30); do
    if mysqladmin ping -h "${DB_ENDPOINT}" --silent 2>/dev/null; then
        echo "Database is reachable."
        break
    fi
    echo "Database not reachable yet... (attempt $${i}/30)"
    sleep 10
done

# Generate Moodle config.php
echo "Generating Moodle config.php..."
cat > "/var/www/html/${MOODLE_DIRECTORY}/config.php" << 'MOODLECFG'
<?php  // Moodle configuration file
unset($CFG);
global $CFG;
$CFG = new stdClass();

$CFG->dbtype    = 'mysqli';
$CFG->dblibrary = 'native';
$CFG->dbhost    = 'DBHOST_PLACEHOLDER';
$CFG->dbname    = 'moodle';
$CFG->dbuser    = 'DBUSER_PLACEHOLDER';
$CFG->dbpass    = 'DBPASS_PLACEHOLDER';
$CFG->prefix    = 'mdl_';
$CFG->dboptions = ['dbport' => DBPORT_PLACEHOLDER];

$CFG->wwwroot   = 'http://localhost/' . DIR_PLACEHOLDER;
$CFG->dataroot  = '/var/www/' . DATADIR_PLACEHOLDER;
$CFG->admin     = 'admin';

$CFG->directorypermissions = 02777;

require_once(__DIR__ . '/lib/setup.php');
MOODLECFG

# Substitute placeholders with actual values
# (sed with | delimiter avoids issues with / in values like db endpoint)
sed -i "s|DBHOST_PLACEHOLDER|${DB_ENDPOINT}|g" "/var/www/html/${MOODLE_DIRECTORY}/config.php"
sed -i "s|DBPORT_PLACEHOLDER|${DB_PORT}|g" "/var/www/html/${MOODLE_DIRECTORY}/config.php"
sed -i "s|DBUSER_PLACEHOLDER|$${DB_USERNAME}|g" "/var/www/html/${MOODLE_DIRECTORY}/config.php"
sed -i "s|DBPASS_PLACEHOLDER|$${DB_PASSWORD}|g" "/var/www/html/${MOODLE_DIRECTORY}/config.php"
sed -i "s|DIR_PLACEHOLDER|${MOODLE_DIRECTORY}|g" "/var/www/html/${MOODLE_DIRECTORY}/config.php"
sed -i "s|DATADIR_PLACEHOLDER|${DATA_DIRECTORY}|g" "/var/www/html/${MOODLE_DIRECTORY}/config.php"

chown www-data:www-data "/var/www/html/${MOODLE_DIRECTORY}/config.php"
chmod 640 "/var/www/html/${MOODLE_DIRECTORY}/config.php"

echo "config.php generated successfully"

# Configure Moodle cron job (idempotent: removes duplicate entries)
echo "Configuring Moodle cron..."
CRON_LINE="* * * * * sudo -u www-data /usr/bin/php /var/www/html/${MOODLE_DIRECTORY}/admin/cli/cron.php > /dev/null"
(crontab -l 2>/dev/null | grep -vF "admin/cli/cron.php"; echo "$${CRON_LINE}") | crontab -
systemctl restart cron
systemctl enable cron

# Log completion
echo "DMI-LMS user data script completed successfully at $(date)"
echo "Moodle is installed at: /var/www/html/${MOODLE_DIRECTORY}"
echo "Moodle data directory: /var/www/${DATA_DIRECTORY}"

# Retrieve public IP using IMDSv2 (token required since http_tokens = "required")
TOKEN="$(curl -s -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")"
PUBLIC_IP="$(curl -s -H "X-aws-ec2-metadata-token: $${TOKEN}" http://169.254.169.254/latest/meta-data/public-ipv4)"
echo "Access Moodle at: http://$${PUBLIC_IP}/${MOODLE_DIRECTORY}/"

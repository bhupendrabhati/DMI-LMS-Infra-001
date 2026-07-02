# Compute Module Main Configuration

locals {
  instance_name = "${var.name_prefix}-ec2"

  # Get the latest Ubuntu 22.04 ARM64 AMI
  ami_owner = "099720109477" # Canonical
  ami_filters = {
    name                = "ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-arm64-server-*"
    virtualization-type = "hvm"
    root-device-type    = "ebs"
  }
}

# Data source to get latest Ubuntu 22.04 ARM64 AMI
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = [local.ami_owner]

  filter {
    name   = "name"
    values = [local.ami_filters.name]
  }

  filter {
    name   = "virtualization-type"
    values = [local.ami_filters.virtualization-type]
  }

  filter {
    name   = "root-device-type"
    values = [local.ami_filters.root-device-type]
  }

  filter {
    name   = "architecture"
    values = ["arm64"]
  }
}

# EC2 Instance
resource "aws_instance" "main" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  key_name               = var.key_name
  subnet_id              = var.subnet_id
  vpc_security_group_ids = [var.security_group_id]
  iam_instance_profile   = var.iam_instance_profile

  # associate_public_ip_address = false because we use a static Elastic IP (EIP) below.
  # Setting this to false avoids double-billing for a public IP
  # while the EIP is being associated.
  associate_public_ip_address = false

  root_block_device {
    volume_size = var.root_volume_size
    volume_type = "gp3"
    encrypted   = true
  }

  user_data = templatefile("${path.module}/user-data.sh", {
    moodle_branch    = var.moodle_branch
    moodle_directory = var.moodle_directory
    data_directory   = "dmi_lms_data"
    db_secret_arn    = var.db_secret_arn
    region           = var.aws_region
    db_endpoint      = var.db_endpoint
    db_port          = var.db_port
    # Uppercase aliases for bash variable references in the template
    MOODLE_BRANCH    = var.moodle_branch
    MOODLE_DIRECTORY = var.moodle_directory
    DATA_DIRECTORY   = "dmi_lms_data"
    DB_SECRET_ARN    = var.db_secret_arn
    REGION           = var.aws_region
    DB_ENDPOINT      = var.db_endpoint
    DB_PORT          = var.db_port
  })

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  tags = merge(var.tags, {
    Name = local.instance_name
  })

  # Redeploy path: To trigger user-data.sh re-execution,
  # either taint the instance (terraform taint module.compute.aws_instance.main)
  # or change a variable that forces recreation. The ignore_changes below prevents
  # AMI drift and user_data changes from triggering updates automatically.
  lifecycle {
    ignore_changes = [
      user_data,
      ami
    ]
  }
}

# Elastic IP
resource "aws_eip" "main" {
  domain = "vpc"

  tags = merge(var.tags, {
    Name = "${var.name_prefix}-eip"
  })
}

# Associate Elastic IP with EC2
resource "aws_eip_association" "main" {
  instance_id   = aws_instance.main.id
  allocation_id = aws_eip.main.id
}

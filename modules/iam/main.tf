# IAM Module Main Configuration

locals {
  role_name             = "${var.name_prefix}-ec2-role"
  policy_name           = "${var.name_prefix}-ec2-policy"
  instance_profile_name = "${var.name_prefix}-ec2-profile"
}

# IAM Role for EC2
resource "aws_iam_role" "ec2_role" {
  name = local.role_name

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = merge(var.tags, {
    Name = local.role_name
  })
}

# IAM Policy for EC2
resource "aws_iam_role_policy" "ec2_policy" {
  name = local.policy_name
  role = aws_iam_role.ec2_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "SecretsManagerAccess"
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret"
        ]
        Resource = [
          var.db_secret_arn,
          var.admin_secret_arn
        ]
      },
      {
        Sid    = "CloudWatchLogsManagement"
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:DescribeLogGroups"
        ]
        Resource = "arn:aws:logs:*:*:*"
      },
      {
        Sid    = "CloudWatchLogsWrite"
        Effect = "Allow"
        Action = [
          "logs:CreateLogStream",
          "logs:PutLogEvents",
          "logs:DescribeLogStreams"
        ]
        Resource = "arn:aws:logs:*:*:log-group:/aws/ec2/${var.name_prefix}:*"
      },
      {
        Sid    = "SSMAccess"
        Effect = "Allow"
        Action = [
          "ssm:GetParameter",
          "ssm:GetParameters",
          "ssm:GetParametersByPath"
        ]
        Resource = "arn:aws:ssm:*:*:parameter/${var.name_prefix}/*"
      },
      {
        Sid    = "EC2MetadataAccess"
        Effect = "Allow"
        Action = [
          "ec2:DescribeInstances"
        ]
        Resource = "*"
        # Needed for: retrieving instance metadata (e.g. public IP from within the instance
        # via aws ec2 describe-instances), and for IMDSv2 fallback scenarios.
        # Scoped to * because DescribeInstances does not support resource-level ARNs.
      }
    ]
  })
}

# Instance Profile
resource "aws_iam_instance_profile" "ec2_profile" {
  name = local.instance_profile_name
  role = aws_iam_role.ec2_role.name

  tags = merge(var.tags, {
    Name = local.instance_profile_name
  })
}
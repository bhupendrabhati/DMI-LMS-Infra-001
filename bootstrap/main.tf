# Bootstrap Main Configuration
# This file is intentionally minimal as bootstrap is optional
# Actual infrastructure is deployed from envs/dev/

locals {
  name_prefix = "${var.project}-${var.environment}"
}

# Placeholder for future bootstrap resources
# Currently, no resources are created in bootstrap
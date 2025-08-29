# Local variables for naming and configuration
locals {
  project_name = var.project_name
  environment  = var.environment
  location     = var.location
  
  common_tags = merge({
    Project     = local.project_name
    Environment = local.environment
    ManagedBy   = "Terraform"
  }, var.additional_tags)
}

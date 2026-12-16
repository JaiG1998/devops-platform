# Registry root module.
#
# One ECR repository per service for all 12 services. This root module lives
# outside envs/dev and uses its own state key (registry/terraform.tfstate) so
# images outlive environments and a daily terraform destroy of dev never deletes
# them. Apply with admin credentials (see local test procedure in the module README).

module "ecr" {
  source = "../modules/ecr"

  service_names                 = var.service_names
  aws_region                    = var.aws_region
  encryption_type               = var.encryption_type
  kms_key_id                    = var.kms_key_id
  scan_on_push                  = var.scan_on_push
  image_tag_mutability          = var.image_tag_mutability
  force_delete                  = var.force_delete
  lifecycle_untagged_days       = var.lifecycle_untagged_days
  lifecycle_max_tagged          = var.lifecycle_max_tagged
  repository_policy_enabled     = var.repository_policy_enabled
  repository_policy_account_ids = var.repository_policy_account_ids
  tags                          = var.tags
}

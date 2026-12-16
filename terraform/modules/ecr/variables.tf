variable "service_names" {
  description = "List of service names for which to create ECR repositories (one private repo per service)."
  type        = list(string)
  default = [
    "adservice",
    "cartservice",
    "checkoutservice",
    "currencyservice",
    "emailservice",
    "frontend",
    "loadgenerator",
    "paymentservice",
    "productcatalogservice",
    "recommendationservice",
    "shippingservice",
    "shoppingassistantservice",
  ]
}

# tflint:disable variable_unchanged_by_control_plane terraform_unused_declarations
variable "aws_region" {
  description = "The AWS region to deploy the ECR repositories in."
  type        = string
  default     = "us-east-1"
}
# tflint:enable variable_unchanged_by_control_plane terraform_unused_declarations

variable "encryption_type" {
  description = "Encryption type for the ECR repositories. AES256 uses S3-managed keys (no KMS, lower cost). aws:kms uses a KMS key (must provide kms_key_id)."
  type        = string
  default     = "AES256"

  validation {
    condition     = contains(["AES256", "aws:kms"], var.encryption_type)
    error_message = "encryption_type must be either AES256 or aws:kms."
  }
}

# tflint:disable variable_unchanged_by_control_plane terraform_unused_declarations
variable "kms_key_id" {
  description = "KMS key ID used for encryption when encryption_type is aws:kms. Ignored when encryption_type is AES256."
  type        = string
  default     = ""
}
# tflint:enable variable_unchanged_by_control_plane terraform_unused_declarations

variable "scan_on_push" {
  description = "Whether to enable basic image scanning on push for each repository."
  type        = bool
  default     = true
}

variable "image_tag_mutability" {
  description = "The tag mutability setting for the repositories. IMMUTABLE prevents re-pushing an existing tag (required for commit-SHA tags and Cosign signature integrity)."
  type        = string
  default     = "IMMUTABLE"

  validation {
    condition     = contains(["IMMUTABLE", "MUTABLE"], var.image_tag_mutability)
    error_message = "image_tag_mutability must be either IMMUTABLE or MUTABLE."
  }
}

variable "force_delete" {
  description = "Whether to allow deleting a repository that contains images. Set to false to prevent accidental deletion of repositories with images."
  type        = bool
  default     = false
}

variable "lifecycle_untagged_days" {
  description = "Number of days after which untagged images expire. Deployed images carry immutable SHA tags so they are never untagged and are never removed by this rule."
  type        = number
  default     = 7

  validation {
    condition     = var.lifecycle_untagged_days > 0
    error_message = "lifecycle_untagged_days must be greater than 0."
  }
}

variable "lifecycle_max_tagged" {
  description = "Number of most recent tagged images to keep per repository. Older tagged images beyond this count expire. Set generously to avoid deleting a currently deployed image."
  type        = number
  default     = 50

  validation {
    condition     = var.lifecycle_max_tagged > 0
    error_message = "lifecycle_max_tagged must be greater than 0."
  }
}

variable "repository_policy_enabled" {
  description = "Whether to attach an account-restricted repository policy to each repository."
  type        = bool
  default     = true
}

variable "repository_policy_account_ids" {
  description = "AWS account IDs allowed to pull from the repositories. Defaults to the current account (resolved via data.aws_caller_identity.current)."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "A map of standard tags to apply to all provisioned resources."
  type        = map(string)
  default     = {}
}

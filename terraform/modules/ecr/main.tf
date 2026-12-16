data "aws_caller_identity" "current" {}

# One private ECR repository per service. Images outlive environments: this module
# is NOT part of the daily terraform destroy of envs/dev.
resource "aws_ecr_repository" "this" {
  for_each = toset(var.service_names)

  name                 = each.value
  image_tag_mutability = var.image_tag_mutability
  force_delete         = var.force_delete

  image_scanning_configuration {
    scan_on_push = var.scan_on_push
  }

  encryption_configuration {
    encryption_type = var.encryption_type
  }

  tags = merge(
    var.tags,
    {
      Name        = each.value
      Project     = "devops-platform"
      Environment = "registry"
      ManagedBy   = "Terraform"
    }
  )
}

# Lifecycle policy per repository:
# 1. Expire untagged images after lifecycle_untagged_days days.
# 2. Keep the last lifecycle_max_tagged tagged images; expire older tagged images.
#
# Deployed images are referenced by immutable SHA tags (tagged), so rule 1 never
# touches them. Rule 2 only expires images beyond the generous retention count (50).
resource "aws_ecr_lifecycle_policy" "this" {
  for_each = aws_ecr_repository.this

  repository = aws_ecr_repository.this[each.key].name
  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Expire untagged images after ${var.lifecycle_untagged_days} days"
        selection = {
          tagStatus     = "any"
          countType     = "sinceImagePushed"
          countUnit     = "days"
          countNumber   = var.lifecycle_untagged_days
          tagPrefixList = []
        }
        action = { type = "expire" }
      },
      {
        rulePriority = 2
        description  = "Keep the last ${var.lifecycle_max_tagged} tagged images per repository"
        selection = {
          tagStatus     = "tagged"
          countType     = "imageCountMoreThan"
          countNumber   = var.lifecycle_max_tagged
          tagPrefixList = []
        }
        action = { type = "expire" }
      }
    ]
  })
}

# Account-restricted repository policy (defense in depth). EKS nodes pull via IAM
# (ADR-0009 M3); this policy limits repository access to the listed account IDs.
resource "aws_ecr_repository_policy" "this" {
  for_each = var.repository_policy_enabled ? aws_ecr_repository.this : {}

  repository = aws_ecr_repository.this[each.key].name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AllowAccountPull"
        Effect = "Allow"
        Principal = {
          AWS = length(var.repository_policy_account_ids) > 0 ? var.repository_policy_account_ids : [data.aws_caller_identity.current.account_id]
        }
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:GetDownloadUrlForLayer",
          "ecr:BatchGetImage"
        ]
      }
    ]
  })
}

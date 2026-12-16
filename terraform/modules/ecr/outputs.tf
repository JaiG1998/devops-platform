output "repository_urls" {
  description = "ECR repository URLs per service, keyed by service name."
  value       = { for k, v in aws_ecr_repository.this : k => v.repository_url }
}

output "repository_arns" {
  description = "ECR repository ARNs per service, keyed by service name. Needed by the issue 3 push role."
  value       = { for k, v in aws_ecr_repository.this : k => v.arn }
}

output "repository_names" {
  description = "ECR repository names per service, keyed by service name."
  value       = { for k, v in aws_ecr_repository.this : k => v.name }
}

output "registry_id" {
  description = "AWS account ID that owns the ECR registry."
  value       = data.aws_caller_identity.current.account_id
}

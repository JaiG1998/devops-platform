output "repository_urls" {
  description = "ECR repository URLs per service, keyed by service name."
  value       = module.ecr.repository_urls
}

output "repository_arns" {
  description = "ECR repository ARNs per service, keyed by service name. Needed by the issue 3 push role."
  value       = module.ecr.repository_arns
}

output "repository_names" {
  description = "ECR repository names per service, keyed by service name."
  value       = module.ecr.repository_names
}

output "registry_id" {
  description = "AWS account ID that owns the ECR registry."
  value       = module.ecr.registry_id
}

variable "github_org" {
  type    = string
  default = "JaiG1998"
}

variable "github_repo" {
  type    = string
  default = "devops-platform"
}

# AWS region where the ECR repository resides
variable "region" {
  type        = string
  default     = "us-east-1"
  description = "AWS region where the ECR repository is located. Used for constructing ECR ARNs."
}

# Repository ARNs that are allowed to assume the push role
# Format: "arn:aws:ecr:region:account-id:repository/repo-name"
# These will be set as repository variables in GitHub
# tflint:disable terraform_unused_declarations
variable "github_repo_arns" {
  type        = list(string)
  default     = []
  description = "List of ECR repository ARNs allowed to assume the push role. Set via GitHub repository variables."
}
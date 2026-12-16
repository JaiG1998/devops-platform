terraform {
  required_version = ">= 1.10.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # State is stored in the same S3 bucket as the bootstrap module, but under a
  # dedicated key (registry/terraform.tfstate) so that destroying envs/dev never
  # touches the ECR repositories or the images they hold. Pass the backend
  # configuration at init time with -backend-config.
  backend "s3" {}
}

# ECR Module

A Terraform module that provisions one private Amazon Elastic Container Registry (ECR) repository per service, with immutable tags, encryption, image scanning on push, a lifecycle policy, and an optional account-restricted repository policy.

## Why this module exists

The platform builds, scans, signs, and deploys container images for 12 polyglot services to EKS. Per **ADR-0009**, the registry is ECR; tags are full commit SHAs (≥12 characters) and immutable; EKS nodes pull without pull secrets via IAM. Per **ADR-0011**, signing is keyless Sigstore/Cosign with no AWS KMS keys preferred. Per **ADR-0010**, the environment is cost-sensitive, so encryption defaults to AES-256 (no KMS) and scanning is basic scan-on-push.

## Important — not part of daily teardown

**This module is NOT part of the daily teardown.** ECR repositories and the images they hold outlive environments. Do NOT add this module to `envs/dev` or any `terraform destroy` automation that runs against environments. The registry root module (`terraform/registry/`) uses its own state key (`registry/terraform.tfstate`) separate from `envs/dev` (`dev/terraform.tfstate`) precisely so that destroying dev never deletes repositories or images.

## Architecture

```text
aws_ecr_repository.this        -- one private repo per service (for_each over service_names)
  image_tag_mutability = IMMUTABLE   (re-pushing an existing tag is rejected)
  scan_on_push         = true        (basic image scanning on push)
  encryption           = AES256      (default; aws:kms optional via kms_key_id)
  force_delete         = false       (never auto-delete repos that hold images)

aws_ecr_lifecycle_policy.this  -- one per repo
  Rule 1: expire untagged images after lifecycle_untagged_days days
  Rule 2: keep the last lifecycle_max_tagged tagged images; expire older ones

aws_ecr_repository_policy.this -- optional account-restricted pull policy
```

Deployed images are referenced by immutable SHA tags (they are tagged, never untagged), so lifecycle rule 1 never removes them. Rule 2 only expires images beyond the generous retention count (default 50) to reduce the risk of deleting a currently deployed image.

## Usage

```hcl
module "ecr" {
  source = "../../modules/ecr"

  service_names = [
    "adservice",
    "cartservice",
    "checkoutservice",
    # ... all 12 services
  ]

  aws_region                 = "us-east-1"
  encryption_type            = "AES256"
  scan_on_push               = true
  image_tag_mutability       = "IMMUTABLE"
  force_delete               = false
  lifecycle_untagged_days    = 7
  lifecycle_max_tagged       = 50
  repository_policy_enabled  = true
  repository_policy_account_ids = [] # defaults to current account
  tags = {
    Environment = "registry"
    Project     = "devops-platform"
    ManagedBy   = "Terraform"
  }
}
```

The registry root module (`terraform/registry/`) calls this module once with a single `service_names` list variable covering all 12 services.

## Requirements

| Name | Version |
|------|---------|
| terraform | >= 1.10.0 |
| aws | ~> 5.0 |

## Providers

| Name | Version |
|------|---------|
| aws | ~> 5.0 |

## Resources

| Name | Type |
|------|------|
| aws_ecr_repository.this | resource |
| aws_ecr_lifecycle_policy.this | resource |
| aws_ecr_repository_policy.this | resource |
| data.aws_caller_identity.current | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| service_names | List of service names for which to create ECR repositories. | `list(string)` | `["adservice", "cartservice", "checkoutservice", "currencyservice", "emailservice", "frontend", "loadgenerator", "paymentservice", "productcatalogservice", "recommendationservice", "shippingservice", "shoppingassistantservice"]` | no |
| aws_region | The AWS region to deploy the ECR repositories in. | `string` | `"us-east-1"` | no |
| encryption_type | Encryption type: `AES256` (no KMS, lower cost) or `aws:kms` (must provide `kms_key_id`). | `string` | `"AES256"` | no |
| kms_key_id | KMS key ID used when `encryption_type` is `aws:kms`. | `string` | `""` | no |
| scan_on_push | Enable basic image scanning on push for each repository. | `bool` | `true` | no |
| image_tag_mutability | `IMMUTABLE` or `MUTABLE`. IMMUTABLE rejects re-pushing an existing tag. | `string` | `"IMMUTABLE"` | no |
| force_delete | Allow deleting a repository that contains images. Keep `false` to prevent accidental deletion. | `bool` | `false` | no |
| lifecycle_untagged_days | Days after which untagged images expire. | `number` | `7` | no |
| lifecycle_max_tagged | Number of most recent tagged images to keep per repository. | `number` | `50` | no |
| repository_policy_enabled | Attach an account-restricted repository policy to each repository. | `bool` | `true` | no |
| repository_policy_account_ids | AWS account IDs allowed to pull. Defaults to current account. | `list(string)` | `[]` | no |
| tags | A map of standard tags to apply to all provisioned resources. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
|------|-------------|
| repository_urls | ECR repository URLs per service, keyed by service name. |
| repository_arns | ECR repository ARNs per service, keyed by service name. Needed by the issue 3 push role. |
| repository_names | ECR repository names per service, keyed by service name. |
| registry_id | AWS account ID that owns the ECR registry. |

## Cosign / immutable tags note (risk)

Keyless Sigstore/Cosign stores signatures and attestations as separate OCI artifacts in the registry. Some Cosign versions reference signatures by image tag. With `image_tag_mutability = IMMUTABLE`, re-pushing a signature artifact under an existing tag is rejected by ECR. Verify how the pinned Cosign version stores signatures/attestations relative to image tags before signing against these immutable repositories (issue 9). Mitigation may require storing signatures in a separate repository or referencing images by digest.

## Lifecycle caution

ECR lifecycle cannot introspect what is deployed in EKS. Rule 2 ("keep last N tagged") could delete an image currently running in EKS if more than N newer images are pushed. Mitigation: keep N generous (default 50), deploy by digest (`repo@sha256:...`) rather than a mutable tag, and monitor repository image counts.

## Related

- ADR-0009: Image Registry and Tags
- ADR-0010: Security Scan Policy
- ADR-0011: Supply Chain Signing — Keyless Sigstore
- ADR-0013: Image Pipeline Workflow — Reusable Workflow Per Service
- `terraform/registry/` — root module that instantiates this module for all 12 services

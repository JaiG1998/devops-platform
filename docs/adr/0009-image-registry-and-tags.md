# ADR-0009: Image Registry and Tags

- **Status:** Accepted
- **Date:** 2026-12-03
- **Deciders:** Jai Gupta

## Context

The image pipeline needs a definitive registry and tagging strategy. Previously, these decisions were deferred and re-argued per issue. This ADR establishes them once so the next 12 issues don't re-argue them.

### Constraints

- EKS spot nodes run on linux/amd64 architecture
- Platform is AWS-focused (ECR preferred over GCR)
- Authentication via IAM/OIDC (no static credentials)
- Cost-sensitive: minimize external credential management

## Decision

### 1. Registry: ECR

- **Choice:** Amazon Elastic Container Registry (ECR)
- **Rationale:**
  - Keeps images in AWS next to EKS, co-located with the cluster
  - Uses IAM and OIDC for access — EKS nodes can pull without pull secrets
  - No need for GitHub Container Registry pull credentials on EKS nodes
  - Matches Week 1 core tooling choices (ADR-0001)
  - Simplifies the trust model: GitHub Actions → OIDC → AWS → ECR

- **Options considered:**
  - **ECR (Selected):** Native AWS integration, IAM/OIDC, no pull secrets needed on EKS
  - **GitHub Container Registry (GCR):** Simpler push, needs no AWS credentials to push, but EKS needs pull credentials configured

### 2. Tags: Full Commit SHA

- **Choice:** Full commit SHA (or at least 12 characters), immutable
- **Rationale:**
  - Digest references for deployments (e.g., `image: repo@sha256:...`)
  - Ensures immutability — each image is tied to exactly one commit
  - Easy to trace which code produced which image
  - 12-character minimum provides sufficient uniqueness while saving space

- **Options considered:**
  - **Full SHA (Selected):** Maximum traceability, unambiguous
  - **12-char SHA:** Good compromise between real estate and uniqueness (probability of collision is negligible for 12 hex chars)
  - **Shortened/timestamp-based:** Rejected — loses immutability and traceability

## Consequences

### Positive

- EKS nodes can pull images without additional pull secrets or credentials
- Clear traceability: each image maps to exactly one commit SHA
- Immutable artifacts — rollbacks are via digest, not "latest"
- Aligns with existing AWS/OIDC authentication model
- No extra cost beyond standard ECR storage

### Negative / Risks

- ECR is AWS-specific — not portable to other cloud providers without modification
- SHA-based tagging requires CI pipeline integration to set tag per build
- 12-char SHA still theoretically collidable (negligible, but worth noting)

## Revisit When

- Migration to a multi-cloud registry is needed
- Tagging scheme requirements change (e.g., semantic versioning mandate)
- ECR pricing or features change significantly

## Related

- ADR-0001: Core tooling choices (Terraform, EKS, GitHub Actions)
- ADR-0005: CICD Pipeline Strategy for Terraform
- `.github/workflows/k8s-ci.yml`: Existing CI that will reference these choices
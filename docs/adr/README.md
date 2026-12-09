# Architecture Decision Records

Each ADR records one significant decision: context, options, choice, and
trade-offs. ADRs are immutable once accepted. To change a decision, write
a new ADR that supersedes the old one and update the status of both.

To add one: copy `template.md` to `NNNN-short-title.md`, fill it in, and
add a line to the index below in the same PR.

## Index

| ADR | Title | Status |
|---|---|---|
| [0001](0001-core-tooling-choices.md) | Core tooling choices (Terraform, EKS, GitHub Actions) | Accepted |
| [0002](0002-state-file-locking-choices.md) | Terraform state Locking choices (Terraform, EKS, GitHub Actions) | Accepted |
| [0003](0003-vpc-architecture-subnet-planning.md) | VPC Architecture and Subnet Planning (Terraform, EKS, GitHub Actions) | Accepted |
| [0004](0004-eks-architecture.md) | EKS Architecture (Terraform, EKS, GitHub Actions) | Accepted |
| [0005](0005-cicd-pipeline-strategy.md) | CICD Pipeline Strategy (Terraform, EKS, GitHub Actions) | Accepted |
| [0006](0006-helm-kubernetes-deployments.md) | Kubernetes Deployments (Kubernetes) | Accepted |
| [0007](0007-rbac-model.md) | RBAC model — per-service ServiceAccounts + human roles via EKS access entries | Accepted |
| [0008](0008-networkpolicy-enforcement.md) | NetworkPolicy Enforcement Approach for EKS and kind | Accepted |
| [0009](0009-image-registry-and-tags.md) | Image Registry and Tags (ECR, commit SHA) | Accepted |
| [0010](0010-security-scan-policy.md) | Security Scan Policy — Triaged Baseline with Inline Suppressions | Accepted |
| [0011](0011-signing-keyless-sigstore.md) | Supply Chain Signing — Keyless Sigstore | Accepted |
| [0012](0012-sbom-spdx.md) | SBOM Format — SPDX | Accepted |
| [0013](0013-image-pipeline-workflow.md) | Image Pipeline Workflow — Reusable Workflow Per Service | Accepted |
| [0014](0014-image-pipeline-requirements-and-merge-criteria.md) | Image Pipeline Requirements and Merge Criteria | Accepted |
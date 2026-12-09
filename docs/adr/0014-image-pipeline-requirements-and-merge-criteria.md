# ADR-0014: Image Pipeline Requirements and Merge Criteria

- **Status:** Accepted
- **Date:** 2026-12-03
- **Deciders:** Jai Gupta

## Context

The image pipeline needs definitive requirements (must-have vs nice-to-have), pipeline diagrams for PR runs and main runs, and a table of what blocks a merge. These are derived from the registry, tagging, scan, signing, SBOM, and workflow decisions in ADRs 0009–0013.

## Decision

### 1. Requirements

#### Must-Have

| # | Requirement | Source ADR |
|---|-------------|------------|
| M1 | Registry: ECR — images co-located with EKS in AWS | ADR-0009 |
| M2 | Tags: full commit SHA (or ≥12 chars), immutable | ADR-0009 |
| M3 | EKS nodes pull images without pull secrets | ADR-0009 |
| M4 | All 12 services included in the image pipeline | ADR-0013 |
| M5 | Scan policy: triaged baseline with inline suppressions (`#checkov:skip=<id>: reason`) | ADR-0010 |
| M6 | Vulnerabilities without a fix are NOT ignored — require explicit suppression with written justification | ADR-0010 |
| M7 | Signing: keyless with Sigstore; identity from GitHub workflow; no AWS KMS keys | ADR-0011 |
| M8 | Signing identity placeholder to be filled in during issue 9 | ADR-0011 |
| M9 | SBOM format: SPDX | ADR-0012 |
| M10 | Workflow: one reusable GitHub Actions workflow called per service | ADR-0013 |
| M11 | Change detection: only build and scan services whose code changed | ADR-0013 |
| M12 | Platform: linux/amd64 only (EKS spot nodes) | ADR-0013 |

#### Nice-to-Have

| # | Requirement | Notes |
|---|-------------|-------|
| N1 | Multi-arch imaging for non-EKS contexts (e.g., laptop/kind development) | Kind needs a different image on laptop; deferred to later issue |
| N2 | Exact signing identity filled in (currently a placeholder) | To be completed in issue 9 |
| N3 | Exact scan severity threshold (Critical+High vs High+Medium vs Medium+) | To be specified in follow-up decision |
| N4 | SBOM generation failure treated as warning rather than block | Optional; can be relaxed initially |
| N5 | Automatic rollback via digest on failed deployment | Depends on Helm release tracking |

---

### 2. Pipeline Diagrams

#### PR Run Pipeline

```
Developer pushes to feature branch
        │
        ▼
┌─────────────────────────────────────────┐
│ GitHub Actions: image-pipeline.yml      │
│   (reusable workflow, per service)      │
└─────────────────────────────────────────┘
        │
        ▼
┌─────────────────────────────────────────┐
│ Change detection: which services changed│
│   └─ Only changed services proceed      │
└─────────────────────────────────────────┘
        │
        ▼
┌─────────────────────────────────────────┐
│ Step 1: Build image (Docker buildx)     │
│   - Platform: linux/amd64               │
│   - Tag: <commit-sha> (immutable)       │
└─────────────────────────────────────────┘
        │
        ▼
┌─────────────────────────────────────────┐
│ Step 2: Generate SBOM (SPDX format)     │
│   - Attached to build artifact          │
└─────────────────────────────────────────┘
        │
        ▼
┌─────────────────────────────────────────┐
│ Step 3: Security scan                   │
│   - Container image vulnerability scan  │
│   - Triaged baseline: soft_fail mode    │
│   - Findings: fix or suppress w/ reason │
└─────────────────────────────────────────┘
        │
        ▼
┌─────────────────────────────────────────┐
│ Step 4: Sign image (keyless Sigstore)   │
│   - Identity: from GitHub workflow OIDC │
│   - Recorded to public transparency log │
│   - Placeholder identity → issue 9      │
└─────────────────────────────────────────┘
        │
        ▼
┌─────────────────────────────────────────┐
│ Step 5: Push to ECR (tagged by commit   │
│          SHA, immutable)                │
└─────────────────────────────────────────┘
        │
        ▼
┌─────────────────────────────────────────┐
│ Parallel checks (run alongside build):  │
│   - Terraform fmt / validate / tflint   │
│   - Checkov scan (SARIF upload)         │
│   - Helm lint / kubeconform / kube-linter│
│   - JSON schema validation              │
│   - Unit tests (where present)          │
└─────────────────────────────────────────┘
        │
        ▼
┌─────────────────────────────────────────┐
│ Branch Protection: ALL required checks  │
│   must pass before merge                │
└─────────────────────────────────────────┘
        │
        ▼
   PR merged to main
```

#### Main Run Pipeline

```
main branch receives merge
        │
        ▼
┌─────────────────────────────────────────┐
│ GitHub Actions: deploy-pipeline.yml     │
│   (triggered on push to main)           │
└─────────────────────────────────────────┘
        │
        ▼
┌─────────────────────────────────────────┐
│ Step 1: Authenticate to AWS via OIDC    │
│   - role-to-assume: EKS cluster role    │
└─────────────────────────────────────────┘
        │
        ▼
┌─────────────────────────────────────────┐
│ Step 2: Resolve image digest from ECR   │
│   - image: <repo>@sha256:<digest>       │
│   - Tag from commit SHA (immutable)     │
└─────────────────────────────────────────┘
        │
        ▼
┌─────────────────────────────────────────┐
│ Step 3: Helm upgrade (dev/prod envs)    │
│   - values-*.yaml with resolved digest  │
│   - helm upgrade --atomic               │
└─────────────────────────────────────────┘
        │
        ▼
┌─────────────────────────────────────────┐
│ Step 4: Post-deployment verification    │
│   - Check pod readiness                 │
│   - Verify image digest running         │
└─────────────────────────────────────────┘
        │
        ▼
┌─────────────────────────────────────────┐
│ Step 5: Monitoring & alerting active    │
└─────────────────────────────────────────┘
```

---

### 3. Merge-Blocking Conditions Table

| # | Condition | Blocks Merge? | Required Action |
|---|-----------|---------------|-----------------|
| B1 | Failed lint (Terraform fmt/validate, Helm lint, kube-linter) | YES | Fix linting errors before merge |
| B2 | Failed test (unit tests) | YES | Fix failing tests before merge |
| B3 | Scan finding above severity threshold (unresolved) | YES | Fix vulnerability or add inline suppression with written justification |
| B4 | Checkov soft-fail findings without suppression | YES (post-triage) | Add `#checkov:skip=<id>: <reason>` or fix |
| B5 | Terraform plan shows unwanted infrastructure changes | YES | Address plan changes before merge |
| B6 | Path filter blocks a required check | YES | Adjust path filters or ensure check runs |
| B7 | Failed k8s schema validation (values vs schema) | YES | Fix values.yaml or update schema |
| B8 | Failed signing verification (keyless Sigstore) | YES | Resolve signing identity or signature issue |
| B9 | SBOM generation failure | NO (warning) | Investigate but do not block merge |
| B10 | Path filter excludes a service that changed | NO (if change detection is correct) | Verify change detection logic |

### Consequences

**Positive:**
- Clear, unambiguous criteria for what blocks a merge
- Consistent treatment across all 12 services
- Separation of hard blocks (lint, test, scan, signing) from soft warnings (SBOM)
- Change detection saves CI minutes by only building affected services

**Negative / Risks:**
- Requires discipline to maintain inline suppressions with written justifications
- Change detection must be configured correctly to avoid missing changes
- SBOM failure as warning may let incomplete dependency tracking slip through

## Revisit When

- Scan severity threshold is finalized (currently TBD)
- Issue 9 fills in the signing identity placeholder
- New services are added or removed from the pipeline
- Multi-arch imaging is needed for non-EKS contexts

## Related

- ADR-0009: Image Registry and Tags
- ADR-0010: Security Scan Policy
- ADR-0011: Supply Chain Signing — Keyless Sigstore
- ADR-0012: SBOM Format — SPDX
- ADR-0013: Image Pipeline Workflow — Reusable Workflow Per Service
- `.github/workflows/k8s-ci.yml`: Existing CI patterns to extend
- `.github/workflows/terraform-ci.yml`: Existing Terraform CI patterns
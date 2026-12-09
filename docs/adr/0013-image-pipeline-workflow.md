# ADR-0013: Image Pipeline Workflow Structure — Reusable Workflow Per Service

- **Status:** Accepted
- **Date:** 2026-12-03
- **Deciders:** Jai Gupta

## Context

The image pipeline needs a definitive workflow structure for building and scanning container images across all 12 services. Previously, workflow structure was deferred and re-argued per issue. This ADR establishes it once so the next 12 issues don't re-argue them.

### Constraints

- 12 polyglot services (Go, Python, Java, Node.js)
- Each service has its own Dockerfile at `apps/src/<service>/Dockerfile`
- Workflow must be DRY — no per-service duplication
- Change detection: only build and scan services whose code changed
- EKS spot nodes require linux/amd64 images

## Decision

### 1. Workflow Structure: One Reusable Build Workflow Called Per Service

- **Choice:** One reusable GitHub Actions workflow called per service, with change detection
- **Rationale:**
  - DRY: each service gets identical build, scan, sign, and SBOM treatment
  - Maintainable: change one workflow file, all services benefit
  - Change detection: only services whose code changed trigger builds
  - Consistent: same scan thresholds, signing, and SBOM generation across all services

- **Options considered:**
  - **One reusable workflow per service (Selected):** DRY, maintainable, consistent, change detection built in
  - **Separate workflow per service:** Duplicated logic, hard to maintain consistency
  - **Single monolithic workflow:** Hard to isolate failures, no per-service change detection

### 2. Platform: linux/amd64 Only

- **Choice:** linux/amd64 only (EKS spot nodes)
- **Rationale:** Matches the EKS node architecture; kind for laptop development needs a different image but that's a development-time concern, not a production pipeline concern.

### 3. Scope: All Services

- **Choice:** All 12 services are included in the image pipeline
- **Rationale:** Consistent policy across all services, avoids maintenance of separate pipelines

## Consequences

### Positive

- DRY: one workflow file to maintain for all 12 services
- Consistent: same scan, sign, SBOM treatment for every service
- Change detection: only changed services are built, saving CI minutes
- Easy to add new services — they automatically follow the same pipeline

### Negative / Risks

- Reusable workflow complexity may be higher than per-service workflows initially
- Change detection must be configured carefully to avoid missing changes
- One workflow failure could block all services if not properly isolated

## Revisit When

- New services are added that don't fit the standard build pattern
- Multi-arch imaging is needed for non-EKS contexts
- Pipeline requirements change significantly

## Related

- ADR-0009: Image Registry and Tags
- ADR-0010: Security Scan Policy
- ADR-0011: Supply Chain Signing — Keyless Sigstore
- ADR-0012: SBOM Format — SPDX
# ADR-0011: Supply Chain Signing — Keyless Sigstore

- **Status:** Accepted
- **Date:** 2026-12-03
- **Deciders:** Jai Gupta

## Context

The image pipeline needs a definitive signing strategy for container images. Previously, signing was deferred and re-argued per issue. This ADR establishes it once so the next 12 issues don't re-argue them.

### Constraints

- No cryptographic keys to manage in AWS KMS (preferred)
- Signing identity should come from CI (GitHub workflow) without manual key management
- Signing identity may be written to a public transparency log — need to confirm this is acceptable
- EKS and AWS-focused platform

## Decision

### 1. Signing: Keyless with Sigstore

- **Choice:** Keyless signing with Sigstore; identity comes from the GitHub workflow, no keys to manage
- **Rationale:**
  - No cryptographic keys to manage, rotate, or store in AWS KMS
  - Signing identity derived from the GitHub workflow (OIDC), consistent with existing auth model
  - Sigstore writes the signing identity to a public transparency log — acceptable for this project
  - Integrates with ECR and GitHub Actions OIDC authentication already in place

- **Options considered:**
  - **Keyless Sigstore (Selected):** No keys to manage, identity from GitHub workflow, identity in public transparency log (acceptable)
  - **Key held in AWS KMS (Rejected):** Key management overhead, rotation complexity, additional infrastructure to maintain

### 2. Signing Identity: Placeholder

- **Choice:** The exact signing identity (the full identity string written by Sigstore) is a placeholder to be filled in during issue 9.
- **Rationale:** Issue 9 will implement signing and determine the exact identity format from the GitHub OIDC token.

## Consequences

### Positive

- No keys to manage, rotate, or revoke
- Identity from GitHub OIDC matches existing auth model (ADR-0001: CI authenticates via OIDC)
- Public transparency log provides verifiable, tamper-evident signing records
- Simplifies developer experience — no local key setup

### Negative / Risks

- Signing identity is written to a public transparency log even for private repositories — confirmed acceptable
- Identity format depends on Sigstore/GitHub OIDC behavior; may change
- Placeholder identity means signing is not yet operational until issue 9 fills it in

## Revisit When

- Issue 9 fills in the exact signing identity
- Sigstore support or GitHub OIDC token format changes
- Key management requirements change (e.g., compliance mandates keys in AWS KMS)

## Related

- ADR-0001: Core tooling choices (CI authenticates via OIDC)
- ADR-0009: Image Registry and Tags
- Issue 9: Fill in exact signing identity (placeholder in this ADR)
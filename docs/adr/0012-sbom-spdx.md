# ADR-0012: SBOM Format — SPDX

- **Status:** Accepted
- **Date:** 2026-12-03
- **Deciders:** Jai Gupta

## Context

The image pipeline needs a definitive Software Bill of Materials (SBOM) format for dependency tracking across all services. Previously, SBOM format was deferred and re-argued per issue. This ADR establishes it once so the next 12 issues don't re-argue them.

### Constraints

- Must integrate with CI pipeline tooling
- Must be compatible with security scanning tools
- Project is polyglot: Go, Python, Java, Node.js services (12 total)

## Decision

### 1. SBOM Format: SPDX

- **Choice:** SPDX format for Software Bill of Materials
- **Rationale:**
  - Widely supported across tooling ecosystems
  - Lightweight and well-documented
  - Good integration with security scanning and vulnerability management tools
  - Compatible with Go, Python, Java, and Node.js dependency ecosystems

- **Options considered:**
  - **SPDX (Selected):** Widely supported, lightweight, good tooling integration
  - **CycloneDX:** Alternative standard with good security tooling support — acceptable alternative but SPDX was chosen for simplicity and ecosystem breadth

## Consequences

### Positive

- Standardized format widely recognized by security and compliance tools
- Good tooling integration across polyglot dependency ecosystems
- Lightweight and easy to generate in CI pipelines
- Compatible with vulnerability scanning workflows

### Negative / Risks

- SPDX can be verbose compared to CycloneDX for some use cases
- May need additional tooling to generate SPDX from all language ecosystems

## Revisit When

- New SBOM format adoption or regulatory requirements change
- Tooling limitations emerge for SPDX generation from specific language ecosystems
- Project adopts a standard that mandates CycloneDX

## Related

- ADR-0009: Image Registry and Tags
- ADR-0010: Security Scan Policy
- ADR-0011: Supply Chain Signing — Keyless Sigstore
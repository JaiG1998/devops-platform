# ADR-0010: Security Scan Policy

- **Status:** Accepted
- **Date:** 2026-12-03
- **Deciders:** Jai Gupta

## Context

The image pipeline needs a definitive security scanning policy. Previously, scan thresholds and suppression policies were deferred and re-argued per issue. This ADR establishes them once so the next 12 issues don't re-argue them.

### Constraints

- Must balance developer friction with security
- Project is a self-funded learning environment (cost sensitivity)
- Existing CI uses Checkov for Terraform scanning (ADR-0005)
- Need consistent policy across all 12 services

## Decision

### 1. Scan Policy: Triaged Baseline with Inline Suppressions

- **Choice:** Implement a triaged baseline with structured inline suppressions, starting with soft-fail and progressing to hard-fail after triage period.
- **Rationale:**
  - Prevents the "findings accumulate and are ignored over time" anti-pattern (Option A from ADR-0005)
  - Allows gradual ramp-up of security requirements without blocking all PRs on day one
  - Inline code suppressions with written justification (`#checkov:skip=<id>: reason`) ensure accountability
  - After triage period, unresolved findings hard-fail, enforcing the baseline

- **Options considered:**
  - **Option A: Soft-fail indefinitely (Rejected):** Low friction, but security findings accumulate and are ignored over time
  - **Option B: Immediate hard-fail from day one (Rejected):** Blocks all PRs until resolved, causing high developer friction and frustration
  - **Option C: Triaged Baseline with Written Suppressions (Selected):** Implement a soft-fail or structured triage period, require inline code suppressions with a written justification (`#checkov:skip=<id>: reason`), and subsequently enforce hard-failures

### 2. Severity Threshold: TBD (to be specified in follow-up)

- **Choice:** Severity threshold to be determined in a follow-up decision, but policy structure is mandated.
- **Rationale:** The triage mechanism (inline suppressions + written justification) is more important than the exact threshold initially. The threshold can be adjusted after the triage period.

- **Options considered:**
  - **Critical + High only:** Most restrictive, catches most dangerous vulnerabilities
  - **High + Medium:** Balanced approach, catches significant vulnerabilities
  - **Medium and above:** Less restrictive, catches more findings
  - **Low and above:** Most permissive, but risks alert fatigue

### 3. Ignore Vulnerabilities Without Fix: No

- **Choice:** Do not ignore vulnerabilities without a fix yet; they must be explicitly suppressed with written justification or fixed.
- **Rationale:** Prevents the "soft-fail indefinitely" anti-pattern where vulnerabilities are labeled as "won't fix" without proper justification.

- **Options considered:**
  - **Allow ignoring without fix (Rejected):** Leads to accumulation of unjustified suppressions
  - **Require explicit suppression with reason (Selected):** Each ignored finding must have `#checkov:skip=<id>: <reason>`, making the trade-off visible and accountable

## Consequences

### Positive

- Structured triage period allows gradual security ramp-up
- Inline suppressions with written justification make trade-offs visible and accountable
- After triage period, hard-failures enforce the baseline consistently
- Prevents the "findings accumulate and are ignored" anti-pattern
- Clear audit trail: each suppression has a documented reason
- Balances developer friction with security requirements

### Negative / Risks

- Requires discipline: every suppression must have a written justification
- Triaged baseline requires ongoing maintenance (review suppressions periodically)
- Initial soft-fail period may give false security sense if not properly managed
- Threshold selection may need adjustment as vulnerability landscape evolves

## Revisit When

- Triage period completes (e.g., after 30-60 days of PRs)
- New vulnerability classes emerge that require threshold adjustment
- Regulatory or compliance requirements change
- Project matures and security posture expectations increase

## Related

- ADR-0005: CICD Pipeline Strategy for Terraform (Checkov enforcement strategy)
- `.github/workflows/terraform-ci.yml`: Existing Checkov scan with `soft_fail: true`
- Checkov skip comment format: `#checkov:skip=<id>: <reason>`
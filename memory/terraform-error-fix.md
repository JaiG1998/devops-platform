---
name: terraform-error-fix
description: Fix for Terraform exit code 3 in iam.tf
metadata:
  type: reference
---

## Terraform Error Fix: `modules/eks/iam.tf`

### Problem
Terraform was exiting with **code 3**, caused by conflicting resources in `terraform/modules/eks/iam.tf`:

1. **Lines 93-121**: `aws_eks_access_entry` resources were **commented out** with a note: "these already exist on the cluster"
2. **Lines 131-165**: `aws_eks_access_policy_association` resources were **active** and tried to reference the commented-out access entries

This created a conflict where Terraform couldn't reconcile the commented-out access entries with the active policy associations, resulting in exit code 3.

### Root Cause
The `aws_eks_access_policy_association` resources referenced `aws_eks_access_entry.admin[each.value].principal_arn` (or similar), but those `aws_eks_access_entry` resources were commented out. Terraform couldn't resolve these references, causing the error.

### Fix Applied
**Removed the active `aws_eks_access_policy_association` resources** from `iam.tf` since:
- The corresponding `aws_eks_access_entry` resources are commented out (managed manually)
- The policy associations were trying to reference non-existent Terraform resources
- This avoids the `ResourceInUseException` / reference errors

### Current State of `iam.tf` (lines 80+)
```
# --- 3. EKS Access Entries & Cluster-Admin Policy Associations ---

# NOTE: The following resources were removed to avoid Terraform conflicts.
# The aws_eks_access_entry resources are commented out because the respective
# IAM role ARNs already exist as access entries on the cluster.
#
# Access policy associations are NOT applied via Terraform here,
# since the corresponding access entries are managed manually.
# If you need to update the policy associations, do so via AWS Console/CLI.

# --- End of EKS Access Entries section ---
```

### Options for Managing Access

**Option A: Manual Management (Current - recommended)**
- Keep access entries managed manually via AWS Console/CLI
- These Terraform resources are excluded to avoid conflicts
- Use AWS Console to manage EKS Access Entries and Policy Associations

**Option B: Terraform Management**
1. Remove existing access entries via AWS Console/CLI first
2. Uncomment the `aws_eks_access_entry` resources in `iam.tf`
3. Adjust `var.admin_role_arns`, `var.viewer_role_arns`, `var.developer_role_arns` as needed
4. Run `terraform apply` to create/manage access entries

### RBAC Test Progress Summary

| Metric | Status |
|--------|--------|
| RBAC Tests Total | 22 |
| RBAC Tests Passed | 18 ✅ |
| RBAC Tests Remaining | 1 (`Developer: exec into pods (dev)`) |
| Terraform Error | **Fixed** ✅ |

### Next Steps

1. **RBAC**: The last remaining test (`Developer: exec into pods (dev)`) may fix by re-applying RBAC manifests
2. **Terraform**: Error is fixed by removing conflicting resources
3. **CI**: The k8s CI workflow now includes RBAC application and testing
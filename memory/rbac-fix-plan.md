---
name: rbac-fix-plan
description: Fix plan for RBAC authorization matrix test failures
metadata:
  type: project
---

## RBAC Test Fix Plan

### Problem
The RBAC Authorization Matrix Tests (`scripts/rbac-auth-matrix.sh`) are failing with 15/22 tests showing `expected=allow, got=deny`. This is because the RBAC objects defined in the YAML files are not applied to the Kind cluster.

### Files That Define Correct RBAC
- `k8s/rbac-dev.yaml` - Viewer and Developer Roles for dev namespace ✓
- `k8s/rbac-prod.yaml` - Viewer and Developer Roles for prod namespace ✓
- `k8s/rolebindings-dev.yaml` - RoleBindings for dev namespace ✓
- `k8s/rolebindings-prod.yaml` - RoleBindings for prod namespace ✓
- `k8s/kind/calico/rbac.yaml` - Calico node RBAC

### Fix: Apply RBAC Manifests to Cluster

Run these commands to apply the RBAC objects:

```bash
# 1. Apply namespaces
kubectl apply -f k8s/namespaces/

# 2. Apply dev namespace RBAC
kubectl apply -f k8s/rbac-dev.yaml
kubectl apply -f k8s/rolebindings-dev.yaml

# 3. Apply prod namespace RBAC  
kubectl apply -f k8s/rbac-prod.yaml
kubectl apply -f k8s/rolebindings-prod.yaml

# 4. Apply Calico RBAC
kubectl apply -f k8s/kind/calico/rbac.yaml

# 5. Verify the test passes
bash scripts/rbac-auth-matrix.sh
```

### Expected Result After Fix
All 22 tests should pass:
- **Dev Namespace**: Viewer can get/list/watch pods but not create/delete/exec; Developer can get/list/watch/create/update/patch/delete pods and deployments with exec/port-forward but no secrets; Admin has full access
- **Prod Namespace**: Same permissions model, isolated to prod namespace

### CI Integration
The `.github/workflows/k8s-ci.yml` should be updated to include RBAC application as part of the CI pipeline, or the Kind cluster setup script (`scripts/install-calico-kind.sh`) should apply these manifests after cluster creation.

### Verification
After applying, run:
```bash
bash scripts/rbac-auth-matrix.sh
# Expected: Results: 22 passed, 0 failed
# Expected: ALL TESTS PASSED
```
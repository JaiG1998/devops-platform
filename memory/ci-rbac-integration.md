---
name: ci-rbac-integration
description: CI integration of RBAC authorization matrix tests
metadata:
  type: reference
---

## RBAC Integration in k8s CI Workflow

### Added Job: `apply-rbac`

**Location**: `.github/workflows/k8s-ci.yml` (lines 61-99)

**Purpose**: Apply RBAC manifests and run authorization matrix tests as part of the Kubernetes CI pipeline.

### Job Steps

1. **Checkout Repository** - Gets the latest code
2. **Setup kubectl** - Installs kubectl v1.30.0
3. **Apply namespaces** - Creates online-boutique-dev and online-boutique-prod namespaces
4. **Apply dev RBAC** - Applies `k8s/rbac-dev.yaml` and `k8s/rolebindings-dev.yaml`
5. **Apply prod RBAC** - Applies `k8s/rbac-prod.yaml` and `k8s/rolebindings-prod.yaml`
6. **Apply Calico RBAC** - Applies `k8s/kind/calico/rbac.yaml`
7. **Run RBAC authorization matrix test** - Executes `scripts/rbac-auth-matrix.sh`

### Expected Outcome

- **All 22 tests pass**: `"Results: 22 passed, 0 failed"` and `"ALL TESTS PASSED"`
- **Build succeeds**: PR can merge
- **RBAC misconfigurations caught early**: Any changes to RBAC rules that break permissions will fail the build

### Failure Handling

If any tests fail, the job exits with non-zero status, blocking the PR merge. The failing test output will indicate which specific permissions are broken, allowing the author to fix the RBAC YAML files before re-running CI.

### Related Changes in This Session

- `.github/workflows/k8s-ci.yml` - Added `apply-rbac` job
- `scripts/rbac-auth-matrix.sh` - Existing test script (no changes needed)
- `k8s/rbac-dev.yaml` - RBAC definitions (no changes needed)
- `k8s/rbac-prod.yaml` - RBAC definitions (no changes needed)
- `k8s/rolebindings-dev.yaml` - RoleBindings (no changes needed)
- `k8s/rolebindings-prod.yaml` - RoleBindings (no changes needed)

### To Run Locally

```bash
# Apply RBAC manifests
kubectl apply -f k8s/namespaces/
kubectl apply -f k8s/rbac-dev.yaml
kubectl apply -f k8s/rbac-prod.yaml
kubectl apply -f k8s/rolebindings-dev.yaml
kubectl apply -f k8s/rolebindings-prod.yaml
kubectl apply -f k8s/kind/calico/rbac.yaml

# Run the test
bash scripts/rbac-auth-matrix.sh
# Expected: Results: 22 passed, 0 failed
# Expected: ALL TESTS PASSED
```
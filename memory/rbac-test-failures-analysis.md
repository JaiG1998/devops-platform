---
name: rbac-test-failures-analysis
description: Analysis of RBAC authorization matrix test failures and fix recommendations
metadata:
  type: project
---

## Issue Summary

The RBAC Authorization Matrix Tests (`scripts/rbac-auth-matrix.sh`) are failing with **15 failures** out of 22 total tests. All failures show `expected=allow, got=deny`, meaning the RBAC rules defined in the YAML files are not being enforced by the cluster.

## Root Cause

The RBAC definitions exist in the repository but have **not been applied to the Kind cluster**. The `kubectl auth can-i` command queries the cluster's live RBAC store, and since the Roles, RoleBindings, and ClusterRoleBindings are not present, all authorization checks default to "deny".

## RBAC Files That Define the Correct Permissions

- `k8s/rbac-dev.yaml` - Viewer and Developer Roles for dev namespace
- `k8s/rbac-prod.yaml` - Viewer and Developer Roles for prod namespace  
- `k8s/rolebindings-dev.yaml` - RoleBindings binding groups to Roles in dev namespace
- `k8s/rolebindings-prod.yaml` - RoleBindings binding groups to Roles in prod namespace
- `k8s/kind/calico/rbac.yaml` - Calico node RBAC (already applied)

## Test Failures Breakdown

### Dev Namespace (7 failures)
- **Viewer**: get pods, list pods, watch pods - expected allow, got deny
- **Developer**: get pods, create deployment, exec into pods, delete pods - expected allow, got deny
- **Admin**: get pods, create deployment, read secrets, delete pods - expected allow, got deny

### Prod Namespace (8 failures)
- **Viewer**: get pods - expected allow, got deny
- **Developer**: create deployment - expected allow, got deny
- **Admin**: get pods, list another namespace - expected allow, got deny

## Fix Required

Apply the RBAC manifests to the cluster:

```bash
# 1. Apply namespaces (if not already created)
kubectl apply -f k8s/namespaces/

# 2. Apply dev namespace RBAC
kubectl apply -f k8s/rbac-dev.yaml
kubectl apply -f k8s/rolebindings-dev.yaml

# 3. Apply prod namespace RBAC
kubectl apply -f k8s/rbac-prod.yaml
kubectl apply -f k8s/rolebindings-prod.yaml

# 4. Verify with the test script
bash scripts/rbac-auth-matrix.sh
```

## Note on CI Integration

The `.github/workflows/k8s-ci.yml` workflow should include a step to apply these RBAC manifests as part of the CI pipeline, or the Kind cluster setup script (`scripts/install-calico-kind.sh`) should apply them after cluster creation.

## Related Changes in This Session

The recent commits have added network policies and other infrastructure changes, but the RBAC objects need to be explicitly applied to the cluster for `kubectl auth can-i` to work correctly.

---
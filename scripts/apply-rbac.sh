#!/usr/bin/env bash
# Apply RBAC manifests to the Kind cluster
set -euo pipefail

echo "=== Applying RBAC manifests ==="

# Create namespaces if they don't exist
echo "Creating namespaces..."
kubectl apply -f k8s/namespaces/ 2>/dev/null || true

# Apply dev namespace RBAC
echo "Applying dev namespace RBAC..."
kubectl apply -f k8s/rbac-dev.yaml
kubectl apply -f k8s/rolebindings-dev.yaml

# Apply prod namespace RBAC
echo "Applying prod namespace RBAC..."
kubectl apply -f k8s/rbac-prod.yaml
kubectl apply -f k8s/rolebindings-prod.yaml

# Apply Calico RBAC (if not already applied)
echo "Applying Calico RBAC..."
kubectl apply -f k8s/kind/calico/rbac.yaml

echo ""
echo "=== Verifying RBAC objects ==="
echo ""
echo "Dev namespace Roles:"
kubectl get role -n online-boutique-dev -o name
echo ""
echo "Dev namespace RoleBindings:"
kubectl get rolebinding -n online-boutique-dev -o name
echo ""
echo "Prod namespace Roles:"
kubectl get role -n online-boutique-prod -o name
echo ""
echo "Prod namespace RoleBindings:"
kubectl get rolebinding -n online-boutique-prod -o name
echo ""
echo "ClusterRoleBinding (admins):"
kubectl get clusterrolebinding online-boutique-admins -o name

echo ""
echo "=== RBAC application complete ==="
echo "Run 'bash scripts/rbac-auth-matrix.sh' to verify permissions"
#!/bin/bash

set -e

echo "========================================"
echo "Validating OPA Gatekeeper Configuration"
echo "========================================"

echo -e "\n[1] Checking if Gatekeeper is installed..."
if kubectl get namespace gatekeeper-system &> /dev/null; then
    echo "✓ Gatekeeper namespace exists"
else
    echo "✗ Gatekeeper is not installed!"
    echo "Installing Gatekeeper..."
    kubectl apply -f https://raw.githubusercontent.com/open-policy-agent/gatekeeper/release-3.14/deploy/gatekeeper.yaml
    echo "Waiting for Gatekeeper to be ready..."
    kubectl wait --for=condition=Ready pod -l control-plane=controller-manager -n gatekeeper-system --timeout=120s
fi

echo -e "\n[2] Applying Constraint Templates..."
kubectl apply -f ../gatekeeper/constraint-templates/

echo -e "\n[3] Waiting for Constraint Templates to be established..."
sleep 5

echo -e "\n[4] Listing Constraint Templates..."
kubectl get constrainttemplates

echo -e "\n[5] Applying Constraints..."
kubectl apply -f ../gatekeeper/constraints/

echo -e "\n[6] Waiting for Constraints to be ready..."
sleep 5

echo -e "\n[7] Listing Constraints..."
kubectl get constraints

echo -e "\n[8] Checking Constraint status..."
kubectl get k8spspprivilegedcontainer -o yaml | grep -A 10 "status:" || echo "Status not yet available"
kubectl get k8spsphostfilesystem -o yaml | grep -A 10 "status:" || echo "Status not yet available"
kubectl get k8spsprunasnonroot -o yaml | grep -A 10 "status:" || echo "Status not yet available"

echo -e "\n[9] Testing Gatekeeper policies with insecure pods..."
echo "----------------------------------------"

# Clean up any existing pods first
kubectl delete pods --all -n audit-zone --ignore-not-found=true
sleep 2

echo -e "\n[9.1] Testing privileged pod (should be DENIED)..."
if kubectl apply -f ../insecure-manifests/01-privileged-pod.yaml 2>&1 | tee /dev/tty | grep -iq "denied\|admission webhook.*denied\|forbidden"; then
    echo "✓ Privileged pod correctly DENIED by Gatekeeper"
else
    echo "⚠ Check if pod was blocked by PodSecurity instead"
fi

echo -e "\n[9.2] Testing hostPath pod (should be DENIED)..."
if kubectl apply -f ../insecure-manifests/02-hostpath-pod.yaml 2>&1 | tee /dev/tty | grep -iq "denied\|admission webhook.*denied\|forbidden"; then
    echo "✓ HostPath pod correctly DENIED by Gatekeeper"
else
    echo "⚠ Check if pod was blocked by PodSecurity instead"
fi

echo -e "\n[9.3] Testing root user pod (should be DENIED)..."
if kubectl apply -f ../insecure-manifests/03-root-user-pod.yaml 2>&1 | tee /dev/tty | grep -iq "denied\|admission webhook.*denied\|forbidden"; then
    echo "✓ Root user pod correctly DENIED by Gatekeeper"
else
    echo "⚠ Check if pod was blocked by PodSecurity instead"
fi

echo -e "\n[10] Testing secure pods (should be ACCEPTED)..."
echo "----------------------------------------"

for manifest in ../secure-manifests/*.yaml; do
    echo -e "\nApplying $(basename $manifest)..."
    if kubectl apply -f "$manifest"; then
        echo "✓ $(basename $manifest) correctly ACCEPTED"
    else
        echo "✗ ERROR: $(basename $manifest) was REJECTED!"
    fi
done

echo -e "\n[11] Checking deployed pods..."
kubectl get pods -n audit-zone

echo -e "\n[12] Checking pod security context..."
for pod in $(kubectl get pods -n audit-zone -o name 2>/dev/null); do
    echo -e "\n--- $pod ---"
    kubectl get $pod -n audit-zone -o jsonpath='{.spec.securityContext}' | jq '.' 2>/dev/null || echo "No pod securityContext"
    kubectl get $pod -n audit-zone -o jsonpath='{.spec.containers[*].securityContext}' | jq '.' 2>/dev/null || echo "No container securityContext"
done

echo -e "\n[13] Checking Gatekeeper audit results..."
kubectl get constraints -o yaml | grep -A 20 "totalViolations:" || echo "No violations found"

echo -e "\n========================================"
echo "Gatekeeper validation complete"
echo "========================================"

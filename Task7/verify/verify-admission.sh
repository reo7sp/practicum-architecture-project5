#!/bin/bash

set -e

echo "========================================"
echo "Verifying PodSecurity Admission Control"
echo "========================================"

# Create namespace with restricted PodSecurity
echo -e "\n[1] Creating namespace 'audit-zone' with restricted PodSecurity..."
kubectl apply -f ../01-create-namespace.yaml

# Wait for namespace to be ready
sleep 2

echo -e "\n[2] Verifying namespace labels..."
kubectl get namespace audit-zone --show-labels

echo -e "\n[3] Testing insecure manifests (should be REJECTED)..."
echo "----------------------------------------"

echo -e "\n[3.1] Testing privileged pod..."
if kubectl apply -f ../insecure-manifests/01-privileged-pod.yaml 2>&1 | grep -q "forbidden\|violates\|denied"; then
    echo "✓ Privileged pod correctly REJECTED"
else
    echo "✗ WARNING: Privileged pod was NOT rejected!"
fi

echo -e "\n[3.2] Testing hostPath pod..."
if kubectl apply -f ../insecure-manifests/02-hostpath-pod.yaml 2>&1 | grep -q "forbidden\|violates\|denied"; then
    echo "✓ HostPath pod correctly REJECTED"
else
    echo "✗ WARNING: HostPath pod was NOT rejected!"
fi

echo -e "\n[3.3] Testing root user pod..."
if kubectl apply -f ../insecure-manifests/03-root-user-pod.yaml 2>&1 | grep -q "forbidden\|violates\|denied"; then
    echo "✓ Root user pod correctly REJECTED"
else
    echo "✗ WARNING: Root user pod was NOT rejected!"
fi

echo -e "\n[4] Testing secure manifests (should be ACCEPTED)..."
echo "----------------------------------------"

for manifest in ../secure-manifests/*.yaml; do
    echo -e "\nApplying $(basename $manifest)..."
    if kubectl apply -f "$manifest"; then
        echo "✓ $(basename $manifest) correctly ACCEPTED"
    else
        echo "✗ ERROR: $(basename $manifest) was REJECTED!"
    fi
done

echo -e "\n[5] Checking deployed pods..."
kubectl get pods -n audit-zone

echo -e "\n========================================"
echo "PodSecurity Admission verification complete"
echo "========================================"

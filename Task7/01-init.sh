#!/bin/bash
set -e -o pipefail -x


minikube delete || true

minikube start --driver=docker

sleep 10

kubectl apply -f https://raw.githubusercontent.com/open-policy-agent/gatekeeper/release-3.14/deploy/gatekeeper.yaml

sleep 10

kubectl wait --for=condition=Ready pod -l control-plane=controller-manager -n gatekeeper-system --timeout=120s

sleep 5

kubectl apply -f 01-create-namespace.yaml

kubectl get namespace audit-zone --show-labels

kubectl apply -f gatekeeper/constraint-templates/privileged.yaml
kubectl apply -f gatekeeper/constraint-templates/hostpath.yaml
kubectl apply -f gatekeeper/constraint-templates/runasnonroot.yaml

sleep 5

kubectl get constrainttemplates

kubectl apply -f gatekeeper/constraints/privileged.yaml
kubectl apply -f gatekeeper/constraints/hostpath.yaml
kubectl apply -f gatekeeper/constraints/runasnonroot.yaml

sleep 5

kubectl get constraints

kubectl apply -f insecure-manifests/01-privileged-pod.yaml 2>&1 | grep -i "forbidden\|denied\|violates" || true
kubectl apply -f insecure-manifests/02-hostpath-pod.yaml 2>&1 | grep -i "forbidden\|denied\|violates" || true
kubectl apply -f insecure-manifests/03-root-user-pod.yaml 2>&1 | grep -i "forbidden\|denied\|violates" || true

kubectl apply -f secure-manifests/01-secure.yaml
kubectl apply -f secure-manifests/02-secure.yaml
kubectl apply -f secure-manifests/03-secure.yaml

sleep 30

kubectl get pods -n audit-zone

kubectl get pods -n audit-zone -o yaml | grep -A 5 "securityContext:"
kubectl get constraints -o yaml | grep -A 10 "totalViolations:" || true
kubectl logs -n gatekeeper-system -l control-plane=controller-manager --tail=20 || true

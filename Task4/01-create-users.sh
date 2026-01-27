#!/bin/bash
set -e -o pipefail -x


CURRENT_CLUSTER=$(kubectl config current-context)

kubectl create serviceaccount viewer --dry-run=client -o yaml | kubectl apply -f -
kubectl create serviceaccount operator --dry-run=client -o yaml | kubectl apply -f -
kubectl create serviceaccount admin --dry-run=client -o yaml | kubectl apply -f -

kubectl apply -f - <<EOF
apiVersion: v1
kind: Secret
metadata:
  name: viewer-token
  annotations:
    kubernetes.io/service-account.name: viewer
type: kubernetes.io/service-account-token
---
apiVersion: v1
kind: Secret
metadata:
  name: operator-token
  annotations:
    kubernetes.io/service-account.name: operator
type: kubernetes.io/service-account-token
---
apiVersion: v1
kind: Secret
metadata:
  name: admin-token
  annotations:
    kubernetes.io/service-account.name: admin
type: kubernetes.io/service-account-token
EOF

sleep 2

VIEWER_TOKEN=$(kubectl get secret viewer-token -o jsonpath='{.data.token}' | base64 -d)
OPERATOR_TOKEN=$(kubectl get secret operator-token -o jsonpath='{.data.token}' | base64 -d)
ADMIN_TOKEN=$(kubectl get secret admin-token -o jsonpath='{.data.token}' | base64 -d)

kubectl config set-credentials viewer --token="$VIEWER_TOKEN"
kubectl config set-context viewer-context \
  --cluster="$CURRENT_CLUSTER" \
  --namespace=default \
  --user=viewer

kubectl config set-credentials operator --token="$OPERATOR_TOKEN"
kubectl config set-context operator-context \
  --cluster="$CURRENT_CLUSTER" \
  --namespace=default \
  --user=operator

kubectl config set-credentials admin --token="$ADMIN_TOKEN"
kubectl config set-context admin-context \
  --cluster="$CURRENT_CLUSTER" \
  --namespace=default \
  --user=admin

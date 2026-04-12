#!/bin/bash
set -e -o pipefail -x


kubectl run front-end-app --image=nginx --labels role=front-end --expose --port 80
kubectl run back-end-api-app --image=nginx --labels role=back-end-api --expose --port 80
kubectl run admin-front-end-app --image=nginx --labels role=admin-front-end --expose --port 80
kubectl run admin-back-end-api-app --image=nginx --labels role=admin-back-end-api --expose --port 80

kubectl get pods -l 'role in (front-end,back-end-api,admin-front-end,admin-back-end-api)'
kubectl get svc -l 'role in (front-end,back-end-api,admin-front-end,admin-back-end-api)'

kubectl apply -f non-admin-api-allow.yaml
kubectl get networkpolicy

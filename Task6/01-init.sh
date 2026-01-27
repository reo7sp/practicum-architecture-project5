#!/bin/bash
set -e -o pipefail -x


minikube delete || true

mkdir -p ~/.minikube/files/etc/ssl/certs
mkdir -p ~/.minikube/files/var/log/kubernetes

cp audit-policy.yaml ~/.minikube/files/etc/ssl/certs/audit-policy.yaml

minikube start --driver=docker \
  --extra-config=apiserver.audit-policy-file=/etc/ssl/certs/audit-policy.yaml \
  --extra-config=apiserver.audit-log-path=/var/log/kubernetes/kube-audit.log \
  --extra-config=apiserver.audit-log-format=json \
  --extra-config=apiserver.audit-log-maxage=7 \
  --extra-config=apiserver.audit-log-maxbackup=10 \
  --extra-config=apiserver.audit-log-maxsize=100

sleep 10

minikube ssh -- 'sudo mkdir -p /var/log/kubernetes && sudo chmod 755 /var/log/kubernetes'
minikube ssh -- 'sudo cat /etc/kubernetes/manifests/kube-apiserver.yaml' > /tmp/kube-apiserver.yaml
python3 patch-apiserver.py /tmp/kube-apiserver.yaml
minikube ssh -- 'sudo tee /etc/kubernetes/manifests/kube-apiserver.yaml' < /tmp/kube-apiserver.yaml > /dev/null

sleep 15

kubectl wait --for=condition=Ready --timeout=90s pod -n kube-system -l component=kube-apiserver || true
minikube ssh -- 'sudo docker ps | grep kube-apiserver'

kubectl get ns
kubectl create ns audit-test
kubectl delete ns audit-test

sleep 3

minikube ssh -- 'sudo ls -lah /var/log/kubernetes/kube-audit.log'
minikube ssh -- 'sudo tail -n 10 /var/log/kubernetes/kube-audit.log | jq -r ".verb + \" \" + .objectRef.resource + \"/\" + .objectRef.name"' || minikube ssh -- 'sudo tail -n 10 /var/log/kubernetes/kube-audit.log'

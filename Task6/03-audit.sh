#!/bin/bash
set -e -o pipefail -x


minikube ssh 'sudo cat /var/log/kubernetes/kube-audit.log' > audit.log

python3 analyze-audit.py audit.log

cat analysis.md

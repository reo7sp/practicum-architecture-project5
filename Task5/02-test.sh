#!/bin/bash
set -x


kubectl exec -it front-end-app -- curl -s --connect-timeout 2 http://back-end-api-app
kubectl exec -it admin-front-end-app -- curl -s --connect-timeout 2 http://admin-back-end-api-app
kubectl exec -it front-end-app -- curl -s --connect-timeout 2 http://admin-back-end-api-app
kubectl exec -it admin-front-end-app -- curl -s --connect-timeout 2 http://back-end-api-app

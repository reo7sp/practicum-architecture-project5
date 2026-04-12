# Задание 7: Аудит и обеспечение соответствия политике безопасности контейнеров

```bash
cd Task7
./01-init.sh
```

```bash
# Небезопасные поды (будут отклонены)
kubectl apply -f insecure-manifests/01-privileged-pod.yaml
kubectl apply -f insecure-manifests/02-hostpath-pod.yaml
kubectl apply -f insecure-manifests/03-root-user-pod.yaml

# Безопасные поды (пройдут)
kubectl apply -f secure-manifests/

# Статус
kubectl get pods -n audit-zone
kubectl get constraints
kubectl get constrainttemplates
```

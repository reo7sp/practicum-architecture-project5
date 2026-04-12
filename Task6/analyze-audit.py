#!/usr/bin/env python3
import json
import sys

if len(sys.argv) < 2:
    print("Usage: python3 analyze-audit.py <audit.log>")
    sys.exit(1)

audit_log = sys.argv[1]

# Загрузка событий
events = []
with open(audit_log, 'r') as f:
    for line in f:
        if line.strip():
            try:
                events.append(json.loads(line))
            except:
                pass

# Фильтрация подозрительных событий
secret_access = []
privileged_pods = []
exec_events = []
rolebinding_events = []
audit_policy_events = []

for event in events:
    obj = event.get('objectRef', {})
    verb = event.get('verb', '')
    
    # Доступ к секретам
    if obj.get('resource') == 'secrets' and verb in ['get', 'list']:
        secret_access.append(event)
    
    # Привилегированные поды
    if obj.get('resource') == 'pods' and verb == 'create':
        req = event.get('requestObject', {})
        containers = req.get('spec', {}).get('containers', [])
        for c in containers:
            if c.get('securityContext', {}).get('privileged'):
                privileged_pods.append(event)
                break
    
    # kubectl exec
    if verb == 'create' and obj.get('subresource') == 'exec':
        exec_events.append(event)
    
    # RoleBinding с cluster-admin
    if obj.get('resource') in ['rolebindings', 'clusterrolebindings'] and verb in ['create', 'update']:
        req = event.get('requestObject', {})
        if req.get('roleRef', {}).get('name') in ['cluster-admin', 'admin']:
            rolebinding_events.append(event)
    
    # audit-policy
    if 'audit-policy' in json.dumps(event).lower():
        audit_policy_events.append(event)

# Сохранение audit-extract.json
suspicious = {
    'secret_access': secret_access,
    'privileged_pods': privileged_pods,
    'exec_events': exec_events,
    'rolebinding_events': rolebinding_events,
    'audit_policy_events': audit_policy_events
}

with open('audit-extract.json', 'w') as f:
    json.dump(suspicious, f, indent=2)

# Генерация analysis.md
report = []
report.append("# Отчёт по результатам анализа Kubernetes Audit Log\n")
report.append("## Подозрительные события\n")

# 1. Доступ к секретам
report.append("### 1. Доступ к секретам\n")
if secret_access:
    e = secret_access[0]
    user = e.get('user', {}).get('username', 'N/A')
    ns = e.get('objectRef', {}).get('namespace', 'N/A')
    name = e.get('objectRef', {}).get('name', 'N/A')
    report.append(f"- **Кто**: {user}\n")
    report.append(f"- **Где**: namespace `{ns}`, secret `{name}`\n")
    report.append(f"- **Почему подозрительно**: Несанкционированный доступ к секретам может привести к утечке данных\n")
    report.append(f"- **Всего событий**: {len(secret_access)}\n")
else:
    report.append("- Не обнаружено\n")

# 2. Привилегированные поды
report.append("\n### 2. Привилегированные поды\n")
if privileged_pods:
    e = privileged_pods[0]
    user = e.get('user', {}).get('username', 'N/A')
    ns = e.get('objectRef', {}).get('namespace', 'N/A')
    name = e.get('objectRef', {}).get('name', 'N/A')
    report.append(f"- **Кто**: {user}\n")
    report.append(f"- **Где**: namespace `{ns}`, pod `{name}`\n")
    report.append(f"- **Комментарий**: Привилегированный режим дает полный доступ к хосту\n")
    report.append(f"- **Всего событий**: {len(privileged_pods)}\n")
else:
    report.append("- Не обнаружено\n")

# 3. kubectl exec
report.append("\n### 3. Использование kubectl exec в чужом поде\n")
if exec_events:
    e = exec_events[0]
    user = e.get('user', {}).get('username', 'N/A')
    ns = e.get('objectRef', {}).get('namespace', 'N/A')
    name = e.get('objectRef', {}).get('name', 'N/A')
    report.append(f"- **Кто**: {user}\n")
    report.append(f"- **Где**: namespace `{ns}`, pod `{name}`\n")
    report.append(f"- **Что делал**: Выполнение команд в поде\n")
    report.append(f"- **Всего событий**: {len(exec_events)}\n")
else:
    report.append("- Не обнаружено\n")

# 4. RoleBinding
report.append("\n### 4. Создание RoleBinding с правами cluster-admin\n")
if rolebinding_events:
    e = rolebinding_events[0]
    user = e.get('user', {}).get('username', 'N/A')
    ns = e.get('objectRef', {}).get('namespace', 'N/A')
    name = e.get('objectRef', {}).get('name', 'N/A')
    role = e.get('requestObject', {}).get('roleRef', {}).get('name', 'N/A')
    report.append(f"- **Кто**: {user}\n")
    report.append(f"- **Где**: namespace `{ns}`, binding `{name}`\n")
    report.append(f"- **К чему привело**: Предоставление роли `{role}` - полный контроль над кластером\n")
    report.append(f"- **Всего событий**: {len(rolebinding_events)}\n")
else:
    report.append("- Не обнаружено\n")

# 5. audit-policy
report.append("\n### 5. Удаление audit-policy.yaml\n")
if audit_policy_events:
    e = audit_policy_events[0]
    user = e.get('user', {}).get('username', 'N/A')
    report.append(f"- **Кто**: {user}\n")
    report.append(f"- **Возможные последствия**: Отключение аудита скроет дальнейшую активность атакующего\n")
    report.append(f"- **Всего событий**: {len(audit_policy_events)}\n")
else:
    report.append("- Не обнаружено\n")

# Вывод
report.append("\n## Вывод\n")
total = len(secret_access) + len(privileged_pods) + len(exec_events) + len(rolebinding_events) + len(audit_policy_events)
report.append(f"Обнаружено подозрительных событий: **{total}**\n\n")

with open('analysis.md', 'w') as f:
    f.write(''.join(report))

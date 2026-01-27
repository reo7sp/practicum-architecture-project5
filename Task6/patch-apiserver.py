#!/usr/bin/env python3
import yaml
import sys

manifest_path = sys.argv[1]

with open(manifest_path, 'r') as f:
    manifest = yaml.safe_load(f)

volume_mount = {
    'mountPath': '/var/log/kubernetes',
    'name': 'var-log-kubernetes',
    'readOnly': False
}

volume = {
    'name': 'var-log-kubernetes',
    'hostPath': {
        'path': '/var/log/kubernetes',
        'type': 'DirectoryOrCreate'
    }
}

container = manifest['spec']['containers'][0]
if 'volumeMounts' not in container:
    container['volumeMounts'] = []

if not any(vm.get('name') == 'var-log-kubernetes' for vm in container['volumeMounts']):
    container['volumeMounts'].append(volume_mount)

if 'volumes' not in manifest['spec']:
    manifest['spec']['volumes'] = []

if not any(v.get('name') == 'var-log-kubernetes' for v in manifest['spec']['volumes']):
    manifest['spec']['volumes'].append(volume)

with open(manifest_path, 'w') as f:
    yaml.dump(manifest, f, default_flow_style=False, sort_keys=False)

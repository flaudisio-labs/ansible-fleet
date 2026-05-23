# Playbooks

This directory contains Ansible playbooks used for machine provisioning. They are organized in subfolders
according to targets' providers or playbook types. Example:

```text
playbooks/
├── homelab/
│   └── nomad-servers.yml
├── maintenance/
│   ├── debug-vars.yml
│   └── maint-system-update.yml
└── oci/
    └── wireguard.yml
```

## Playbook naming system

Playbook filenames _may_ use one of the predefined prefixes below:

| Prefix | Description |
| ------ | ----------- |
| `adhoc-*` | One-off playbooks that can be used on the CLI or in Semaphore. These are typically for basic tasks. |
| `debug-*` | Playbooks for debugging tasks (e.g. variable dumping). |
| `maint-*` | Playbooks for maintenance tasks (e.g. Ansible setup and system updates). |

## Related links

Inspiration:

- https://infra.rocky.page/guidelines/awx_scm_guidelines/
- https://infra.rocky.page/guidelines/awx_scm_guidelines/#playbook-naming-system
- https://git.resf.org/infrastructure/ansible-ops-management
- https://github.com/rocky-linux/infrastructure/tree/main/ansible/playbooks

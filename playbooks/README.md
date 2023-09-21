# Playbooks

This directory contains the playbooks used for provisioning servers and applications. They are organized in subfolders
according to target cloud providers. Example:

```
inventories/
└ oracle/
  └ production/
    └ wireguard.ini

playbooks/
└ oracle/
  └ role-wireguard.yml
```

## Playbook naming system

Playbook filenames **must** use one of the predefined prefixes below.

| Prefix | Description |
|--------|-------------|
| `adhoc-*` | One-off playbooks that can be used on the CLI or in Semaphore. These are typically for basic tasks. |
| `maint-*` | Playbooks for maintenance tasks (e.g. Ansible setup and system updates). |
| `debug-*` | Playbooks for debugging tasks (e.g. variable dumping). |
| `role-*` | Playbooks for provisioning full services and/or stacks. |

## Related links

Inspiration:

- https://wiki.rockylinux.org/team/infrastructure/awx_scm_guidelines/#playbook-naming-system
- https://git.resf.org/infrastructure/ansible-ops-management
- https://github.com/rocky-linux/infrastructure/tree/main/ansible/playbooks

# Playbooks

This directory contains Ansible playbooks used for machine provisioning. They are organized in subfolders
according to targets' providers or playbook types:

```text
playbooks/
├── homelab/
│   ├── dell-01.yml
│   ├── monitoring-servers.yml
│   └── nomad-stack.yml
├── maintenance/
│   ├── debug-vars.yml
│   └── system-update.yml
└── oci/
    └── wireguard.yml
```

The tree above is illustrative, not exhaustive. Directory layout is a fact worth stating because it
changes rarely; the individual filenames are not, because they change often. See
[Finding a playbook](#finding-a-playbook) for the commands that list them.

## Playbook naming

Filenames describe what the playbook acts on, or the operation it performs. There is no enforced prefix
scheme; a consistent, descriptive name is the only requirement. In practice:

| Pattern | Usage | Current examples |
| ------- | ----- | ---------------- |
| `<host>.yml` | Deploys one physical host from scratch. | `homelab/asus-01.yml`, `homelab/dell-01.yml`, `homelab/hp-01.yml` |
| `<service>-<role>.yml` | Deploys a group for one service. | `homelab/nomad-servers.yml`, `homelab/monitoring-agents.yml` |
| `<stack>.yml` | Aggregates playbooks with `import_playbook`. | `homelab/nomad-stack.yml` |
| `debug-*` | Debugging aids: variable or fact dumping. | `maintenance/debug-vars.yml`, `maintenance/debug-local-facts.yml` |
| `<verb>-<object>.yml` | Operational or maintenance tasks. | `maintenance/system-update.yml`, `maintenance/run-command.yml` |

Per-host playbooks exist because each machine has a different role list. When a host's role list can be
expressed as a group membership instead, prefer a group-targeted playbook so the two do not drift.

## Finding a playbook

This README deliberately does not list every playbook. Such a list rots the moment a file is renamed
or removed, and `git log` shows this directory has been reshuffled many times. The files are the source
of truth, so query them instead:

```bash
# Which group does each playbook target?
grep -rn '^  hosts:' playbooks/ | sed 's|playbooks/||;s|:  hosts: | |'

# Same, but with each play's name
awk '/^- name:/{n=substr($0,9)} /^  hosts:/{printf "%-42s %-22s %s\n", FILENAME, $2, n}' \
  playbooks/*/*.yml | sed 's|playbooks/||'

# What roles does a playbook apply?
grep 'role:' playbooks/oci/fleet.yml

# Which playbooks honour the rolling-update `run_serial` variable?
grep -rln run_serial playbooks/

# Which maintenance playbooks prompt before running?
grep -rln vars_prompt playbooks/
```

Directories are the only structural fact that needs stating:

- `homelab/` -- bare metal and VM deployments.
- `oci/` -- Oracle Cloud deployments.
- `maintenance/` -- operational tasks, safe to run against `all`.

To add a playbook, create the file in the directory matching its target and follow the naming patterns
above. No edit to this README is required.

## Running a playbook

Playbooks need an inventory and, because Ansible lives inside the `mise` environment, the `run` wrapper:

```bash
./run -i inventories/homelab/bare-metal.ini playbooks/homelab/dell-01.yml
./run -i inventories/oci/servers.ini playbooks/oci/fleet.yml
```

## Related links

Inspiration:

- https://infra.rocky.page/guidelines/awx_scm_guidelines/
- https://infra.rocky.page/guidelines/awx_scm_guidelines/#playbook-naming-system
- https://git.resf.org/infrastructure/ansible-ops-management
- https://github.com/rocky-linux/infrastructure/tree/main/ansible/playbooks

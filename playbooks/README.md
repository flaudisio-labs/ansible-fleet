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

## Playbook inventory

### `homelab/`

| Playbook | Target | Purpose |
| -------- | ------ | ------- |
| `asus-01.yml` | `asus-01` | Base, netplan, lxd, monitoring exporters |
| `dell-01.yml` | `dell-01` | Base, netplan, KVM/km2, AdGuard, Caddy, NFS, backups, exporters |
| `hp-01.yml` | `hp-01` | Base, netplan, docker, Consul, Nomad, backups, exporters |
| `monitoring-agents.yml` | `monitoring_agents` | Alloy log/metric shipping |
| `monitoring-servers.yml` | `monitoring_servers` | Loki, Alertmanager, Prometheus, Grafana |
| `nomad-clients.yml` | `nomad_clients` | Nomad client agents |
| `nomad-servers.yml` | `nomad_servers` | Nomad server agents |
| `nomad-stack.yml` | — | Imports `nomad-servers.yml` then `nomad-clients.yml` |

### `oci/`

| Playbook | Target | Purpose |
| -------- | ------ | ------- |
| `fleet.yml` | `fleet` | Base, iptables, docker, Consul, Nomad, backups, Alloy |
| `wireguard.yml` | `wireguard` | WireGuard server |

### `maintenance/`

| Playbook | Target | Purpose |
| -------- | ------ | ------- |
| `backup.yml` | `all` | Run restic backup tasks |
| `cleanup-semaphore-cache.yml` | `all` | Clear the Semaphore working-directory cache |
| `debug-local-facts.yml` | `all` | Dump facts gathered with `ansible.builtin.setup` |
| `debug-vars.yml` | `all` | Dump the `vars` and `environment` dictionaries |
| `fix-nomad-server-peers.yml` | `nomad_servers` | Repair the Nomad server peer set (prompts for confirmation) |
| `perf-tests.yml` | `all` | Ad-hoc performance checks on file operations |
| `ping.yml` | `all` | Connectivity check, with an optional delay between hosts |
| `run-command.yml` | `all` | Run an arbitrary command on a host group |
| `system-reboot.yml` | `all` | Reboot nodes, one at a time (prompts for confirmation) |
| `system-update.yml` | `all` | Upgrade all system packages, one host at a time |

The rolling-update playbooks — `backup.yml`, `perf-tests.yml`, `ping.yml`, `run-command.yml`,
`system-reboot.yml`, `system-update.yml` and `oci/fleet.yml` — accept an optional `run_serial`
variable that controls batching via `serial: "{{ run_serial | default(...) }}"`.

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

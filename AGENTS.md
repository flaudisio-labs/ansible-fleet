# AGENTS.md

For AI agents: this repository manages infrastructure via Ansible + Semaphore.
To make a change, edit the relevant config file, lint it, then rollout via Semaphore.

## Setup

```bash
mise install          # Install Python, uv, shellcheck, etc.
mise run install      # Install Ansible + Galaxy deps
```

## Repository structure

```text
playbooks/            # Ansible playbooks
  homelab/            # Bare metal + VM deployments
  oci/                # Oracle Cloud deployments
  maintenance/        # Operational tasks (ping, reboot, backup, etc.)
inventories/          # Hosts + group_vars/host_vars (some vault-encrypted)
roles/local/          # Custom Ansible roles (one per component)
config/               # Prometheus alert rules
collections/          # Ansible collections (public/ + local/)
scripts/              # Helper scripts
```

## Making infrastructure changes

1. **Find the variable** -- versions and config live in:
   - **Role defaults**: `roles/local/<component>/defaults/main.yml`
   - **Inventory overrides**: `inventories/<env>/group_vars/<group>/main.yml`
   - **Host overrides**: `inventories/<env>/host_vars/<host>/main.yml`

2. **Edit the file** and run lint:

   ```bash
   mise run pre-commit
   ```

3. **Rollout via Semaphore** -- find the right template, then:

   ```python
   semaphore_run_task(project_id=1, template_id=<id>, environment_id=2)
   ```

   Use `params={"tags": ["<tag>"]}` to limit the run to a specific role/tag.

4. **Monitor**: `semaphore_get_task(1, <task_id>)`, `semaphore_get_task_output(1, <task_id>)`

## Semaphore reference

- **Project**: Labs (id=1)
- **Environment**: Labs - default (id=2)

| Template | Playbook | Hosts |
|----------|----------|-------|
| Home - dell-01 (id=3) | `playbooks/homelab/dell-01.yml` | dell-01 (bare metal KVM/NFS/DNS) |
| Home - hp-01 (id=17) | `playbooks/homelab/hp-01.yml` | hp-01 (bare metal Nomad client) |
| Home - nomad-servers (id=5) | `playbooks/homelab/nomad-servers.yml` | nomad_servers VMs |
| Home - nomad-clients (id=6) | `playbooks/homelab/nomad-clients.yml` | nomad_clients VMs |
| Home - monitoring-servers (id=4) | `playbooks/homelab/monitoring-servers.yml` | monitoring_servers VMs |
| Home - monitoring-agents (id=13) | `playbooks/homelab/monitoring-agents.yml` | monitoring_agents VMs |
| OCI - fleet (id=7) | `playbooks/oci/fleet.yml` | 3-instance Consul+Nomad cluster |
| OCI - wireguard (id=8) | `playbooks/oci/wireguard.yml` | WireGuard VPN server |
| Maint - Ping (id=1) | `playbooks/maintenance/ping.yml` | all |
| Maint - Update system (id=2) | `playbooks/maintenance/system-update.yml` | all |
| Maint - Reboot system (id=11) | `playbooks/maintenance/system-reboot.yml` | all |
| Maint - Backup system (id=9) | `playbooks/maintenance/backup.yml` | all |
| Maint - Run command (id=10) | `playbooks/maintenance/run-command.yml` | all |
| Homelab - Fix Nomad peers (id=12) | `playbooks/maintenance/fix-nomad-server-peers.yml` | nomad_servers |
| Semaphore - Cleanup cache (id=14) | `playbooks/maintenance/cleanup-semaphore-cache.yml` | localhost |

## Version location reference

### Core infrastructure (HashiCorp)

| Component | Where | Variable |
|-----------|-------|----------|
| Consul | `roles/local/consul/defaults/main.yml` | `consul_version` |
| Nomad | `roles/local/nomad/defaults/main.yml` | `nomad_version` |
| Nomad CNI | `roles/local/nomad/defaults/main.yml` | `nomad_cni_plugins_version` |

### Monitoring stack

| Component | Where | Variable |
|-----------|-------|----------|
| Loki | `inventories/homelab/group_vars/monitoring_servers/main.yml` | `loki_version` |
| Prometheus | same file | `prometheus_version` |
| Grafana | same file | `grafana_version` |
| Alertmanager | same file | `alertmanager_version` |
| Alloy (agent) | `roles/local/ft-alloy/defaults/main.yml` | `ft_alloy_alloy_version` |
| SMART exporter | `roles/local/smartctl-exporter/defaults/main.yml` | `smartctl_exporter_version` |
| Libvirt exporter | `roles/local/libvirt-exporter/defaults/main.yml` | `libvirt_exporter_version` |

### Host-level services

| Component | Where | Variable |
|-----------|-------|----------|
| Restic (CLI) | `roles/local/restic/defaults/main.yml` | `restic_version` |
| Resticprofile | `roles/local/resticprofile/defaults/main.yml` | `resticprofile_version` |
| Caddy | `roles/local/caddy/defaults/main.yml` | `caddy_version` |
| AdGuard Home | `roles/local/adguardhome/defaults/main.yml` | `adguardhome_version` |
| WireGuard Portal | `roles/local/wg-portal/defaults/main.yml` | `wg_portal_version` |
| AWS CLI | `roles/local/aws-cli/defaults/main.yml` | `awscli_version` |
| Vigil | `roles/local/vigil/defaults/main.yml` | `vigil_version` |

### Docker-based services (deployed via Nomad jobs, not playbooks)

| Component | Where | Variable |
|-----------|-------|----------|
| Semaphore Server | `roles/local/semaphore-docker/defaults/main.yml` | `semaphore_server_image_tag` |
| Restic Server | `roles/local/restic-server-docker/defaults/main.yml` | `restic_server_image_tag` |
| Syncthing | `roles/local/syncthing-docker/defaults/main.yml` | `syncthing_image_tag` |
| Cloudflared | `roles/local/cloudflared-docker/defaults/main.yml` | `cloudflared_image_tag` |
| Caddy (Docker) | `roles/local/caddy-docker/defaults/main.yml` | `caddy_image_tag` |
| FRPS | `roles/local/frps-docker/defaults/main.yml` | `frps_version` |
| Password Pusher | `roles/local/pwpush-docker/defaults/main.yml` | `pwpush_image_tag` |
| Transfer.sh | `roles/local/transfer-docker/defaults/main.yml` | `transfer_image_tag` |
| Vigil (Docker) | `roles/local/vigil-docker/defaults/main.yml` | `vigil_image_tag` |
| Atlantis | `roles/local/atlantis-docker/defaults/main.yml` | `atlantis_image_tag` |

Note: Docker-based service versions only matter if the Nomad job references the role's
generated docker-compose.yml or if you're rebuilding images locally. Most are managed
through Nomad job definitions rather than Ansible playbooks.

## Deployment order

Some components depend on others. When deploying a host from scratch:

```text
base -> netplan/filesystem -> docker -> consul -> nomad -> ft-alloy
```

Monitoring depends on the monitoring servers being up for Alloy agents to push to.

## Tags

Most playbooks support Ansible tags to limit execution scope. Common tags:

- Playbook-specific: `loki`, `prometheus`, `grafana`, `consul`, `nomad`, `alloy`, `base`, `restic`, `caddy`, `adguardhome`
- `monitoring` covers Prometheus + Loki + Alertmanager + Grafana

Example: deploy only Loki on monitoring servers:

```python
semaphore_run_task(1, 4, environment_id=2, params={"tags": ["loki"]})
```

## Security

- **Vault**: `ansible-vault` encrypts all `vault.yml` files. Password via Doppler.
- **Never commit**: plaintext secrets, `.pem`, `.key`, `.crt` files, vault passwords
- **Tokens**: passed via env vars, never committed to files
- **Pre-commit** enforces: yamllint, shellcheck, no private keys, no merge conflicts

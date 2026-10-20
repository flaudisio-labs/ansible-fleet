# AGENTS.md

For AI agents: this repository manages infrastructure via Ansible + Semaphore.
To make a change, edit the relevant config file, lint it, then rollout via Semaphore.

## Setup

```bash
mise install                                 # Tools (Python, uv, shellcheck, sops, ...)
mise run install                             # Ansible + Galaxy roles/collections
doppler login && mise run sops:key           # Install the SOPS age key from Doppler
```

`roles/public/` and `collections/public/` are git-ignored and created by `mise run install`.

## Running Ansible

Ansible lives inside the `mise` environment, so `ansible-playbook` is not on `PATH` by default:

```bash
./run shell                                            # shell with the mise env loaded
./run -i inventories/oci/servers.ini playbooks/oci/fleet.yml   # wraps ansible-playbook
./run ansible all -i ... -m ping                       # wrap any other ansible binary
```

`ansible.cfg` sets `roles_path=roles/public:roles/local`,
`collections_path=collections/public:collections/local`, and enables the `community.sops` vars plugin,
which decrypts `vault.sops.yml` files with the age key installed by `mise run sops:key`.

## Repository structure

```text
playbooks/            # Ansible playbooks
  homelab/            # Bare metal + VM deployments
  oci/                # Oracle Cloud deployments
  maintenance/        # Operational tasks (ping, reboot, backup, etc.)
inventories/          # Hosts + group_vars/host_vars (some SOPS-encrypted)
roles/local/          # Custom roles maintained here (roles/public/ is Galaxy, git-ignored)
config/               # Prometheus alert rules, Alertmanager + resticprofile templates
collections/          # public/ from Galaxy (git-ignored) + local/ maintained here
scripts/              # Helper scripts
```

## Commit conventions

Follow [Conventional Commits](https://www.conventionalcommits.org/): `type(scope): description`

**Types:** `chore`, `fix`, `feat`, `docs`, `refactor`, `revert`

**Scope rules:**

- Role changes: `roles/<component>` (e.g., `roles/km2`, `roles/nomad`)
- Inventory/group changes: `homelab`, `homelab/<host>`, `homelab/monitoring`, `oci`
- Config/tooling: `mise`, `prek`, `requirements`

**Version bumps** use `chore` and must NOT include the `v` prefix:

| Good | Bad |
|------|-----|
| `chore(homelab/monitoring): bump Grafana to 13.0.3` | `bump Grafana to v13.0.3` |
| `chore(roles/ft-alloy): bump Alloy to 1.17.0` | `bump Alloy to v1.17.0` |

**Other examples:**

- `fix(roles/km2): hook mode rule missing nested dns.record path`
- `refactor(roles/ft-alloy): move livedebugging config to variable`
- `revert: bump loki back to 3.7.2`

## Making infrastructure changes

1. **Find the variable** -- versions and config live in:
   - **Role defaults**: `roles/local/<component>/defaults/main.yml`
   - **Inventory overrides**: `inventories/<env>/group_vars/<group>/main.yml`
   - **Host overrides**: `inventories/<env>/host_vars/<host>/main.yml`

2. **Discover the latest version** -- for version bumps, check the upstream GitHub releases API:

   ```python
   # Use webfetch to get the latest release
   webfetch("https://api.github.com/repos/<org>/<repo>/releases/latest")
   # The tag_name field (e.g. "v3.7.3") contains the latest version
   ```

3. **Edit the file**:

   ```bash
   # Edit the relevant main.yml to set the new version
   ```

4. **Lint**:

   ```bash
   mise run lint
   ```

   Pre-existing lint failures in unrelated files do not block deployment; focus on yamllint passing.

5. **Commit and push** -- Semaphore pulls from the `main` branch, so changes must be committed and pushed before rollout:

   ```bash
   git add <path-to-edited-file>
   git commit -m "type(scope): description"  # see Commit conventions above
   git push
   ```

   Prek hooks run automatically on `git commit`. If they fail, fix the issues and retry.

6. **Rollout via Semaphore** -- load the `semaphore-operations` skill
   (`.opencode/skills/semaphore-operations/`) and follow it. It discovers templates and
   inventories dynamically; never hardcode template IDs. Changes must be pushed first (step 5).

## Version location reference

Versions follow a consistent pattern: `roles/local/<component>/defaults/main.yml` holds the default,
and `inventories/<env>/group_vars/<group>/main.yml` overrides it for specific environments.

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

## Security

- **Secrets**: `sops` encrypts all `vault.sops.yml` files with an age key stored in Doppler.
- **Editing secrets**: `mise exec -- sops edit inventories/<env>/.../vault.sops.yml`
- **Never commit**: plaintext secrets, `.pem`, `.key`, `.crt` files, the age private key
- **Tokens**: passed via env vars, never committed to files
- **Prek** enforces: yamllint, shellcheck, no private keys, no merge conflicts

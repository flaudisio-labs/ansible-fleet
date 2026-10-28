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
which decrypts `secrets.sops.yml` files with the age key installed by `mise run sops:key`.

## Repository structure

```text
playbooks/            # Ansible playbooks
  homelab/            # Bare metal + VM deployments
  oci/                # Oracle Cloud deployments
  maintenance/        # Operational tasks (ping, reboot, backup, etc.)
inventories/          # Hosts + group_vars/host_vars (some SOPS-encrypted)
  homelab/            # bare-metal.ini + dynamic compute inventory (vms.ftlabs.yml)
  oci/                # servers.ini
  localhost/          # Single-host inventory for local-only runs
roles/local/          # Custom roles maintained here (roles/public/ is Galaxy, git-ignored)
collections/          # public/ from Galaxy (git-ignored) + local/ maintained here
config/               # Prometheus alert rules, Alertmanager + resticprofile templates
docs/                 # Secrets cookbook and Semaphore secrets guide
scripts/              # Repo tooling (check-doc-paths.py)
run                   # Wrapper that runs Ansible inside the mise environment
```

## Documentation rules

Docs describe structure and conventions; they must not cache lists of files. A list of playbooks or
versions goes stale the first time a file is renamed, and this repository has been reshuffled many
times. Prefer a command the reader can run over a table someone has to maintain.

Path references in markdown are enforced by `scripts/check-doc-paths.py`, which runs in CI via
`mise run lint:docs`. It fails when a backticked path (`` `roles/local/foo/defaults/main.yml` ``) does
not exist. If you rename or delete a file, update the docs that mention it -- CI will tell you which.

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
| `chore(roles/grafana-docker): bump Grafana to 13.2.5` | `bump Grafana to v13.2.5` |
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

Two naming conventions are in use, so do not guess which applies:

- **Binary roles** (Consul, Nomad, restic, Caddy, AdGuard, ...) use `<component>_version`.
- **Container roles** (Loki, Prometheus, Grafana, Alertmanager) use `<component>_image_tag`, because
they pin a Docker image tag rather than a release. Their directories carry a `-docker` suffix
(`roles/local/grafana-docker/defaults/main.yml`), and the monitoring stack pins its versions only
there -- no inventory override.

Rather than a table that goes stale when a variable is renamed, query the tree:

```bash
# Every version-like variable in a role's defaults
grep -rnE '^[a-z0-9_]+_(version|image_tag):' roles/local/*/defaults/main.yml

# Where a specific component pins its version (default, then env overrides)
grep -rn 'grafana_image_tag' roles/local inventories

# Every version-like override in the inventories
grep -rnE '^[a-z0-9_]+_(version|image_tag):' inventories
```

The defaults directory is always the first place to look; inventory `group_vars`/`host_vars` only hold
overrides. `grep -rn 'grafana_image_tag' roles/local inventories` answers "what is it and who overrides
it" in one command, with no file to update afterwards.

## Deployment order

Some components depend on others. When deploying a host from scratch:

```text
base -> netplan/filesystem -> docker -> consul -> nomad -> ft-alloy
```

Monitoring depends on the monitoring servers being up for Alloy agents to push to.

## Security

- **Secrets**: `sops` encrypts all `secrets.sops.yml` files with an age key stored in Doppler.
- **Editing secrets**: `sops edit inventories/<env>/.../secrets.sops.yml`
- **Never commit**: plaintext secrets, `.pem`, `.key`, `.crt` files, the age private key
- **Tokens**: passed via env vars, never committed to files
- **Prek** enforces: yamllint, shellcheck, no private keys, no merge conflicts

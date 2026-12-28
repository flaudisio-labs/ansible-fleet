# AGENTS.md

Ansible roles and playbooks for homelab and Oracle Cloud hosts, rolled out through Semaphore. A
change is live only after it is committed, pushed to `main`, and rolled out -- Semaphore deploys
from `main`, not from your working tree.

## Setup

```bash
mise install                         # tools (Python, uv, shellcheck, sops, ...)
mise run install                     # hashed venv deps + git-pinned roles/collections
doppler login && mise run sops:key   # age key from Doppler into the SOPS_AGE_KEY_FILE path
```

`roles/public/` and `collections/public/` are git-ignored, filled by `mise run install`, wiped by
`mise run clean`. `ansible.cfg` enables the `community.sops.sops` vars plugin, so playbooks that
touch `secrets.sops.yml` fail to decrypt without the age key -- run `mise run sops:key` before
debugging those failures.

## Python dependencies

`requirements.in` declares top-level Python dependencies and their rationale; `requirements.txt` is
the generated lockfile with every transitive package pinned and hashed. Never edit
`requirements.txt` by hand: change `requirements.in` and run `mise run requirements:lock` (pass
`--upgrade` to re-resolve versions). Resolution uses the Python version pinned in `mise.toml`.
`mise run install` uses `uv pip install --require-hashes`, so every artifact is verified against the
recorded SHA-256 hash.

## External dependencies

`requirements.yml` installs every external collection and role directly from its GitHub repository,
not from Galaxy. Pin `version` to the release commit hash and keep the tag in a trailing comment:

```yaml
- name: ansible.posix
  source: https://github.com/ansible-collections/ansible.posix.git
  type: git
  version: e98d9a0756458be1ac710988498000973889075c  # tag 2.2.2
```

Resolve tags with `git ls-remote --tags <repo>` (use the peeled `^{}` commit for annotated tags) and
bump the hash and tag comment together. Roles also need `name` and `scm: git`. List transitive
collections explicitly as well: `ansible-galaxy` otherwise resolves collection dependencies from
Galaxy. `mise run install` passes `--offline` to collection install and `--no-deps` to role install,
so a missing pinned transitive collection or role fails instead of silently coming from Galaxy. Do
not configure Galaxy server variables; `ANSIBLE_CONFIG` in `mise.toml` points every Ansible and
molecule subprocess at `ansible.cfg`, so collection lookups stay in `collections/` and never fall
back to Galaxy. `ansible-lint` runs with `--offline` because reinstalling commit-pinned git
collections trips its semver check, while `mise run install` already installs them.

## Nothing is on PATH outside mise

`ansible-playbook`, `ansible-lint` and `molecule` live in the mise environment. Use `./run`, which
prepends `ansible-playbook` unless the first argument starts with `ansible`, or `mise exec --`:

```bash
./run shell                                                    # shell with the env loaded
./run -i inventories/oci/servers.ini playbooks/oci/fleet.yml
./run ansible all -i inventories/homelab/bare-metal.ini -m ping
mise exec -- molecule test                                     # anything else
```

## Checks

| Command | Runs |
| --- | --- |
| `mise run lint` | prek hooks: yamllint, markdownlint, shellcheck, betterleaks, merge guards |
| `mise run lint:ansible` | ansible-lint over the tree with SOPS vars plugin disabled and `--offline` |
| `mise run lint:docs` | fails when a backticked markdown path does not exist (`scripts/check-doc-paths.py`) |
| `mise run test:role` | `molecule test` for the role in the current directory |

CI runs install, the three lint tasks, and the molecule scenario of every changed role
(`.github/workflows/molecule.yml`, matrix over `roles/local/*`); a change to `requirements.txt`,
`requirements.yml`, `ansible.cfg` or `mise.toml` runs every scenario. `mise run lint` does **not**
run ansible-lint, so a role change needs both.

## Repository structure

```text
playbooks/            # homelab (bare metal + VMs), oci, maintenance
inventories/          # homelab (bare-metal.ini + dynamic vms.ftlabs.yml), oci, localhost
roles/local/          # roles maintained here (roles/public/ is external and git-ignored)
collections/          # public/ external (git-ignored) + local/ maintained here
config/               # resticprofile templates
docs/                 # secrets cookbook, Semaphore secrets guide
scripts/              # repo tooling
run                   # wrapper that runs Ansible inside the mise environment
```

## Role tests (molecule, docker driver)

Run from the role directory: `cd roles/local/<role> && mise run test:role`. Every scenario tests
Ubuntu 24.04 and 26.04 and copies the same conventions from the `ansible-role-development` skill --
read it before writing a new role.

- Molecule 26 uses the platform `name` verbatim as the container and inventory host name; it no
  longer appends the scenario name. Keep the role inside it (`name: kvm-ubuntu2404`): a bare
  `ubuntu2404` collides with every other role and with a second run of the same role, which shows up
  as `Module result deserialization failed` or a container vanishing mid-run.
- `MOLECULE_PLATFORM_PREFIX` overrides that prefix (`${MOLECULE_PLATFORM_PREFIX:-kvm-}ubuntu2404`)
  when two runs of the same role must overlap, and
  `MOLECULE_EPHEMERAL_DIRECTORY=/tmp/<unique>` stops them sharing `~/.ansible/tmp/molecule.*` state.
- A scenario needs `ANSIBLE_ROLES_PATH: ${MOLECULE_PROJECT_DIRECTORY}/..` (roles sit one level below
  the repo root) and `role_name_check: 2` (directories like `aws-cli` break Galaxy's name pattern).

## Making a change

1. Find the value: role default in `roles/local/<component>/defaults/main.yml`, environment override
   in `inventories/<env>/group_vars/<group>/main.yml`, host override in
   `inventories/<env>/host_vars/<host>/main.yml`.
2. For a version bump, take `tag_name` from
   `https://api.github.com/repos/<org>/<repo>/releases/latest` and drop the `v` prefix.
3. Lint, and for role changes run the scenario: `mise run lint && mise run lint:ansible`, then
   `mise run test:role` from the role directory.
4. Commit and push (see Commit conventions); prek hooks run on commit and fix some issues for you.
5. Roll out with the `semaphore-operations` skill (`.agents/skills/semaphore-operations/`): it
   discovers templates and inventories dynamically, so never hardcode template IDs.

## Where versions live

Defaults first, inventory overrides second. Two naming conventions, so do not guess:

- Binary roles (Consul, Nomad, restic, Caddy, AdGuard): `<component>_version`.
- Container roles (Loki, Prometheus, Grafana, Alertmanager): `<component>_image_tag`, directories
  with a `-docker` suffix; the monitoring stack pins versions only there, no inventory override.
  The tag carries a digest (`v3.16.0@sha256:...`), so bump both together, reading the digest with
  `docker buildx imagetools inspect <image>:<tag>`.

```bash
grep -rn 'grafana_image_tag' roles/local inventories   # value and every override, in one shot
```

## Documentation rules

Docs describe structure and conventions; they must not cache lists of playbooks or versions, which
go stale on the first rename. Prefer a command the reader can run over a table someone maintains.

`mise run lint:docs` fails when a backticked path does not exist (placeholders and `*` match as
patterns). Rename or delete a file and it names the docs to update.

## Commit conventions

[Conventional Commits](https://www.conventionalcommits.org/): `type(scope): description`, subject up
to 60 characters.

**Types:** `chore`, `fix`, `feat`, `docs`, `refactor`, `revert`

**Scopes:** `roles/<component>`, `homelab`, `homelab/<host>`, `oci`, `mise`, `prek`, `requirements`

Version bumps use `chore` without the `v` prefix: `chore(roles/alloy): bump Alloy to 1.17.0`.

## Deployment order

Components depend on each other; deploying a host from scratch:

```text
base -> netplan/filesystem -> docker -> consul -> nomad -> alloy
```

Monitoring needs the monitoring servers up before Alloy agents can push to them.

## Security

- `sops` encrypts every `secrets.sops.yml` with an age key kept in Doppler; edit with
  `sops edit inventories/<env>/host_vars/<host>/secrets.sops.yml`.
- Never commit plaintext secrets, `*.pem`, `*.key`, `*.crt`, or the age private key. Tokens arrive
  as env vars.
- betterleaks scans staged files on commit and every tracked file in `mise run lint`; allow the
  placeholder values it flags in `.betterleaks.toml`, which extends the default rules.
- prek rejects a `*.sops.yml` file that lost its `sops:` marker, private keys, and merge conflicts.

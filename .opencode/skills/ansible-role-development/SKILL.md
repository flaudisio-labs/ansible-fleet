---
name: ansible-role-development
description: >-
  Use when creating, updating or reviewing an Ansible role: defaults, tasks, meta, README, molecule
  tests, version bumps, or when a role fails ansible-lint, yamllint or molecule.
---

# Ansible Role Development

## Overview

A role must stand on its own. Assume it will be migrated to its own repository and installed by
someone who has never seen this codebase. `roles/local/caddy` (goss verifier, systemd service) and
`roles/local/aws-cli` (plain assertions) are the reference implementations; when this file and those
roles disagree, the roles win — fix this file in the same change.

## Standalone by Default

A role may rely only on what it installs itself, the target OS, and Ansible. It must not rely on:

- Packages installed by another role. Install what you need with `ansible.builtin.package`; the
  duplicate is a no-op where the package already exists.
- Hosts, inventories, group_vars or playbook structure. No host names, group names or play
  titles from this repository.
- Deployment order. The role must succeed on a fresh host, whatever ran before it.
- Repository paths (`roles/local/...`) in tasks, molecule files or the README.

The README never documents how this repository uses the role. `converge.yml` never patches around
a missing package: if the role needs a tool, the role installs it.

## Role Layout

```text
roles/local/<component>/
  defaults/main.yml            # every tunable, prefixed with the component name
  tasks/main.yml               # installs and configures only
  meta/main.yml
  README.md
  molecule/default/molecule.yml
  molecule/default/converge.yml
  molecule/default/verify.yml
  molecule/default/collections.yml      # only when the role imports a collection
  molecule/default/templates/goss.yaml.j2  # only when the verifier is goss
```

## Checklist for a New Role

1. `defaults/main.yml` — one variable per knob, `<component>_<thing>`, with a comment only where
   the value needs explaining.
2. `tasks/main.yml` — check the current state first, skip when it matches, `changed_when` on every
   command that reports a change.
3. `meta/main.yml` — see Metadata.
4. `README.md` — see README.
5. `molecule/default/*` — see Molecule.
6. Lint and run the scenario (commands under This Repository).

## Templates

Every template file starts with `{{ ansible_managed }}`, commented in the target format's syntax: first
line, or the second one after a shebang or a YAML `---` document marker.

| Target | Header |
|--------|--------|
| YAML, INI, systemd units, HCL, sudoers, shell, `.env` | `# {{ ansible_managed }}` |
| APT configuration | `// {{ ansible_managed }}` |
| XML, HTML | `<!-- {{ ansible_managed }} -->` |
| Go template (`.tmpl` files) | `{{ '{{/* ' ~ ansible_managed ~ ' */}}' }}` |

The Go template row exists because `{% raw %}` cannot interpolate: the marker is emitted before the
block, and Go reads the result as a comment rather than as text of the template body.

Every `ansible.builtin.template` task sets `lstrip_blocks: true`, so the indentation in front of
`{% if %}` and `{% for %}` tags never reaches the rendered file. Without it the target keeps that
indentation as stray whitespace, and the config the user reads no longer matches the one written by
hand.

```yaml
- name: Create Prometheus configuration
  ansible.builtin.template:
    src: prometheus.yml.j2
    dest: "{{ prometheus_config_dir }}/prometheus.yml"
    owner: root
    group: "{{ prometheus_gid }}"
    mode: "0640"
    lstrip_blocks: true
```

## Metadata

```yaml
galaxy_info:
  author: flaudisio
  description: Ansible role that installs the AWS CLI on Linux
  license: MIT
  min_ansible_version: "2.20.0"
  platforms:
    - name: Ubuntu
      versions: [noble, resolute]
  galaxy_tags: [aws, awscli, cli, cloud, system]
```

Omit `role_name`. Galaxy v3 derives the role name from the repository and the field is slated for
deprecation; for a hyphenated directory (`aws-cli`) any value can only contradict the real name,
because the schema pattern rejects hyphens.

`platforms` lists what the molecule scenario actually runs, not every distro the role might work
on. Tags describe the component, never the skeleton's original role.

## README

Order: `# Ansible Role: <Component>`, one-sentence description, `## Requirements`,
`## Role Variables`, `## Dependencies`, `## Example Playbook`, `## Testing`, `## License`.

The H1 uses the product's display name, not the directory: `# Ansible Role: AWS CLI`,
`# Ansible Role: AdGuard Home`, `# Ansible Role: Grafana Alloy`. Container roles carry a `-docker`
suffix and say so: `# Ansible Role: Grafana on Docker`.

- Description: "Ansible role that installs the X on Linux." Say "and configures" only if it
  really configures something; installing a binary is not configuring it.
- Requirements: `None.` unless there is a non-obvious prerequisite, such as a collection the role
  imports, a restricted architecture or an external service. Root access, systemd, outbound network
  and the supported distro are implied and belong in `meta/main.yml`. Never write "another role in
  this repo installs it" — install it in the role instead.
- Dependencies: `None.` unless the role declares Galaxy role dependencies in `meta/main.yml`.
- Role Variables: a YAML block copied from `defaults/main.yml`, comments included, so the reader
  can see the shape and the defaults in one place.

```yaml
# Short description of the variable.
role_foo: one

# Related variables share one description.
role_dl_url: some-value
role_dl_sha256sum: another-value
```

Example playbook, `hosts: all` and a pinned version rather than `latest`:

```yaml
- hosts: all
  roles:
    - role: aws-cli
      vars:
        awscli_version: 2.34.34
```

## Molecule

- `converge.yml` pre_tasks fix the *test environment only*: refresh the package cache, wait for
  systemd. Anything the role needs to run belongs in the role.
- The systemd wait is a `command`, so it needs `# noqa: command-instead-of-module`.
- Do not set `stdout_callback: yaml`; ansible-core 2.21 removed that callback and every step fails
  with `Could not load 'yaml' callback plugin`. Modern ansible-core uses
  `callback_result_format = yaml` in `ansible.cfg`.
- `verify.yml` gets the role's defaults through `vars_files` with a relative path instead of
  repeating them: see `roles/local/caddy/molecule/default/verify.yml`.
- `role_name_check: 2` in `molecule.yml`, with a comment: role directories here are hyphenated, so
  a derived FQRN always fails Galaxy's name pattern and the default (1) warns on every run.
  Re-enable it if a role moves to its own repository with a valid name.
- For a distro matrix, list every platform under `platforms` with a YAML anchor (`&base` /
  `<<: *base`) rather than a `MOLECULE_DISTRO` env var; converge, idempotence and verify then run
  on each host, and `meta.platforms` should list exactly those codenames.
- Platform names are the CI matrix keys: local `molecule test` covers every platform, while CI runs
  `molecule test -p <name>` in one job per platform. A matrix value that is not in `molecule.yml`
  fails immediately instead of testing an unintended image.

## Choosing a Verifier

Assertions in `verify.yml` are enough when the role's outcome is files, users and versions. Use
goss when the role runs a service: one spec covers `service`, `port`, `http` and `process` state,
and the same file can later serve as a host smoke test outside molecule.

Recipe (`roles/local/caddy/molecule/default/`):

1. Install a pinned goss release with `ansible.builtin.unarchive` from the GitHub release tarball,
   picking `arm64` or `x86_64` from `ansible_facts.architecture`.
2. Render the spec with `ansible.builtin.template` so it can use the role's variables.
3. Run `goss --gossfile /tmp/goss.yaml validate --format documentation` with `failed_when: false`.
4. Assert `_goss.rc == 0`, with `_goss.stdout` as `fail_msg` and its last line as `success_msg`.

goss gotchas:

- `user` takes `groups: [name]`, not `group:`; an unknown attribute fails the whole run.
- A dual-stack listener (`*:80`) only appears in the tcp6 table: `port: tcp:80` reports false
  while `tcp6:80` passes, even though HTTP on the port works.
- `service:` works for `.timer` units, so timers can be asserted enabled and running.

## Collection Dependencies and Container Limits

- A role that imports a collection module (`community.general.timezone`, for example) needs
  `molecule/default/collections.yml` listing it. Molecule's dependency step installs it before the
  syntax check; without the file, syntax fails with `couldn't resolve module/action`. Also declare
  it under `collections` in `meta/main.yml`, where `ansible-compat` and linters look.
- Docker bind-mounts `/etc/hosts` and `/etc/hostname`, so tasks that rewrite them fail with
  `Device or resource busy`: `hostname` cannot set the static name and the atomic rename in `copy`,
  `lineinfile` and `blockinfile` fails. Tag those tasks `molecule-notest` and say so in the README
  rather than weakening the role's atomic writes.
- `/etc/timezone` is legacy: Ubuntu 24.04 leaves it stale and 26.04 omits it. Assert the timezone
  with `command: timedatectl show -p Timezone --value` instead.

## Assert Observed State

A test proves the system changed, not that the code agrees with itself. Reflective assertions
pass even when the role is broken:

- `awscli_version == 'latest'` — tests a variable, not the system.
- Grepping a rendered file for the exact string the template was given.
- Re-running the same Jinja expression to build the expected value.

Assert instead: the binary runs, the exit code is zero, the version it reports matches the
versioned install directory, the path the README promises exists. Compare independent facts, not
a value against its own source.

```yaml
    - name: Assert the installed version matches awscli_version
      ansible.builtin.assert:
        that:
          - _aws_version.stdout is match('^aws-cli/[0-9]+\.[0-9]+\.[0-9]+ ')
          - _aws_version.stdout is match('^aws-cli/' ~ (_aws_current.stat.lnk_target | basename) ~ ' ')
          - awscli_version == 'latest' or _aws_version.stdout is match('^aws-cli/' ~ awscli_version ~ ' ')
```

`assert` beats `command` + `failed_when` + `debug`: one task, real failure messages, no debug noise.

## Common Mistakes

- Declaring `role_name` for a hyphenated directory: any value contradicts the real name, and the
  schema rejects hyphens. Omit it.
- `stdout_callback: yaml` → every molecule step dies.
- `Failed to find required executable "unzip"`: the role unpacks an archive without installing the
  tool. Add it to the role, not to `converge.yml`.
- Asserting variables or re-rendered templates instead of system state.
- A `validate:` command runs as root. If it creates a file the service must write, fix ownership
  after validation and before starting the service: caddy's `validate` created `access.log` as
  `root:root 0600`, and every first service start died with no visible error.
- bash-completion keeps sourcing `/etc/bash_completion.d` (`BASH_COMPLETION_COMPAT_DIR`) for
  locally-installed completions, but 2.11 on Ubuntu 24.04 no longer ships the directory: create it
  in the role. Do not write third-party completions into `/usr/share/bash-completion/completions`,
  which belongs to packaged files.
- A role that shells out to a binary it does not install (`resticprofile` needs `restic`) states
  that in Requirements; its scenario can point at a stub when only the wrapper's behaviour matters.
- Trusting lint on untracked files: prek `--all-files` only sees tracked ones.

## This Repository

- Roles live in `roles/local/<component>`.
- `molecule.yml` needs `ANSIBLE_ROLES_PATH: ${MOLECULE_PROJECT_DIRECTORY}/..` because the role is
  nested one level below a top-level `roles/` directory. A standalone role at a repository root
  does not need it.
- `mise run lint` runs prek (yamllint, markdownlint, shellcheck) but not ansible-lint; `mise run
  lint:ansible` runs ansible-lint repo-wide with the production profile, and CI runs both.
- Running ansible-lint on a single role is fine while iterating, but only the repo-wide run catches
  rules like `risky-file-permissions`, which fire on tasks without `mode`.
- `mise run test:role` from inside the role directory runs its molecule scenario.
- markdownlint allows 130 characters here, not the 100 in the global instructions.
- After a green `molecule test`, rollout goes through Semaphore: use `semaphore-operations`.

## Open Questions

- Pin component versions in `defaults/main.yml` instead of `latest`? `aws-cli` still ships
  `latest` and resolves GitHub tags at runtime, unauthenticated (60 requests/hour).
- Add `ansible-lint` to the prek config so one command covers both?
- How to test the five `*-docker` roles: mount `/var/run/docker.sock` or use Docker-in-Docker?
- Whether `netplan`, `iptables` and `wireguard` can be tested without cutting the container's
  network, and whether `filesystem`, `utils`, `kvm`, `lxd` and `ubuntu-pro` are worth a VM driver.

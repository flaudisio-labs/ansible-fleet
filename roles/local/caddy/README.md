# Ansible Role: Caddy

Ansible role that installs [Caddy](https://caddyserver.com) and runs it as a systemd service.

## Requirements

None.

## Role Variables

Available variables are listed below, along with default values (see `defaults/main.yml`):

```yaml
# Version to install, and the release archive and checksums it is downloaded from.
caddy_version: 2.11.9
caddy_dl_arch: "{{ 'arm64' if ansible_facts['architecture'] == 'aarch64' else 'amd64' }}"
caddy_dl_url: >-
  https://github.com/caddyserver/caddy/releases/download/v{{ caddy_version }}/caddy_{{ caddy_version }}_linux_{{ caddy_dl_arch }}.tar.gz
caddy_sha512sums_url: >-
  https://github.com/caddyserver/caddy/releases/download/v{{ caddy_version }}/caddy_{{ caddy_version }}_checksums.txt

# Binary, log directory, and the user and group the service runs as.
caddy_bin_path: /usr/local/bin/caddy
caddy_log_dir: /var/log/caddy
caddy_user: caddy
caddy_group: "{{ caddy_user }}"

# Caddyfile, its adapter, and the environment file the service loads at startup.
caddy_config_dir: /etc/caddy
caddy_config_file: "{{ caddy_config_dir }}/Caddyfile"
caddy_config_adapter: caddyfile
caddy_env_file: "{{ caddy_config_dir }}/.env"
caddy_env_vars: {}

# Extra flags appended to 'caddy run', and the stop timeout of the unit.
caddy_service_start_flags_extra: {}
caddy_service_timeout_stop_sec: 10s
```

`caddy_global_config` is inserted verbatim inside the Caddyfile's global `{ }` block, and
`caddy_sites` maps a name to a site block:

```yaml
caddy_global_config: |
  grace_period 5s

caddy_sites:
  default: |
    :80 {
      respond "It works!"
    }
```

Values in `caddy_env_vars` are rendered into the environment file, which the service loads at
startup; reference them from the Caddyfile as `{env.NAME}` to keep secrets out of the config file.

## Dependencies

None.

## Example Playbook

```yaml
- hosts: all
  roles:
    - role: caddy
      vars:
        caddy_sites:
          default: |
            :80 {
              respond "It works!"
            }
```

## Testing

The role ships a molecule scenario using the Docker driver; its verify step runs
[goss](https://github.com/goss-org/goss) against the converged container:

```bash
molecule test
```

## License

MIT

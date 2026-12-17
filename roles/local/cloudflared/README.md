# Ansible Role: Cloudflare Tunnel

Ansible role that installs the Cloudflare Tunnel client (`cloudflared`) on Linux.

## Requirements

None.

## Role Variables

Available variables are listed below, along with default values (see `defaults/main.yml`):

```yaml
cloudflared_version: 2026.12.1

cloudflared_dl_arch: "{{ 'arm64' if ansible_facts['architecture'] == 'aarch64' else 'amd64' }}"

cloudflared_dl_url: >-
  https://github.com/cloudflare/cloudflared/releases/download/{{ cloudflared_version }}/cloudflared-linux-{{ cloudflared_dl_arch }}

cloudflared_bin_path: /usr/local/bin/cloudflared
cloudflared_env_file: /etc/cloudflared/tunnel.env

cloudflared_token: ""

cloudflared_metrics: ""

cloudflared_service_state: started
```

The role installs the release binary and writes its own unit at
`/etc/systemd/system/cloudflared.service`, which runs `cloudflared --no-autoupdate tunnel run` and
reads the run parameters from `cloudflared_env_file` as environment variables (`TUNNEL_TOKEN`,
`TUNNEL_METRICS`). Nothing sensitive reaches the unit's `ExecStart` line.

The unit sets `DynamicUser=yes`: systemd allocates an ephemeral unprivileged user on every start and
applies its default sandboxing (`ProtectSystem=strict`, `PrivateTmp`, ...). The token file stays
`0600 root:root` because PID 1 reads `EnvironmentFile=` before dropping privileges.

`cloudflared_token` is required and the role asserts it up front.

## Dependencies

None.

## Example Playbook

```yaml
- hosts: all
  roles:
    - role: cloudflared
      vars:
        cloudflared_version: 2026.12.1
        cloudflared_token: "{{ secret_cloudflared_token }}"
        cloudflared_metrics: 127.0.0.1:20241
```

## Testing

The role ships a molecule scenario using the Docker driver on Ubuntu 24.04 and 26.04. It installs
the pinned release and checks the binary version, the token file mode, that the unit drops
privileges and that the service is enabled. The unit is `Type=notify`, so a start waits for the
first tunnel connection; without a real token it would never report readiness, and the scenario
runs with `cloudflared_service_state: stopped` instead.

```bash
molecule test
```

## License

MIT

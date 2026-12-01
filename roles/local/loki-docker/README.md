# Ansible Role: Loki on Docker

Ansible role that runs [Loki](https://grafana.com/oss/loki/) in a container with Docker Compose.

## Requirements

- The `community.docker` collection, for `docker_compose_v2`.

## Role Variables

Available variables are listed below, along with default values (see `defaults/main.yml`):

```yaml
# Image, network mode, and the directories holding config, data and the compose file.
loki_image_name: grafana/loki
loki_image_tag: 3.7.11@sha256:4c86f2ad5003304c8da84d29da2279b04eb999d716f8089c88e4fa4a44b0781e
loki_container_network_mode: host
loki_install_dir: /opt/loki-docker
loki_config_dir: /etc/loki
loki_working_path: /var/lib/loki

# UID/GID the container runs as.
loki_uid: "522"
loki_gid: "522"

# Listener and deployment target.
loki_http_listen_address: "0.0.0.0"
loki_http_listen_port: 3100
loki_target: all
loki_auth_enabled: false
loki_ballast_bytes: 0
```

The configuration sections (`loki_server_default`, `loki_common_default`, `loki_schema_config_default`,
`loki_ruler_default`, `loki_limits_config_default`, ...) are rendered as-is and can be overridden with
the matching non-`_default` variables, for example `loki_compactor` or `loki_limits_config`.

## Dependencies

None.

## Example Playbook

```yaml
- hosts: all
  roles:
    - role: loki-docker
      vars:
        loki_limits_config:
          retention_period: 30d
```

## License

MIT

# Ansible Role: Grafana on Docker

Ansible role that runs [Grafana](https://grafana.com) in a container with Docker Compose and
provisions its datasources.

## Requirements

- The `community.docker` collection, for `docker_compose_v2`.

## Role Variables

Available variables are listed below, along with default values (see `defaults/main.yml`):

```yaml
# Image, network mode, and the directories holding config, data and the compose file.
grafana_image_name: grafana/grafana
grafana_image_tag: 13.3.2@sha256:81556409ba48b2b922e0adb69a2511337d8ba7578f11962eefa6149a2d815101
grafana_container_network_mode: host
grafana_install_dir: /opt/grafana-docker
grafana_config_dir: /etc/grafana
grafana_data_dir: /var/lib/grafana

# UID/GID the container runs as.
grafana_uid: "655"
grafana_gid: "655"

# Base grafana.ini, merged recursively with the override below.
grafana_ini_default:
  server:
    http_addr: "0.0.0.0"
    http_port: 3000
    enable_gzip: false
  security:
    admin_user: admin
  users:
    allow_sign_up: false
grafana_ini: {}

# Datasources provisioned at startup.
grafana_datasources: []
```

## Dependencies

None.

## Example Playbook

```yaml
- hosts: all
  roles:
    - role: grafana-docker
      vars:
        grafana_datasources:
          - name: Prometheus
            type: prometheus
            url: http://localhost:9090
            access: proxy
            isDefault: true
```

## License

MIT

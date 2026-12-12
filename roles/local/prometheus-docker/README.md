# Ansible Role: Prometheus on Docker

Ansible role that runs [Prometheus](https://prometheus.io) in a container with Docker Compose.

## Requirements

- The `community.docker` collection.

## Role Variables

Available variables are listed below, along with default values (see `defaults/main.yml`):

```yaml
# Image, network mode, and the directories holding config, data and the compose file.
prometheus_image_name: prom/prometheus
prometheus_image_tag: v3.17.0@sha256:a6f2ddb4d32d78318cb4b13444db5bc15121785be19b74599ae1067a9a20761c
prometheus_container_network_mode: host
prometheus_install_dir: /opt/prometheus-docker
prometheus_config_dir: /etc/prometheus
prometheus_data_dir: /var/lib/prometheus

# UID/GID the container runs as.
prometheus_uid: "595"
prometheus_gid: "595"

# Listener and retention.
prometheus_web_listen_address: "0.0.0.0:9090"
prometheus_web_external_url: ""
prometheus_storage_retention_time: "30d"
prometheus_storage_retention_size: "0"

# Global scrape settings.
prometheus_global:
  scrape_interval: 15s
  scrape_timeout: 10s
  evaluation_interval: 15s
prometheus_external_labels: {}

# Configuration content: jobs, Alertmanager, rules and rule files.
prometheus_scrape_configs: []
prometheus_alertmanager_config: []
prometheus_alert_relabel_configs: []
prometheus_inline_alert_rules: []
prometheus_enabled_alert_rules: []
prometheus_alert_rules_files:
  - prometheus/rules/*.yml
  - prometheus/rules/*.yaml

# Extra flags appended to the container command.
prometheus_config_flags_extra: []
```

`prometheus_enabled_alert_rules` selects rule sets shipped with the role. Each name is a Jinja
template in `roles/local/prometheus-docker/templates/alert-rules/` (the `.yml.j2` suffix is dropped in
the list) rendered to `rules/<name>.yml`. List the available ones with:

```bash
ls roles/local/prometheus-docker/templates/alert-rules
```

`prometheus_inline_alert_rules` writes rule entries into `rules/ansible-managed.yml`.
`prometheus_alert_rules_files` copies extra rule files from a glob, so rules living outside the role
still work.

## Dependencies

None.

## Example Playbook

```yaml
- hosts: all
  roles:
    - role: prometheus-docker
      vars:
        prometheus_scrape_configs:
          - job_name: node
            static_configs:
              - targets:
                  - localhost:9100
```

## License

MIT

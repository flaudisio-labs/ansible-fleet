# Ansible Role: Alertmanager on Docker

Ansible role that runs [Alertmanager](https://prometheus.io/docs/alerting/latest/alertmanager/) in a
container with Docker Compose.

## Requirements

- The `community.docker` collection, for `docker_compose_v2`.

## Role Variables

Available variables are listed below, along with default values (see `defaults/main.yml`):

```yaml
# Image, network mode, and the directories holding config, data and the compose file.
alertmanager_image_name: prom/alertmanager
alertmanager_image_tag: v0.35.1@sha256:4e3d029e69c7f61dd53a2b31a3dc427a2b81736cffca185c0854075e07969e36
alertmanager_container_network_mode: host
alertmanager_install_dir: /opt/alertmanager-docker
alertmanager_config_dir: /etc/alertmanager
alertmanager_data_dir: /var/lib/alertmanager

# UID/GID the container runs as.
alertmanager_uid: "493"
alertmanager_gid: "493"

# Listeners.
alertmanager_web_listen_address: "0.0.0.0:9093"
alertmanager_web_external_url: ""
alertmanager_cluster_listen_address: ""  # empty disables HA clustering

# Extra flags, resolve timeout and SMTP defaults.
alertmanager_config_flags_extra: []
alertmanager_resolve_timeout: 3m
alertmanager_smtp: {}
alertmanager_http_config: {}

# Routing configuration rendered into alertmanager.yml.
alertmanager_enabled_templates: []
alertmanager_template_files:
  - alertmanager/templates/*.tmpl
alertmanager_receivers:
  - name: default
alertmanager_time_intervals: []
alertmanager_inhibit_rules: []
alertmanager_route:
  receiver: default
```

`alertmanager_enabled_templates` selects notification templates shipped with the role. Each name is a
Jinja template in `roles/local/alertmanager-docker/templates/` (the `.tmpl.j2` suffix is dropped in the
list) rendered into the container's templates directory as a `.tmpl` file. List the available ones
with:

```bash
ls roles/local/alertmanager-docker/templates
```

`alertmanager_template_files` copies extra `.tmpl` files from a glob, so templates living outside the
role still work.

## Dependencies

None.

## Example Playbook

```yaml
- hosts: all
  roles:
    - role: alertmanager-docker
      vars:
        alertmanager_receivers:
          - name: slack
            slack_configs:
              - channel: '#alerts'
        alertmanager_route:
          receiver: slack
```

## License

MIT

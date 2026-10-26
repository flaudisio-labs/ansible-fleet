# Ansible Role: Grafana Alloy

Ansible role that installs [Grafana Alloy](https://grafana.com/docs/alloy/) and renders its
pipelines: node exporter, process exporter, journal and custom logs.

## Requirements

- The `grafana.grafana` collection, whose `alloy` role installs the agent.
- Every role named in `ft_alloy_addons` (default `apt-metrics`) must be available to
  `include_role` under that name.

## Role Variables

The complete list, with defaults and comments, lives in `defaults/main.yml`. The most used ones:

```yaml
# Version to install, and whether to only render the configuration.
ft_alloy_alloy_version: 1.21.2
ft_alloy_dry_run: false

# Sibling roles applied alongside Alloy, and the Alloy pipeline blocks in use.
ft_alloy_addons:
  - apt-metrics
ft_alloy_templates:
  - node-exporter
  - process-exporter
  - journal
  - custom-logs
ft_alloy_template_custom: ""

# Remote write endpoints and credentials.
ft_alloy_common_prometheus_endpoint_url: http://prometheus.example.com:9090/api/v1/write
ft_alloy_common_prometheus_username: ""
ft_alloy_common_prometheus_password: ""
ft_alloy_common_loki_endpoint_url: http://loki.example.com:3100/loki/api/v1/push
ft_alloy_common_loki_username: ""
ft_alloy_common_loki_password: ""

# Scrape cadence, and the directory shared with node-exporter's textfile collector.
ft_alloy_alloy_scrape_interval: 20s
ft_alloy_alloy_scrape_timeout: 5s
ft_alloy_node_exporter_enable_textfile: true
ft_alloy_node_exporter_textfile_directory_path: /var/opt/node-exporter/textfile-collector
```

## Dependencies

None.

## Example Playbook

```yaml
- hosts: all
  roles:
    - role: ft-alloy
      vars:
        ft_alloy_common_loki_endpoint_url: http://loki.internal:3100/loki/api/v1/push
```

## Testing

The role ships a molecule scenario using the Docker driver; its verify step runs
[goss](https://github.com/goss-org/goss) against the rendered configuration, the service and the
Alloy UI port. The scenario disables the add-ons so it tests this role alone.

```bash
molecule test
```

## License

MIT

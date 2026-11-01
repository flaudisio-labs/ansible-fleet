# Ansible Role: Grafana Alloy

Ansible role that installs Grafana Alloy from the upstream release package and renders its
pipelines: node exporter, process exporter, journal, custom logs and the other blocks available
under `templates/config/partials/`.

## Requirements

None. The release `.deb` is downloaded from GitHub and installed with `apt`.

## Role Variables

Available variables are listed below, along with default values (see `defaults/main.yml`):

```yaml
alloy_version: 1.21.3

alloy_package_arch: "{{ 'arm64' if ansible_facts['architecture'] == 'aarch64' else 'amd64' }}"

alloy_package_url: >-
  https://github.com/grafana/alloy/releases/download/v{{ alloy_version }}/alloy-{{ alloy_version }}-1.{{ alloy_package_arch }}.deb

alloy_custom_args:
  # Disable data collection
  - --disable-reporting

# Extra systemd unit settings, e.g. a [Service] block.
alloy_systemd_override: ""

# Apply the apt-metrics role, which writes its output to the node-exporter textfile directory.
alloy_install_apt_metrics: true

alloy_enable_livedebugging: false

alloy_templates:
  - node-exporter
  - process-exporter
  - journal
  - custom-logs

alloy_template_custom: ""

# common
alloy_common_prometheus_endpoint_url: http://prometheus.example.com:9090/api/v1/write
alloy_common_prometheus_username: ""
alloy_common_prometheus_password: ""
alloy_common_loki_endpoint_url: http://loki.example.com:3100/loki/api/v1/push
alloy_common_loki_username: ""
alloy_common_loki_password: ""
```

The package is installed once per version: the role reads `alloy --version` and skips the download
when it already matches `alloy_version`.

## Dependencies

None.

## Example Playbook

```yaml
- hosts: all
  roles:
    - role: alloy
      vars:
        alloy_version: 1.21.3
        alloy_common_loki_endpoint_url: http://loki.internal:3100/loki/api/v1/push
        alloy_systemd_override: |
          [Service]
          User=root
```

## Testing

The role ships a molecule scenario using the Docker driver on Ubuntu 24.04 and 26.04; its verify
step runs [goss](https://github.com/goss-org/goss) against the rendered configuration, the
environment file, the service and the Alloy UI port. The scenario disables `apt-metrics` so it tests
this role alone.

```bash
molecule test
```

## License

MIT

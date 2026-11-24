# Ansible Role: Smartctl Exporter

Ansible role that installs the [Prometheus smartctl exporter](https://github.com/prometheus-community/smartctl_exporter),
which exposes S.M.A.R.T. disk metrics.

## Requirements

None.

## Role Variables

Available variables are listed below, along with default values (see `defaults/main.yml`):

```yaml
# Version to install, the checksums file the archive is verified against, and the binary location.
smartctl_exporter_version: 0.14.0
smartctl_exporter_dl_arch: "{{ 'arm64' if ansible_facts['architecture'] == 'aarch64' else 'amd64' }}"
smartctl_exporter_sha256sums_url: >-
  https://github.com/prometheus-community/smartctl_exporter/releases/download/v{{ smartctl_exporter_version }}/sha256sums.txt
smartctl_exporter_bin_path: /usr/local/bin/smartctl-exporter

# Metrics endpoint.
smartctl_exporter_web_listen_address: 127.0.0.1:9633
smartctl_exporter_web_telemetry_path: /metrics

# How often disks are scraped and rescanned.
smartctl_exporter_smartctl_interval: 60s
smartctl_exporter_smartctl_rescan: 10m

# Logging, and extra flags appended to the unit's command line.
smartctl_exporter_log_level: info
smartctl_exporter_log_format: logfmt
smartctl_exporter_config_flags_extra: []
```

## Dependencies

None.

## Example Playbook

```yaml
- hosts: all
  roles:
    - role: smartctl-exporter
      vars:
        smartctl_exporter_config_flags_extra:
          - '--smartctl.device-include="^/dev/(sd[a-z]|nvme[0-9])"'
```

## Testing

The role ships a molecule scenario using the Docker driver; its verify step runs
[goss](https://github.com/goss-org/goss) against the service, the metrics endpoint and the binary
version.

```bash
molecule test
```

## License

MIT

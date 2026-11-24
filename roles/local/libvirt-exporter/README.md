# Ansible Role: Libvirt Exporter

Ansible role that installs the [Prometheus libvirt exporter](https://github.com/inovex/prometheus-libvirt-exporter)
and runs it as a systemd service.

## Requirements

- A libvirt daemon reachable at `libvirt_exporter_libvirt_uri`: the exporter starts without it but
  has nothing to scrape.

## Role Variables

Available variables are listed below, along with default values (see `defaults/main.yml`):

```yaml
# Version to install, the checksums file the archive is verified against, and the binary location.
libvirt_exporter_version: 2.4.0
libvirt_exporter_dl_arch: "{{ 'arm64' if ansible_facts['architecture'] == 'aarch64' else 'amd64' }}"
libvirt_exporter_sha256sums_url: >-
  https://github.com/inovex/prometheus-libvirt-exporter/releases/download/v{{ libvirt_exporter_version }}/prometheus-libvirt-exporter-{{libvirt_exporter_version}}_checksums.txt
libvirt_exporter_bin_path: /usr/local/bin/prometheus-libvirt-exporter

# Metrics endpoint.
libvirt_exporter_web_listen_address: 127.0.0.1:9177
libvirt_exporter_web_telemetry_path: /metrics

# libvirt endpoint the exporter reads from.
libvirt_exporter_libvirt_uri: /var/run/libvirt/libvirt-sock-ro
libvirt_exporter_libvirt_driver: qemu:///system

# Scrape behaviour.
libvirt_exporter_timeout: 3s
libvirt_exporter_max_concurrent_collects: 4
```

## Dependencies

None.

## Example Playbook

```yaml
- hosts: all
  roles:
    - role: libvirt-exporter
      vars:
        libvirt_exporter_libvirt_driver: qemu:///system
```

## Testing

The role ships a molecule scenario using the Docker driver; its verify step runs
[goss](https://github.com/goss-org/goss) against the service, listening socket and binary version.
The scenario has no libvirt daemon, so it does not assert any VM metrics.

```bash
molecule test
```

## License

MIT

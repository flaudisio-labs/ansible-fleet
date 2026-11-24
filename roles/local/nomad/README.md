# Ansible Role: Nomad

Ansible role that installs HashiCorp [Nomad](https://developer.hashicorp.com/nomad) and runs it as a
systemd service.

## Requirements

- The `ansible.posix` and `community.general` collections: the CNI tasks are parsed even when the
  client is disabled.
- Set `nomad_enable_server` or `nomad_enable_client`, since Nomad rejects a configuration with
  neither.

## Role Variables

The complete list, with defaults and comments, lives in `defaults/main.yml`. The most used ones:

```yaml
# Version to install, and the checksums file the archive is verified against.
nomad_version: 2.1.1
nomad_sha256sums_url: >-
  https://releases.hashicorp.com/nomad/{{ nomad_version }}/nomad_{{ nomad_version }}_SHA256SUMS
nomad_bin_path: /usr/local/bin/nomad

# Node role: at least one of them must be enabled.
nomad_enable_server: false
nomad_enable_client: false

# Configuration file and data directory.
nomad_config_dir: /etc/nomad.d
nomad_config_file: "{{ nomad_config_dir }}/nomad.hcl"
nomad_data_dir: /var/opt/nomad/data
nomad_datacenter: dc1

# Server clustering.
nomad_bootstrap_expect: 1
nomad_server_join_hosts: []
nomad_server_join_retry_max: 3
nomad_server_join_retry_interval: 15s

# CNI plugins, installed for client nodes.
nomad_install_cni_plugins: true
```

## Dependencies

None.

## Example Playbook

```yaml
- hosts: all
  roles:
    - role: nomad
      vars:
        nomad_enable_server: true
        nomad_datacenter: homelab
```

## Testing

The role ships a molecule scenario using the Docker driver; its verify step runs
[goss](https://github.com/goss-org/goss) against the config, data directory, service, version and the
HTTP leader endpoint. The scenario runs a single server node.

```bash
molecule test
```

## License

MIT

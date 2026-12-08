# Ansible Role: Consul

Ansible role that installs HashiCorp [Consul](https://developer.hashicorp.com/consul) and runs it as
a systemd service.

## Requirements

- The `community.crypto` collection.

## Role Variables

The complete list, with defaults and comments, lives in `defaults/main.yml`. The most used ones:

```yaml
# Version to install, and the checksums file the archive is verified against.
consul_version: 2.1.1
consul_sha256sums_url: >-
  https://releases.hashicorp.com/consul/{{ consul_version }}/consul_{{ consul_version }}_SHA256SUMS
consul_bin_path: /usr/local/bin/consul

# Configuration file, data directory and datacenter.
consul_config_dir: /etc/consul.d
consul_config_file: "{{ consul_config_dir }}/consul.hcl"
consul_data_dir: /var/opt/consul/data
consul_datacenter: dc1

# Listener address and node role.
consul_bind_addr: 0.0.0.0
consul_node_type: server

# Server clustering, UI and TLS.
consul_server_bootstrap_expect: 1
consul_server_rejoin_age_max: 168h
consul_server_ui_enabled: true
consul_tls_enabled: false
```

With `consul_tls_enabled: true`, the role writes `consul_tls_cluster_ca_cert_material` on every node; on servers
it also writes the CA private key and generates a per-node server certificate signed by that CA.
Clients request their certificate from a server through `auto_encrypt`, so the CA private key never
reaches them. The HTTP API stays on plain HTTP, and internal RPC requires mutual TLS.

## Dependencies

None.

## Example Playbook

```yaml
- hosts: all
  roles:
    - role: consul
      vars:
        consul_datacenter: homelab
```

## Testing

The role ships a molecule scenario using the Docker driver; its verify step runs
[goss](https://github.com/goss-org/goss) against the configuration, data directory, service, version
and the HTTP leader endpoint.

```bash
molecule test
```

## License

MIT

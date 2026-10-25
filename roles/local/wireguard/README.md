# Ansible Role: WireGuard

Ansible role that installs WireGuard, generates the interface keys, renders its configuration and
runs it as a systemd service.

## Requirements

- The `ansible.posix` collection, for the sysctl module.

## Role Variables

Available variables are listed below, along with default values (see `defaults/main.yml`):

```yaml
# Interface address, port and name.
wireguard_address: 10.0.0.1/24
wireguard_port: 51820
wireguard_interface: wg0

# Key and configuration files.
wireguard_config_file: /etc/wireguard/{{ wireguard_interface }}.conf
wireguard_private_key_file: /etc/wireguard/private.key
wireguard_public_key_file: /etc/wireguard/public.key

# Unit that brings the interface up.
wireguard_service_name: wg-quick@{{ wireguard_interface }}.service

# Peers allowed to connect.
wireguard_peers: []

# Open the port with iptables rules, and enable IPv4 forwarding.
wireguard_configure_iptables: false
wireguard_enable_ip_forward: true
```

## Dependencies

None.

## Example Playbook

```yaml
- hosts: all
  roles:
    - role: wireguard
      vars:
        wireguard_address: 10.10.0.1/24
        wireguard_peers:
          - name: laptop
            pubkey: pqVtb867OLma9rIBrss791bWmIsyX2o1GgLtPa/xAg=
            ip: 10.10.0.2
```

## License

MIT

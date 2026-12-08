# Ansible Role: WireGuard Client

Ansible role that configures WireGuard **client** tunnels with `wg-quick`, one configuration file
and systemd unit per interface.

The role only dials out: it renders `[Interface]` with the peer's private key and address, and
`[Peer]` blocks with the endpoint to reach. It does not listen on a port, forward packets, run NAT,
or generate keys — a server, or a portal that issues the config, owns those. Use it on a host that
is a client of an existing WireGuard server.

## Requirements

None.

## Role Variables

Available variables are listed below, along with default values (see `defaults/main.yml`):

```yaml
# Directory holding the wg-quick configuration files, one '<name>.conf' per interface.
wireguard_client_config_dir: /etc/wireguard

# Interfaces to bring up. Keys are base64 curve25519 keys: the private key belongs to the peer
# created for this host, its public key is registered where the server lives.
wireguard_client_interfaces: []
# wireguard_client_interfaces:
#   - name: wg0
#     address: 10.10.0.7/32
#     private_key: <base64 private key>
#     mtu: 1420
#     peers:
#       - public_key: <base64 public key>
#         preshared_key: <base64 preshared key>
#         endpoint: vpn.example.com:51820
#         allowed_ips:
#           - 10.10.0.0/24
#         persistent_keepalive: 16
```

`mtu`, `preshared_key`, `endpoint` and `persistent_keepalive` are optional and left out of the
rendered file when unset.

## Dependencies

None.

## Example Playbook

```yaml
- hosts: all
  roles:
    - role: wireguard-client
      vars:
        wireguard_client_interfaces:
          - name: wg0
            address: 10.10.0.7/32
            mtu: 1420
            private_key: <base64 private key>
            peers:
              - public_key: <base64 public key>
                preshared_key: <base64 preshared key>
                endpoint: vpn-oci.corp.example.com:51820
                allowed_ips:
                  - 10.10.0.0/24
                  - 10.50.0.0/16
                persistent_keepalive: 16
```

## Testing

The role ships a molecule scenario using the Docker driver; the containers are privileged, so the
tunnel is created on the host kernel and the verify step asserts the live link, its peer, its
address and the configuration file permissions.

```bash
molecule test
```

## License

MIT

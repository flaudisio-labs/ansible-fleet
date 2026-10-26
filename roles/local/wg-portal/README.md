# Ansible Role: WireGuard Portal

Ansible role that installs [WireGuard Portal](https://github.com/h44z/wg-portal) and runs it as a
systemd service.

## Requirements

- The `ansible.posix` collection, for the sysctl module.
- WireGuard on the host for the portal to manage interfaces; set `wg_portal_install_wireguard` to
  install the package, and the kernel module must be loadable.

## Role Variables

The complete list, with defaults and comments, lives in `defaults/main.yml`. The most used ones:

```yaml
# Version to install.
wg_portal_version: 2.3.1
wg_portal_dl_arch: "{{ 'arm64' if ansible_facts['architecture'] == 'aarch64' else 'amd64' }}"

# Binary, working directory and configuration.
wg_portal_bin_path: /usr/local/bin/wg-portal
wg_portal_working_dir: /var/opt/wg-portal
wg_portal_config_dir: /etc/wg-portal
wg_portal_config_file: "{{ wg_portal_config_dir }}/config.yaml"
wg_portal_service_file: /etc/systemd/system/wg-portal.service

# Install the WireGuard package, and enable IPv4 forwarding for peers.
wg_portal_install_wireguard: true
wg_portal_enable_ip_forward: false

# Initial administrator. The password must be at least 16 characters; change it after first login.
wg_portal_core_admin_user: admin@example.com
wg_portal_core_admin_password: ChangeMe!ChangeMe!123

# SQLite database inside the working directory.
wg_portal_database_type: sqlite
wg_portal_database_dsn: "{{ wg_portal_working_dir }}/data/sqlite.db"

# Web UI and metrics listeners.
wg_portal_web_listening_address: :8888
wg_portal_statistics_listening_address: :8787
```

## Dependencies

None.

## Example Playbook

```yaml
- hosts: all
  roles:
    - role: wg-portal
      vars:
        wg_portal_core_admin_password: "{{ vault_wg_portal_password }}"
        wg_portal_web_external_url: https://wg.example.com
```

## Testing

The role ships a molecule scenario using the Docker driver; its verify step runs
[goss](https://github.com/goss-org/goss) against the configuration, database, service and both
listening ports. The scenario skips the WireGuard package, which containers cannot use.

```bash
molecule test
```

## License

MIT

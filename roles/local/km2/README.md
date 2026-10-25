# Ansible Role: km2

Ansible role that syncs KVM/QEMU addresses to
[AdGuard Home](https://adguard.com/adguard-home/overview.html) on a systemd timer, with an optional
libvirt hook.

## Requirements

None.

## Role Variables

Available variables are listed below, along with default values (see `defaults/main.yml`):

```yaml
# Enable the timer and its schedule.
km2_enabled: true
km2_timer_name: km2
km2_timer_state: "{{ km2_enabled | ternary('started', 'stopped') }}"
km2_timer_log_to_file: false
km2_timer_schedule: "*:0/5"
km2_timer_timezone: America/Sao_Paulo

# Script and configuration paths.
km2_script_path: /usr/local/bin/km2
km2_config_file: /etc/km2.yaml

# Log file, rotated weekly by logrotate.
km2_log_dir: /var/log/km2
km2_log_file: "{{ km2_log_dir }}/km2.log"

# AdGuard Home API endpoint and credentials.
km2_adguard_host: http://localhost:8080
km2_adguard_user: ""
km2_adguard_pass: ""

# Rules used to rewrite DNS records; see defaults/main.yml for the full shape.
km2_rules: []

# Run km2 from a libvirt hook so VM addresses are synced when a domain starts or stops.
km2_libvirt_hook_enabled: false
km2_libvirt_hook_dir: /etc/libvirt/hooks/qemu.d
km2_libvirt_hook_dns_domain: vm.example.com
km2_libvirt_hook_enable_ip_fetch_retries: true

km2_json_out: ""
```

## Dependencies

None.

## Example Playbook

```yaml
- hosts: all
  roles:
    - role: km2
      vars:
        km2_rules:
          - name: All VMs
            filter: .*
            dns:
              record: ${name}.vm.example.com
```

## Testing

The role ships a molecule scenario using the Docker driver; its verify step runs
[goss](https://github.com/goss-org/goss) against the converged container, including the rendered
configuration, the timer and the libvirt hook script.

```bash
molecule test
```

## License

MIT

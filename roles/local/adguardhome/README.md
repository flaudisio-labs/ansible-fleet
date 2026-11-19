# Ansible Role: AdGuard Home

Ansible role that installs [AdGuard Home](https://adguard.com/adguard-home/overview.html) and runs it
as a systemd service.

## Requirements

None.

## Role Variables

Available variables are listed below, along with default values (see `defaults/main.yml`):

```yaml
# Version to install, and the checksums file the archive is verified against.
adguardhome_version: 0.107.80
adguardhome_dl_arch: "{{ 'arm64' if ansible_facts['architecture'] == 'aarch64' else 'amd64' }}"

# Binary location.
adguardhome_bin_path: /usr/local/bin/AdGuardHome

# User and group the service runs as.
adguardhome_user: adguardhome
adguardhome_group: "{{ adguardhome_user }}"

# Configuration and working directories, both owned by the service user.
adguardhome_config_dir: /etc/adguardhome
adguardhome_work_dir: /var/opt/adguardhome

# Stop and disable systemd-resolved, which would otherwise hold port 53.
adguardhome_disable_systemd_resolved: false
```

The role installs the binary, directories and unit but does not create `AdGuardHome.yaml`: a fresh
install serves its setup UI on port 3000 and writes the configuration once the wizard completes.

## Dependencies

None.

## Example Playbook

```yaml
- hosts: all
  roles:
    - role: adguardhome
      vars:
        adguardhome_disable_systemd_resolved: true
```

## Testing

The role ships a molecule scenario using the Docker driver; its verify step runs
[goss](https://github.com/goss-org/goss) against the service, directories, setup UI port and binary
version.

```bash
molecule test
```

## License

MIT

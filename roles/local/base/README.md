# Ansible Role: Base

Ansible role that applies a baseline configuration to Ubuntu hosts: packages, timezone, shell
defaults, unattended upgrades, sudoers, MOTD and an optional docker-prune timer.

## Requirements

- The `ansible.posix` and `community.general` collections.

## Role Variables

Available variables are listed below, along with default values (see `defaults/main.yml`):

```yaml
# Static hostname and extra /etc/hosts entries. Leave empty to skip both.
base_hostname: ""
base_hosts_config: ""

# Lines matching these patterns are removed from /etc/hosts.
base_hosts_file_remove: []

base_timezone: America/Sao_Paulo

base_vm_swappiness: 10

# Block appended to /etc/bash.bashrc, and the pattern used to drop the same settings from
# user-level bashrc files so they do not override the system defaults.
base_bashrc_system_config: |
  HISTCONTROL=ignoredups:ignorespace
  HISTSIZE=8000
  HISTFILESIZE=16000
  HISTTIMEFORMAT="[%d/%m/%y %T] "
base_bashrc_user_prune_regexp: "^(HISTCONTROL|HISTSIZE|HISTFILESIZE|HISTTIMEFORMAT)"

# Packages installed by default, extra packages, and packages purged from the host.
base_apt_packages:
  - bash-completion
  - bsdextrautils
  - bzip2
  - ethtool
  - file
  - git
  - htop
  - iputils-ping
  - iputils-tracepath
  - jq
  - logrotate
  - lshw
  - lsof
  - make
  - mtr-tiny
  - netcat-openbsd
  - psmisc
  - rsync
  - rsyslog
  - time
  - tmux
  - unzip
  - vim
  - zip
base_apt_extra_packages: []
base_apt_remove_packages:
  - command-not-found
  - motd-news-config
base_apt_remove_extra_packages: []

# APT version pins written to /etc/apt/preferences.d/ansible-version-pinning, e.g.
#   - package: nginx
#     version: 1.24.0-*
base_apt_pin_versions: []

# Toggles unattended-upgrades in /etc/apt/apt.conf.d/20auto-upgrades.
base_enable_automatic_updates: true

# Users granted NOPASSWD sudo in /etc/sudoers.d/95-ansible-users.
base_sudo_users: []

# Sets the given parameters in /etc/systemd/logind.conf and restarts systemd-logind.
base_configure_logind: false
base_logind_parameters: []

# docker-prune script and systemd timer.
base_docker_prune_script_path: /usr/local/bin/docker-prune
base_docker_prune_enabled: false
base_docker_prune_timer_name: docker-prune
base_docker_prune_timer_state: "{{ base_docker_prune_enabled | ternary('started', 'stopped') }}"
base_docker_prune_timer_schedule: "03:15"
base_docker_prune_timer_timezone: America/Sao_Paulo
```

## Dependencies

None.

## Example Playbook

```yaml
- hosts: all
  roles:
    - role: base
      vars:
        base_sudo_users:
          - deploy
        base_docker_prune_enabled: true
```

## Testing

The role ships a molecule scenario using the Docker driver; its verify step runs
[goss](https://github.com/goss-org/goss) against the converged container. Host-level tasks that
cannot run in a container, such as setting the hostname and rewriting `/etc/hosts`, are tagged
`molecule-notest` and only run on real hosts.

```bash
molecule test
```

## License

MIT

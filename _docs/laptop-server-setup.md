# Laptop server setup

## Overview

- Provider: `homelab`
- Environment: `production`
- Hostname: `asus-01`
- Chassis: Asus A45A K45A laptop

## Installation details

- Installed Ubuntu Server 22.04
  - Selected minimized setup
  - Created user `ubuntu` with password configured (required by installation)
  - SSH: added default/initial public key
  - SSH: no password login allowed
  - `ubuntu` can run `sudo`, but only using password (default)

## Post-install steps

### SSH key

Install and validate the environment's SSH key in the server:

```bash
ssh-copy-id -i ~/.ssh/fcorp/homelab/production.pub ubuntu@10.10.10.1

ssh -i ~/.ssh/fcorp/homelab/production.pub ubuntu@10.10.10.1 df -h
```

**Optional:** remove other authorized keys, keeping only the environment one.

### Minimal Ansible configuration

If necessary, setup Ansible in the target machine (note: the `--ask-become-pass` parameter is required for now):

```bash
ansible-playbook --ask-become-pass -i inventories/homelab/production/bare-metal.ini playbooks/_common/maint-bootstrap-node.yml --diff -v
```

Add `ubuntu` user to `base_sudo_users` variable to allow `sudo` without password:

```console
$ cat inventories/homelab/production/host_vars/asus-01/main.yml
base_sudo_users:
  - ubuntu
```

Run the `base` role (note: still using `--ask-become-pass`):

```bash
ansible-playbook --ask-become-pass -i inventories/homelab/production/bare-metal.ini playbooks/homelab/asus-01.yml -t base --diff
```

Done! From now on, the `ubuntu` user should be able to run `sudo` without requiring its password, so
the `--ask-become-pass` can be omitted:

```bash
ansible-playbook -i inventories/homelab/production/bare-metal.ini playbooks/homelab/asus-01.yml
```

## Extra configuration

Lid close/open. Expected behavior:

- [x] Lid switch: no sleep
- [x] Lid closed: turn off screen
- [ ] On battery: shutdown at 10% battery level

Config:

```
# File: /etc/systemd/logind.conf
HandleLidSwitch=lock
```

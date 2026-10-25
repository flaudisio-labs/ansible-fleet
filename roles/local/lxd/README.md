# Ansible Role: LXD

Ansible role that installs LXD from snap, optionally initialises it and applies configuration through
its API.

## Requirements

- The `community.general` collection, for the snap module.

## Role Variables

Available variables are listed below, along with default values (see `defaults/main.yml`):

```yaml
# Run 'lxd init' on hosts that are not initialised yet, with these arguments.
lxd_run_init: false
lxd_init_args: --minimal

# Core configuration applied through the LXD API.
lxd_config: {}

# Users added to the 'lxd' group.
lxd_users: []
```

## Dependencies

None.

## Example Playbook

```yaml
- hosts: all
  roles:
    - role: lxd
      vars:
        lxd_run_init: true
        lxd_users:
          - ubuntu
```

## License

MIT

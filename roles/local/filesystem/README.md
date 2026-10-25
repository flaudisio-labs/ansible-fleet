# Ansible Role: Filesystem

Ansible role that partitions a device, creates a filesystem on it and mounts it by UUID.

## Requirements

- The `ansible.posix` and `community.general` collections.

## Role Variables

Available variables are listed below, along with default values (see `defaults/main.yml`):

```yaml
# Device and partition to manage. Both are required.
filesystem_device: ""      # e.g. /dev/sdb
filesystem_partition: ""   # e.g. /dev/sdb1
filesystem_fstype: ext4
filesystem_force_create_partition: false

# Where the filesystem is mounted, and the ownership of the mountpoint.
filesystem_mountpoint: ""  # e.g. /mnt
filesystem_owner: root
filesystem_group: "{{ filesystem_owner }}"
filesystem_mode: "0755"
```

## Dependencies

None.

## Example Playbook

```yaml
- hosts: all
  roles:
    - role: filesystem
      vars:
        filesystem_device: /dev/sdb
        filesystem_partition: /dev/sdb1
        filesystem_mountpoint: /srv/data
```

## License

MIT

# Ansible Role: Utilities

Ansible role that handles host-level utilities: LUKS-encrypted disks with their mounts, directories,
bare Git repositories and checksum-verified downloads.

## Requirements

- The `ansible.posix` and `community.general` collections.

## Role Variables

Available variables are listed below, along with default values (see `defaults/main.yml`):

```yaml
# Encrypted disks: crypttab entries plus the matching mount.
utils_disks: []
# utils_disks:
#   - name: my-disk
#     crypttab:
#       device: UUID=691ac055-e508-4dc9-bddd-3756c5c72b42
#       key_file: /root/keys/my-disk.key
#       opts: luks,nofail
#     mount:
#       path: /srv/my-disk
#       src: UUID=691ac055-e508-4dc9-bddd-3756c5c72b42
#       fstype: ext4
#       opts: defaults,nofail

# Directories to create, as paths or dicts with owner, group and mode.
utils_create_folders: []

# Bare Git repositories to initialise, as paths or dicts with owner and group.
utils_git_init_bare_repos: []

# Files to download, each with a url, dest and sha256 checksum.
utils_downloads_files: []
```

## Dependencies

None.

## Example Playbook

```yaml
- hosts: all
  roles:
    - role: utils
      vars:
        utils_create_folders:
          - path: /srv/app
            owner: ubuntu
            group: ubuntu
            mode: "0750"
```

## License

MIT

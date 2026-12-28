# Ansible Role: Netplan

Ansible role that renders a [Netplan](https://netplan.readthedocs.io/) configuration and applies it,
with a rollback-safe try mode.

## Requirements

None.

## Role Variables

Available variables are listed below, along with default values (see `defaults/main.yml`):

```yaml
# Apply timeout, and whether to use Netplan's try mode so a bad configuration rolls back.
netplan_apply_timeout: 60
netplan_enable_try_mode: true
netplan_try_timeout: 60

# Where the role writes its configuration, and whether it deletes the files shipped by the image.
netplan_config_dir: /etc/netplan
netplan_config_file: "{{ netplan_config_dir }}/99-ansible-managed.yaml"
netplan_remove_existing_config: false

# The configuration itself, including the Netplan format version.
netplan_configuration: {}
```

`netplan_configuration` is a mapping rendered below the `network:` key of the file, for example:

```yaml
netplan_configuration:
  version: 2
  ethernets:
    eth0:
      dhcp4: true
```

Because the value is a mapping, Jinja only renders in the values: a key that depends on a variable
is written with the mapping literal syntax, `"{{ { my_key: my_value } }}"`, where `my_key` is the
variable holding the key.

## Dependencies

None.

## Example Playbook

```yaml
- hosts: all
  roles:
    - role: netplan
      vars:
        netplan_configuration:
          version: 2
          ethernets:
            eth0:
              addresses:
                - 10.0.0.10/24
              routes:
                - to: default
                  via: 10.0.0.1
```

## License

MIT

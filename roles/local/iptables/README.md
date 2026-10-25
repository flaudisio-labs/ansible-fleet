# Ansible Role: iptables

Ansible role that purges `iptables-persistent` and `netfilter-persistent` and flushes the running
rules, leaving rule management to the tools that own it (Docker, for example).

## Requirements

None.

## Role Variables

The role has no variables.

## Dependencies

None.

## Example Playbook

```yaml
- hosts: all
  roles:
    - role: iptables
```

## License

MIT

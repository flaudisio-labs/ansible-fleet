# Ansible Role: AWS CLI

Ansible role that installs the
[AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/cli-chap-welcome.html) on Linux.

## Requirements

- `x86_64` or `aarch64`: AWS publishes the v2 archive for those architectures only.

## Role Variables

Available variables are listed below, along with default values (see `defaults/main.yml`):

```yaml
# Version to install. Set to "latest" to resolve the newest upstream tag at runtime, which calls
# the unauthenticated GitHub tags API (60 requests/hour per source IP address).
awscli_version: latest

# Directory the aws launcher is linked into, and root of the versioned installation.
awscli_bin_dir: /usr/local/bin
awscli_install_dir: /opt/aws-cli
```

## Dependencies

None.

## Example Playbook

```yaml
- hosts: all
  roles:
    - role: aws-cli
      vars:
        awscli_version: 2.34.34
```

## Testing

The role ships a molecule scenario using the Docker driver:

```bash
molecule test
```

## License

MIT

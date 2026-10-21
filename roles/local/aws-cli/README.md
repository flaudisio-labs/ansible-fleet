# Ansible Role: aws-cli

Installs the [AWS CLI](https://aws.amazon.com/cli/) v2 from the official release archive into
`/opt/aws-cli` and exposes the `aws` launcher through `/usr/local/bin`.

## Requirements

- Ubuntu 24.04 (noble) or a compatible Debian-based distribution.
- `unzip` on the target host: the role unpacks the upstream `.zip` archive.
- Outbound HTTPS access to `api.github.com` when `awscli_version` is `latest`, and to
  `awscli.amazonaws.com` for the archive itself.

## Role Variables

The role only installs the CLI; credentials, profiles and configuration are out of its scope.

| Variable | Default | Description |
| --- | --- | --- |
| `awscli_version` | `latest` | Version to install, such as `2.34.34`. `latest` resolves the newest upstream tag on every run. |
| `awscli_bin_dir` | `/usr/local/bin` | Directory the `aws` launcher is linked into. |
| `awscli_install_dir` | `/opt/aws-cli` | Root of the versioned installation, `<install_dir>/v2/current`. |

## Dependencies

None.

## Example Playbook

```yaml
- hosts: servers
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

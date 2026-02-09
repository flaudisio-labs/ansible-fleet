# Nomad ACL setup

Bootstrap:

```bash
nomad acl bootstrap

export NOMAD_TOKEN='<bootstrap-token>'

nomad server members
```

## Management token

Create token:

```bash
nomad acl token create -name 'flaudisio.tolentino' -type 'management'
```

## User tokens

Create policy:

```bash
nomad acl policy apply -description 'Full access' full-access policies/full-access.hcl
```

Create role:

```bash
nomad acl role create -name power-users -description 'Power users' -policy power-users
```

Create token:

```bash
nomad acl token create -name 'example.user' -role-name power-users
```

## Snapshot token

A management token is [required](https://developer.hashicorp.com/nomad/commands/operator/snapshot/save)
for taking snapshots:

```bash
nomad acl token create -name 'hashi-backups' -type 'management'
```

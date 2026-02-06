# Consul ACL setup

Bootstrap:

```bash
consul acl bootstrap

export CONSUL_HTTP_TOKEN='<bootstrap-token>'

consul members
```

Create admin role:

```bash
consul acl role create -name admins -description 'Administrators' -policy-name global-management
```

Create user token:

```bash
consul acl token create -description 'flaudisio.tolentino' -role-name admins
```

Setup for next steps:

```bash
export CONSUL_HTTP_TOKEN='<my-token>'
```

## Nomad integration

Create policy for Nomad nodes:

```bash
consul acl policy create -name nomad-servers -description 'Nomad servers' -rules '@policy-rules/nomad-servers.hcl'
```

Create token for Nomad nodes:

```bash
consul acl token create -description 'Nomad servers' -node-identity 'nomad-servers:dc1' -policy-name nomad-servers

# consul acl token create -description 'nomad-server-01' -node-identity 'nomad-server-01:dc1' -policy-name nomad-servers
```

## Consul Agent tokens

For each Nomad node:

```bash
export CONSUL_HTTP_ADDR='http://nomad-server-01.home.flaudisio.cloud:8500'
export CONSUL_HTTP_TOKEN='<my-token>'

consul acl set-agent-token default <nomad-servers token secret ID>
consul acl set-agent-token agent <nomad-servers token secret ID>
```

## Snapshot token

A management token is [required](https://developer.hashicorp.com/consul/commands/snapshot/save)
for taking snapshots:

```bash
consul acl token create -description 'hashi-backups' -policy-name global-management
```

# Consul ACL setup

## Bootstrap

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

## Nomad integration

Setup for next steps:

```bash
export CONSUL_HTTP_ADDR='http://consul.home.flaudisio.cloud'
export CONSUL_HTTP_TOKEN='<admin-token>'
```

### Tokens for CONSUL AGENTS on Nomad nodes

References:

- https://developer.hashicorp.com/consul/docs/secure/acl/bootstrap#enable-acls-on-the-agents
- https://developer.hashicorp.com/consul/docs/secure/acl/bootstrap#apply-individual-tokens-to-agents

#### Scenario 1: common token for all agents

Create policy:

```bash
consul acl policy create -name consul-agents-common -description 'Consul agents (common)' -rules '@policy-rules/consul-agents-common.hcl'
```

Create token:

```bash
consul acl token create -description 'Consul agents (common)' -policy-name consul-agents-common
```

#### Scenario 2: specific tokens for each agent (using node identity)

> **Note:** this is the best practice/recommended approach.

Create token **for each** Nomad node:

```bash
nomad_server_node_names=(
  nomad-server-01
)

for name in "${nomad_server_node_names[@]}" ; do
  consul acl token create -description "$name" -node-identity "${name}:dc1"
done

nomad_client_node_names=(
  nomad-client-01
)

for name in "${nomad_client_node_names[@]}" ; do
  consul acl token create -description "$name" -node-identity "${name}:dc1"
done
```

### Tokens for NOMAD AGENTS on Nomad nodes

Create policies for Nomad nodes:

```bash
consul acl policy create -name nomad-servers -description 'Nomad servers' -rules '@policy-rules/nomad-servers.hcl'

consul acl policy create -name nomad-clients -description 'Nomad clients' -rules '@policy-rules/nomad-clients.hcl'
```

Create tokens for Nomad nodes:

```bash
consul acl token create -description 'Nomad servers' -policy-name nomad-servers
consul acl token create -description 'Nomad clients' -policy-name nomad-clients
```

## Snapshot token

A management token is [required](https://developer.hashicorp.com/consul/commands/snapshot/save)
for taking snapshots:

```bash
consul acl token create -description 'hashibackup' -policy-name global-management
```

## Monitoring tokens

```bash
# Prometheus
consul acl policy create -name prometheus-scrape -rules '@policy-rules/prometheus-scrape.hcl'
consul acl token create -description 'prometheus-scrape' -policy-name prometheus-scrape
```

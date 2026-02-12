# Ref: https://developer.hashicorp.com/nomad/docs/secure/acl/consul#nomad-agents (Nomad servers)

agent_prefix "" {
  policy = "read"
}

node_prefix "" {
  policy = "write"
}

service_prefix "" {
  policy = "write"
}

mesh = "write"
acl  = "write"

# Ref: https://developer.hashicorp.com/nomad/docs/secure/acl/consul#nomad-agents (Nomad clients)

agent_prefix "" {
  policy = "read"
}

node_prefix "" {
  policy = "write"
}

service_prefix "" {
  policy = "write"
}

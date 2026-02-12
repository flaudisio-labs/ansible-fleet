# Policy rules when using a dedicated token for Traefik jobs on Nomad
# Ref: https://community.traefik.io/t/consul-connect-with-acl/11620/2

key_prefix "traefik" {
  policy = "write"
}

service "traefik" {
  policy = "write"
}

agent_prefix "" {
  policy = "read"
}

node_prefix "" {
  policy = "read"
}

service_prefix "" {
  policy = "read"
}

# Policy rules for Prometheus service discovery (`consul_sd_configs` and Alloy's `discovery.consul`)
# Refs:
# - https://developer.hashicorp.com/nomad/tutorials/manage-clusters/prometheus-metrics#create-and-run-a-prometheus-job
# - https://grafana.com/docs/alloy/latest/reference/components/discovery/discovery.consul/

agent_prefix "" {
  policy = "read"
}

node_prefix "" {
  policy = "read"
}

service_prefix "" {
  policy = "read"
}

# Monitoring cookbook

## Prometheus

### Remove metrics

By job labels:

```bash
curl -v -X POST -g 'http://prometheus.home.flaudisio.cloud/api/v1/admin/tsdb/delete_series' \
  -d 'match[]={job="prometheus.scrape.nomad"}'

curl -v -X POST -g 'http://prometheus.home.flaudisio.cloud/api/v1/admin/tsdb/delete_series' \
  -d 'match[]={job="consul_exporter",instance="nomad-server-01"}'

curl -v -X POST -g 'http://prometheus.home.flaudisio.cloud/api/v1/admin/tsdb/delete_series' \
  -d 'match[]=probe_success{job="blackbox_exporter",module="http_2xx",instance=~".*google.*"}'

# Label starting with semicolon (must be URL-encoded)
curl -v -X POST -g 'http://prometheus.home.flaudisio.cloud/api/v1/admin/tsdb/delete_series' \
  -d 'match[]={job="docker",app=~"^%3B.*"}'
```

By metric names:

```bash
curl -v -X POST -g 'http://prometheus.home.flaudisio.cloud/api/v1/admin/tsdb/delete_series' \
  -d 'match[]={__name__="node_reboot_required"}'

curl -v -X POST -g 'http://prometheus.home.flaudisio.cloud/api/v1/admin/tsdb/delete_series' \
  -d 'match[]={__name__=~"^apt_.*"}'
```

## Loki

### Remove metrics

First, enable the retention in Loki configuration:

```yaml
compactor:
  retention_enabled: true
  delete_request_store: filesystem

limits_config:
  retention_period: 30d
  deletion_mode: filter-and-delete
```

Then call the API:

```bash
curl -v -X POST -g 'http://loki.home.flaudisio.cloud/loki/api/v1/delete?query={job="systemd_journal"}&start=1743794009'

# Check pending deletions
curl -X GET 'http://loki.home.flaudisio.cloud/loki/api/v1/delete' | jq
```

References:

- https://grafana.com/docs/loki/latest/reference/loki-http-api/#request-log-deletion
- https://grafana.com/docs/loki/latest/operations/storage/logs-deletion/
- https://grafana.com/docs/loki/latest/reference/loki-config-ref/#compactor
- https://grafana.com/docs/loki/latest/reference/loki-config-ref/#limits_config

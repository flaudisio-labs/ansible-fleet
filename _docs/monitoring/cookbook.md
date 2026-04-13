# Monitoring cookbook

## Prometheus

### Remove metrics

```bash
curl -v -X POST -g 'http://monitoring.home.flaudisio.cloud:9090/api/v1/admin/tsdb/delete_series' \
  -d 'match[]={job="prometheus.scrape.nomad"}'

curl -v -X POST -g 'http://monitoring.home.flaudisio.cloud:9090/api/v1/admin/tsdb/delete_series' \
  -d 'match[]={job="consul_exporter",instance="nomad-server-01"}'

curl -v -X POST -g 'http://monitoring.home.flaudisio.cloud:9090/api/v1/admin/tsdb/delete_series' \
  -d 'match[]=probe_success{job="blackbox_exporter",module="http_2xx",instance=~".*google.*"}'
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
curl -v -X POST -g 'http://monitoring.home.flaudisio.cloud:3100/loki/api/v1/delete?query={job="systemd_journal"}&start=1743794009'

# Check pending deletions
curl -X GET 'http://monitoring.home.flaudisio.cloud:3100/loki/api/v1/delete' | jq
```

References:

- https://grafana.com/docs/loki/latest/reference/loki-http-api/#request-log-deletion
- https://grafana.com/docs/loki/latest/operations/storage/logs-deletion/
- https://grafana.com/docs/loki/latest/reference/loki-config-ref/#compactor
- https://grafana.com/docs/loki/latest/reference/loki-config-ref/#limits_config

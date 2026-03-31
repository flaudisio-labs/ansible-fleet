# Prometheus cookbook

Remove metrics:

```bash
curl -v -X POST -g 'http://monitoring.home.flaudisio.cloud:9090/api/v1/admin/tsdb/delete_series' \
  -d 'match[]={job="prometheus.scrape.nomad"}'

curl -v -X POST -g 'http://monitoring.home.flaudisio.cloud:9090/api/v1/admin/tsdb/delete_series' \
  -d 'match[]={job="consul_exporter",instance="nomad-server-01"}'

curl -v -X POST -g 'http://monitoring.home.flaudisio.cloud:9090/api/v1/admin/tsdb/delete_series' \
  -d 'match[]=probe_success{job="blackbox_exporter",module="http_2xx",instance=~".*google.*"}'
```

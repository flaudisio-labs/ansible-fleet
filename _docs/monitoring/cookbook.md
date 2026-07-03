# Monitoring cookbook

## Prometheus

### Queries

Grouping:

```ini
count(node_systemd_unit_state)
count(node_systemd_unit_state) by (job)
count(node_systemd_unit_state) by (instance)
count(node_systemd_unit_state) by (instance, name)

count(namedprocess_namegroup_states) by (instance)
count(namedprocess_namegroup_states) by (instance, groupname)
count(namedprocess_namegroup_states{groupname="alloy"}) by (instance, groupname)

sum(namedprocess_namegroup_states) by (instance, groupname)
sum(namedprocess_namegroup_states{groupname="alloy"}) by (instance, groupname)

group(namedprocess_namegroup_states{groupname="alloy"}) by (instance, groupname)
```

### Checking cardinality

TSDB status: http://prometheus.home.flaudisio.cloud/tsdb-status

```ini
# Series count per metric or job
count({__name__!=""}) by (__name__)
count({__name__!=""}) by (job)

# Label cardinality
# To find the number of unique metric values for a specific label (e.g. 'job'):
count(node_systemd_unit_state) by (job)
count(node_systemd_unit_state) by (instance)

# Total ingested series
# To see how many series are being scraped across all jobs:
sum(scrape_samples_scraped)
sum(scrape_samples_scraped) by (job)
sum(scrape_samples_scraped) by (instance, job)
```

### Remove metrics

Configure credentials:

```bash
IFS=';' read -r monit_user monit_pass <<< "$(
  ./run ansible-vault view inventories/homelab/group_vars/all/vault.yml \
  | yq '[.vault_common_monitoring_admin_user, .vault_common_monitoring_admin_password] | join(";")'
)"
```

By job labels:

```bash
curl -v -X POST -g -u "${monit_user}:${monit_pass}" \
  'http://prometheus.home.flaudisio.cloud/api/v1/admin/tsdb/delete_series' \
  -d 'match[]={job="prometheus.scrape.nomad"}'

curl -v -X POST -g -u "${monit_user}:${monit_pass}" \
  'http://prometheus.home.flaudisio.cloud/api/v1/admin/tsdb/delete_series' \
  -d 'match[]={job="consul_exporter",instance="nomad-server-01"}'

curl -v -X POST -g -u "${monit_user}:${monit_pass}" \
  'http://prometheus.home.flaudisio.cloud/api/v1/admin/tsdb/delete_series' \
  -d 'match[]=probe_success{job="blackbox_exporter",module="http_2xx",instance=~".*google.*"}'

# Label starting with semicolon (must be URL-encoded)
curl -v -X POST -g -u "${monit_user}:${monit_pass}" \
  'http://prometheus.home.flaudisio.cloud/api/v1/admin/tsdb/delete_series' \
  -d 'match[]={job="docker",app=~"^%3B.*"}'
```

By metric names:

```bash
curl -v -X POST -g -u "${monit_user}:${monit_pass}" \
  'http://prometheus.home.flaudisio.cloud/api/v1/admin/tsdb/delete_series' \
  -d 'match[]={__name__="node_reboot_required"}'

curl -v -X POST -g -u "${monit_user}:${monit_pass}" \
  'http://prometheus.home.flaudisio.cloud/api/v1/admin/tsdb/delete_series' \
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

Then configure credentials:

```bash
IFS=';' read -r monit_user monit_pass <<< "$(
  ./run ansible-vault view inventories/homelab/group_vars/all/vault.yml \
  | yq '[.vault_common_monitoring_admin_user, .vault_common_monitoring_admin_password] | join(";")'
)"
```

Finally, call the API:

```bash
start_epoch="$( date -d '7 days ago' +'%s' )"

# Delete records
curl -v -X POST -g -u "${monit_user}:${monit_pass}" \
  "http://loki.home.flaudisio.cloud/loki/api/v1/delete?query={job=\"systemd_journal\"}&start=${start_epoch}"

curl -v -X POST -g -u "${monit_user}:${monit_pass}" \
  "http://loki.home.flaudisio.cloud/loki/api/v1/delete?query={job=\"docker\",name=~\"cloudflared-5649c319.*\"}&start=${start_epoch}"

# Check pending deletions
curl -X GET -u "${monit_user}:${monit_pass}" \
  'http://loki.home.flaudisio.cloud/loki/api/v1/delete' | jq
```

References:

- https://grafana.com/docs/loki/latest/reference/loki-http-api/#request-log-deletion
- https://grafana.com/docs/loki/latest/operations/storage/logs-deletion/
- https://grafana.com/docs/loki/latest/reference/loki-config-ref/#compactor
- https://grafana.com/docs/loki/latest/reference/loki-config-ref/#limits_config

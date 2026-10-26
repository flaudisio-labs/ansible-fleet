# Ansible Role: APT Metrics

Ansible role that exports APT package metrics for Prometheus, on a systemd timer and after every APT
transaction.

## Requirements

None.

## Role Variables

Available variables are listed below, along with default values (see `defaults/main.yml`):

```yaml
# Script location and the metrics file it writes. The role creates the directory if missing and
# leaves an existing one untouched.
apt_metrics_script_path: /usr/local/bin/apt-metrics.sh
apt_metrics_node_exporter_textfile_dir: /var/opt/node-exporter/textfile-collector
apt_metrics_output_file: "{{ apt_metrics_node_exporter_textfile_dir }}/apt-metrics.prom"

# Log each run and refresh the package lists before counting upgrades.
apt_metrics_verbose: true
apt_metrics_update_pkg_lists: true

# Timer state, name and schedule.
apt_metrics_timer_enabled: true
apt_metrics_timer_name: apt-metrics
apt_metrics_timer_state: "{{ apt_metrics_timer_enabled | ternary('started', 'stopped') }}"
apt_metrics_timer_schedule: "0/2:37"
apt_metrics_timer_timezone: America/Sao_Paulo
```

The metrics file is meant for a node-exporter textfile collector directory; change
`apt_metrics_node_exporter_textfile_dir` to wherever yours lives.

## Dependencies

None.

## Example Playbook

```yaml
- hosts: all
  roles:
    - role: apt-metrics
```

## Testing

The role ships a molecule scenario using the Docker driver; its verify step starts the oneshot unit
once and then runs [goss](https://github.com/goss-org/goss) against the metrics it writes and the
timer.

```bash
molecule test
```

## License

MIT

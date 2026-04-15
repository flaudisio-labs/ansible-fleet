#!/usr/bin/env bash
#
# apt-metrics
#
# Calls the apt-check script to fetch APT package update metrics.
#
# Based on: https://github.com/labmonkeys-space/apt-prometheus
#
##

set -eo pipefail

: "${METRICS_PREFIX:="pkg"}"

function main()
{
    local apt_check_output
    local updates
    local security
    local reboot

    # Available updates are written to stderr
    # TODO: replace with directory variable
    apt_check_output="$( apt-check.py 2>&1 )"

    updates="$( cut -d ';' -f 1 <<< "$apt_check_output" )"
    security="$( cut -d ';' -f 2 <<< "$apt_check_output" )"
    reboot="$( [[ -f /run/reboot-required ]] && echo "1" || echo "0" )"

    echo "# HELP ${METRICS_PREFIX}_upgrades_pending System package pending updates"
    echo "# TYPE ${METRICS_PREFIX}_upgrades_pending gauge"
    echo "${METRICS_PREFIX}_upgrades_pending ${updates}"

    echo "# HELP ${METRICS_PREFIX}_security_upgrades_pending System package pending security updates"
    echo "# TYPE ${METRICS_PREFIX}_security_upgrades_pending gauge"
    echo "${METRICS_PREFIX}_security_upgrades_pending ${security}"

    echo "# HELP node_reboot_required Node reboot is required for software updates"
    echo "# TYPE node_reboot_required gauge"
    echo "node_reboot_required ${reboot}"
}

main "$@"

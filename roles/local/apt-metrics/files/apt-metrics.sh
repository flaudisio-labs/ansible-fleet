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

: "${UPDATE_PKG_LISTS:=""}"
: "${METRICS_PREFIX:="pkg"}"
: "${APT_CHECK_PATH:="/lib/update-notifier/apt-check"}"

function update_pkg_lists()
{
    DEBIAN_FRONTEND="noninteractive" apt-get --quiet --yes \
        -o "Dpkg::Options::=--force-confdef" \
        -o "Dpkg::Options::=--force-confold" \
        update
}

function get_metrics()
{
    local apt_check_output
    local sanitized_output

    # Available updates are written to stderr
    if ! apt_check_output="$( "$APT_CHECK_PATH" 2>&1 )" ; then
        echo "Fatal: error running '$APT_CHECK_PATH' command: ${apt_check_output}" >&2
        exit 1
    fi

    # Filter out error messages
    sanitized_output="$( grep -E '^[0-9]+;.*' <<< "$apt_check_output" )"

    local upgrades_pending
    local security_pending
    local timestamp
    local reboot_required

    upgrades_pending="$( cut -d ';' -f 1 <<< "$sanitized_output" )"
    security_pending="$( cut -d ';' -f 2 <<< "$sanitized_output" )"
    timestamp="$( date +%s )"

    echo "# HELP ${METRICS_PREFIX}_upgrades_pending System package pending updates"
    echo "# TYPE ${METRICS_PREFIX}_upgrades_pending gauge"
    echo "${METRICS_PREFIX}_upgrades_pending ${upgrades_pending}"

    echo "# HELP ${METRICS_PREFIX}_security_upgrades_pending System package pending security updates"
    echo "# TYPE ${METRICS_PREFIX}_security_upgrades_pending gauge"
    echo "${METRICS_PREFIX}_security_upgrades_pending ${security_pending}"

    echo "# HELP ${METRICS_PREFIX}_last_run_timestamp_seconds Last execution time in UNIX epoch"
    echo "# TYPE ${METRICS_PREFIX}_last_run_timestamp_seconds gauge"
    echo "${METRICS_PREFIX}_last_run_timestamp_seconds ${timestamp}"

    reboot_required="$( [[ -f /run/reboot-required ]] && echo "1" || echo "0" )"

    echo "# HELP ${METRICS_PREFIX}_reboot_required Node reboot is required for software updates"
    echo "# TYPE ${METRICS_PREFIX}_reboot_required gauge"
    echo "${METRICS_PREFIX}_reboot_required ${reboot_required}"
}

function main()
{
    if [[ -n "$UPDATE_PKG_LISTS" ]] ; then
        update_pkg_lists
    fi

    local -r textfile_path="$1"
    local -r temp_file="/tmp/apt-metrics.$$"

    trap 'rm -f -v -- "$temp_file"' EXIT

    if [[ -n "$textfile_path" ]] ; then
        get_metrics > "$temp_file"
        mv "$temp_file" "$textfile_path"
    else
        get_metrics
    fi
}

main "$@"

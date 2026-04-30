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

: "${VERBOSE:="$APT_METRICS_VERBOSE"}"
: "${SKIP_RUN:="$APT_METRICS_SKIP_RUN"}"
: "${UPDATE_PKG_LISTS:="$APT_METRICS_UPDATE_PKG_LISTS"}"
: "${METRICS_PREFIX:="${APT_METRICS_PREFIX:-"pkg"}"}"
: "${APT_CHECK_PATH:="${APT_METRICS_APT_CHECK_PATH:-"/lib/update-notifier/apt-check"}"}"

function _msg()
{
    if [[ -n "$VERBOSE" ]] ; then
        echo "[apt-metrics] $*" >&2
    fi
}

function update_pkg_lists()
{
    _msg "Updating package lists"

    # Enable the skip flag to prevent locking errors if the script is called by
    # APT's Post-Invoke hooks
    APT_METRICS_SKIP_RUN="1" DEBIAN_FRONTEND="noninteractive" apt-get update \
        --quiet --yes \
        -o "Dpkg::Options::=--force-confdef" \
        -o "Dpkg::Options::=--force-confold"
}

function get_metrics()
{
    local apt_check_output
    local sanitized_output

    _msg "Running apt-check"

    # Available updates are written to stderr
    if ! apt_check_output="$( "$APT_CHECK_PATH" 2>&1 )" ; then
        _msg "Fatal: error running '$APT_CHECK_PATH' command: ${apt_check_output}"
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
    reboot_required="$( [[ -f /run/reboot-required ]] && echo "1" || echo "0" )"

    cat <<EOF
# HELP ${METRICS_PREFIX}_upgrades_pending System package pending updates
# TYPE ${METRICS_PREFIX}_upgrades_pending gauge
${METRICS_PREFIX}_upgrades_pending ${upgrades_pending}

# HELP ${METRICS_PREFIX}_security_upgrades_pending System package pending security updates
# TYPE ${METRICS_PREFIX}_security_upgrades_pending gauge
${METRICS_PREFIX}_security_upgrades_pending ${security_pending}

# HELP ${METRICS_PREFIX}_last_run_timestamp_seconds Last execution time in UNIX epoch
# TYPE ${METRICS_PREFIX}_last_run_timestamp_seconds gauge
${METRICS_PREFIX}_last_run_timestamp_seconds ${timestamp}

# HELP ${METRICS_PREFIX}_reboot_required Node reboot is required for software updates
# TYPE ${METRICS_PREFIX}_reboot_required gauge
${METRICS_PREFIX}_reboot_required ${reboot_required}
EOF
}

function main()
{
    if [[ -n "$SKIP_RUN" ]] ; then
        exit 0
    fi

    if [[ -n "$UPDATE_PKG_LISTS" ]] ; then
        update_pkg_lists || _msg "Warning: error updating package lists"
    fi

    local -r textfile_path="$1"
    local -r temp_file="/tmp/apt-metrics.$$"

    # shellcheck disable=SC2064
    trap "rm -f -- '$temp_file'" EXIT

    _msg "Fetching metrics"

    # Remove empty lines
    get_metrics | grep '.' > "$temp_file"

    if [[ -n "$textfile_path" ]] ; then
        _msg "Saving metrics to '$textfile_path'"
        mv "$temp_file" "$textfile_path"
    else
        cat "$temp_file"
    fi
}

main "$@"

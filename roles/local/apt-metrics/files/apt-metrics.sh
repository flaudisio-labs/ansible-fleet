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
: "${APT_CHECK_PATH:="${APT_METRICS_APT_CHECK_PATH:-"/lib/update-notifier/apt-check"}"}"

readonly NAMESPACE="pkg"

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

function run_apt_check()
{
    local output

    _msg "Running apt-check"

    # Available updates are written to stderr
    if ! output="$( "$APT_CHECK_PATH" 2>&1 )" ; then
        _msg "Fatal: error running '$APT_CHECK_PATH' command: $output"
        exit 1
    fi

    # Filter out error messages
    grep -E '^[0-9]+;.*' <<< "$output"
}

function check_int()
{
    [[ "$1" =~ ^[0-9]+$ ]] && return 0

    _msg "Warning: '$1' is not a positive integer"
    return 1
}

function get_metrics()
{
    local apt_check_output
    local total_upgrades
    local security_upgrades
    local standard_upgrades
    local timestamp
    local reboot_required

    apt_check_output="$( run_apt_check )"

    total_upgrades="$( cut -d ';' -f 1 <<< "$apt_check_output" )"
    security_upgrades="$( cut -d ';' -f 2 <<< "$apt_check_output" )"
    standard_upgrades="$(( total_upgrades - security_upgrades ))"

    check_int "$total_upgrades" || total_upgrades="-1"
    check_int "$security_upgrades" || security_upgrades="-1"
    check_int "$standard_upgrades" || standard_upgrades="-1"

    timestamp="$( date +%s )"
    reboot_required="$( [[ -f /run/reboot-required ]] && echo "1" || echo "0" )"

    cat <<EOF
# HELP ${NAMESPACE}_upgrades_available Number of available system package upgrades
# TYPE ${NAMESPACE}_upgrades_available gauge
${NAMESPACE}_upgrades_available{type="standard"} ${standard_upgrades}

# HELP ${NAMESPACE}_upgrades_pending System package pending updates
# TYPE ${NAMESPACE}_upgrades_pending gauge
${NAMESPACE}_upgrades_pending ${total_upgrades}

# HELP ${NAMESPACE}_security_upgrades_pending System package pending security updates
# TYPE ${NAMESPACE}_security_upgrades_pending gauge
${NAMESPACE}_security_upgrades_pending ${security_upgrades}

# HELP ${NAMESPACE}_last_run_timestamp_seconds Last execution time in UNIX epoch
# TYPE ${NAMESPACE}_last_run_timestamp_seconds gauge
${NAMESPACE}_last_run_timestamp_seconds ${timestamp}

# HELP ${NAMESPACE}_reboot_required Node reboot is required for software updates
# TYPE ${NAMESPACE}_reboot_required gauge
${NAMESPACE}_reboot_required ${reboot_required}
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

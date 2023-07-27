#!/usr/bin/env bash
#
# nomad-backups.sh
#
##

# shellcheck disable=SC2174

set -o pipefail

: "${CONFIG_FILE:="/etc/nomad-backups.env"}"

readonly ProgramName="nomad-backups"
readonly ProgramVersion="0.2.0"


_msg()
{
    echo -e "[$( date --utc -Iseconds )] $*" >&2
}

log_info()
{
    _msg "[INFO] $*"
}

log_warn()
{
    _msg "[WARN] $*"
}

log_error()
{
    _msg "[EROR] $*"
}

log_debug()
{
    [[ -n "$DEBUG" ]] && _msg "[DEBG] $*"
}

check_dependencies()
{
    local -r commads=( nomad shuf )
    local cmd
    local error=0

    log_debug "Checking required commands"

    for cmd in "${commads[@]}" ; do
        if ! command -v "$cmd" > /dev/null ; then
            log_error "Command not found: $cmd"
            error=1
        fi
    done

    if [[ $error -ne 0 ]] ; then
        log_error "One or more errors were found; aborting"
        exit 3
    fi
}

load_config()
{
    set -o allexport

    # shellcheck source=/dev/null
    if ! . "$CONFIG_FILE" ; then
        log_warn "Could not load config file; using default values"
    fi

    set +o allexport

    # Set default values to required variables
    : "${BACKUP_DIR:="/var/opt/nomad-backups"}"
    : "${ENABLE_RETENTION_POLICY:="false"}"
    : "${KEEP_LAST:="60"}"
}

create_backup_dir()
{
    log_info "Creating backup directory '$BACKUP_DIR'"

    if ! mkdir -p -m 700 "$BACKUP_DIR" > /dev/null ; then
        log_error "Could not create backup directory; aborting"
        exit 4
    fi
}

create_nomad_snapshot()
{
    local -r snapshot_file="${BACKUP_DIR}/$( date --utc +'%Y%m%d-%H%M%S' ).snap"

    log_info "Running Nomad snapshot command"

    if ! nomad operator snapshot save "$snapshot_file" ; then
        log_error "Could not save Nomad snapshot; aborting"
        exit 1
    fi

    log_info "Snapshot successfully created!"
}

run_retention_policy()
{
    if [[ ! "$ENABLE_RETENTION_POLICY" =~ ^(true|yes|1)$ ]] ; then
        log_info "Retention policy is disabled, skipping removal of old backups"
        return 0
    fi

    log_info "Removing old backups (keeping last $KEEP_LAST files)"

    # List backup files by modification time, exclude the KEEP_LAST most recent files
    # from the list, then remove the remaining files
    if ! find "$BACKUP_DIR" -type f -printf '%TY-%Tm-%TdT%TT %p\n' \
        | sort --reverse \
        | tail -n +"$(( KEEP_LAST + 1 ))" \
        | awk '{ print $2 }' \
        | xargs -I '{}' rm -f -v -- '{}'
    then
        log_error "Error removing old backup files; see output for details"
        return 1
    fi

    log_info "Old backup files successfully removed!"
}

main()
{
    local sleep_secs

    log_info "Running $ProgramName v$ProgramVersion"

    check_dependencies
    load_config

    if [[ "$1" == "--cron" ]] ; then
        sleep_secs="$( shuf -i 1-20 -n 1 )"

        log_info "Running in cron mode - sleeping for $sleep_secs seconds"
        sleep "$sleep_secs"
    fi

    create_backup_dir
    create_nomad_snapshot
    run_retention_policy

    log_info "Program finished"
}


main "$@"

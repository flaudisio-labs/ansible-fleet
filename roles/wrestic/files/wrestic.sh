#!/usr/bin/env bash
#
# wrestic.sh
#
##

[[ -n "$DRY_RUN" ]] && ForgetOpts="--dry-run"

: ${WRESTIC_CONFIG:="/etc/wrestic.env"}


end_script()
{
    echo "==> Finalizing wrestic at $( date --iso-8601=seconds )"
    echo "--------------------------------------------------------------------"
}

notify_error()
{
    local message="$*"

    if ! command -v notify-send > /dev/null ; then
        echo "Warning: command 'notify-send' not found" >&2
        return 1
    fi

    notify-send --urgency=critical --icon dialog-error "Wrestic Backups" "$message" 2>> /tmp/errors.txt
}

check_sanity()
{
    echo "==> Checking environment"

    if ! command -v restic 2> /dev/null ; then
        echo "Fatal: command 'restic' not found" >&2
        exit 3
    fi

    echo "==> Environment is OK"
}

load_config()
{
    echo "==> Loading config"

    if ! . "$WRESTIC_CONFIG" ; then
        echo "Fatal: error loading configuration file '$WRESTIC_CONFIG'" >&2
        exit 1
    fi

    echo "==> Config file successfully loaded"
}

run_init()
{
    echo "==> Running init"

    (
        set -x
        restic init --verbose --cleanup-cache
    )

    echo "==> Init done"
}

run_backup()
{
    echo "==> Running backup"

    (
        set -x
        restic backup \
            --verbose \
            --host "$Hostname" \
            --exclude-caches \
            --exclude-file "$ExcludeFile" \
            "${BackupDirs[@]}"
    )

    [[ $? -ne 0 ]] && notify_error "Error running the 'backup' command. Please check the logs."

    echo "==> Backup done"
}

run_forget()
{
    local prune_opt=""
    local keep_tag_opts=()
    local tag

    if [[ "$1" == "--prune" ]] ; then
        prune_opt="--prune"
    fi

    for tag in "${KeepTags[@]}" ; do
        keep_tag_opts+=( --keep-tag "$tag" )
    done

    echo "==> Running forget"

    (
        set -x
        restic forget $ForgetOpts $prune_opt "${keep_tag_opts[@]}" \
            --verbose \
            --compact \
            --host "$Hostname" \
            --group-by host \
            --keep-last "$KeepLast" \
            --keep-within "$KeepWithin" \
            --keep-daily "$KeepDaily" \
            --keep-weekly "$KeepWeekly" \
            --keep-monthly "$KeepMonthly" \
            --keep-yearly "$KeepYearly"
    )

    [[ $? -ne 0 ]] && notify_error "Error running the 'forget' command. Please check the logs."

    echo "==> Forget done"
}

run_prune()
{
    echo "==> Running prune"

    (
        set -x
        restic prune --verbose --cleanup-cache
    )

    echo "==> Prune done"
}

run_check()
{
    echo "==> Running check"

    (
        set -x
        restic check --verbose --cleanup-cache --check-unused
    )

    [[ $? -ne 0 ]] && notify_error "Error running the 'check' command. Please check the logs."

    echo "==> Check done"
}

main()
{
    echo "--------------------------------------------------------------------"
    echo "==> Starting wrestic at $( date --iso-8601=seconds )"

    trap end_script EXIT

    check_sanity
    load_config

    echo "==> restic version"
    restic version

    case $1 in
        init)
            run_init
        ;;

        backup|'')
            run_backup
        ;;

        forget)
            run_forget
        ;;

        prune)
            run_prune
        ;;

        check)
            run_check
        ;;

        retention-policy)
            run_forget --prune || exit $?
            run_check
        ;;

        prune-check)
            run_prune || exit $?
            run_check
        ;;

        full-cycle)
            run_backup || exit $?
            run_forget || exit $?
            run_prune || exit $?
            run_check
        ;;

        *)
            echo "Fatal: invalid option: $1" >&2
            exit 2
        ;;
    esac
}


main "$@"

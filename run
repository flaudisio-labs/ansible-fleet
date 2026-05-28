#!/usr/bin/env bash

set -eo pipefail

function _run()
{
    echo "+ $*" >&2
    exec "$@"
}

function main()
{
    if [[ -z "$1" || "$1" == "shell" ]] ; then
        _run mise exec -- "$SHELL"
    fi

    local cmd=( "$@" )

    [[ "$1" == ansible* ]] || cmd=( ansible-playbook "$@" )

    command -v ansible &> /dev/null || cmd=( mise exec -- "${cmd[@]}" )

    _run "${cmd[@]}"
}

main "$@"

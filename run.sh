#!/usr/bin/env bash

set -eo pipefail

CMD=( "$@" )

if [[ "$1" != ansible* ]] ; then
    CMD=( ansible-playbook "$@" )
fi

if ! command -v ansible > /dev/null ; then
    eval "$( mise run venv-activate )"
fi

echo "+ ${CMD[*]}" >&2

exec "${CMD[@]}"

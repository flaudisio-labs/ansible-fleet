#!/usr/bin/env bash

if ! command -v ansible > /dev/null ; then
    eval "$( mise run venv-activate )"
fi

set -e
set -o pipefail
set -x

ansible-playbook "$@"

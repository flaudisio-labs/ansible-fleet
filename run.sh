#!/usr/bin/env bash

if [[ $# -lt 2 ]] ; then
    echo "Usage: $0 <inventory> <playbook> [options]" >&2
    exit 2
fi

readonly Inventory="$1"
readonly Playbook="$2"

shift 2

set -e
set -o pipefail
set -x

ansible-playbook -i "$Inventory" "$Playbook" "$@"

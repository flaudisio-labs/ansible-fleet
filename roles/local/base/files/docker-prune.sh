#!/usr/bin/env bash

set -o pipefail

function _msg()
{
    echo "[$( date --utc +'%Y-%m-%d %H:%M:%S' )] $*" >&2
}

# 'docker system prune --volumes' leaves NFS volumes behind; remove the unused ones.
function _prune_nfs_volumes()
{
    docker volume ls --quiet --filter 'dangling=true' \
        | xargs --no-run-if-empty --max-args 50 \
            docker volume inspect --format '{{.Name}}={{index .Options "type"}}' \
        | awk -F '=' '$2 == "nfs" { print $1 }' \
        | xargs --no-run-if-empty docker volume rm
}

function main()
{
    if ! command -v docker > /dev/null ; then
        _msg "Command 'docker' not found; exiting"
        exit 0
    fi

    _msg "Running system prune..."

    if ! docker system prune --force --all --volumes ; then
        _msg "Error running 'docker system prune'; see the script output for details"
        exit 1
    fi

    _msg "Removing unused NFS volumes..."

    if ! _prune_nfs_volumes ; then
        _msg "Error running 'docker volume rm'; see the script output for details"
        exit 1
    fi

    _msg "Done!"
}

main "$@"

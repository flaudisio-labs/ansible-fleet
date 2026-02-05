#!/usr/bin/env bash

function _msg()
{
    echo -e "[$( date --utc +'%Y-%m-%d %H:%M:%S' )] $*" >&2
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

    _msg "Done!"
}

main "$@"

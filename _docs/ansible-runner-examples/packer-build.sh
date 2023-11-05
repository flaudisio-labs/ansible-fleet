#!/usr/bin/env bash

set -e
set -o pipefail

: "${VAULT_PASSWORD:="somepassword"}"

export VAULT_PASSWORD

export PROVIDER="homelab"
export ENVIRONMENT="production"
export SERVICE="packer-build"
export NODE_NAME="localhost"

export REPO_VERSION="main"

curl -m 5 --retry 2 -fL "http://releases.prd.lab.flaudisio.cloud/ansible-runner/current.sh" \
    | sudo -E -H bash -s -- --packer-build

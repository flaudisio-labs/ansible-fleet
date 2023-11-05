#!/bin/bash

provider="homelab"
environment="production"
service="labtests"
node_name="labtests-vm-01"

export REPO_VERSION="main"

export PROVIDER="${provider}"
export ENVIRONMENT="${environment}"
export SERVICE="${service}"
export NODE_NAME="${node_name}"

curl -m 5 --retry 2 -fL "http://releases.prd.lab.flaudisio.cloud/ansible-runner/current.sh" | bash -s -- --user-data

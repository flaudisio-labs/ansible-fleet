# Ansible Playbooks

Playbooks for provisioning servers using Ansible.

## Setup

1. Install [mise-en-place](https://mise.jdx.dev/installing-mise.html).

1. Install required tools:

    ```bash
    mise install
    ```

1. Install Ansible and Galaxy dependencies:

    ```bash
    mise run install
    ```

1. Configure the Ansible Vault password:

    ```bash
    doppler login

    mise run vault:password
    ```

## Running Ansible

1. If necessary, configure SSH keys:

    ```bash
    export ANSIBLE_PRIVATE_KEY_FILE=~/.ssh/oci/production
    ```

1. Use the `run` helper to enter a shell with Ansible enabled:

    ```bash
    ./run shell
    ```

1. Run Ansible:

    ```bash
    ansible all -i inventories/oci/production/servers.ini -m ping

    ansible-playbook -i inventories/oci/production/servers.ini playbooks/oci/fleet.yml
    ```

1. (Alternative) You can also run Ansible using the helper as a "wrapper":

    ```bash
    # Defaults to 'ansible-playbook [args]'
    ./run -i inventories/oci/production/servers.ini playbooks/oci/fleet.yml

    # Ansible commands are supported as well
    ./run ansible all -i inventories/oci/production/servers.ini -m ping
    ./run ansible-vault edit inventories/oci/production/group_vars/all/vault.yml
    ```

## Cleanup

To remove the Ansible virtualenv and downloaded collections/roles, run:

```bash
mise run clean
```

## Bootstrapping new servers

New servers need only the `python3` executable. For continuous configuration, the [ansible-runner script](scripts/ansible-runner.sh)
should be configured on nodes by using one or more of the following methods:

1. [Packer](_docs/ansible-runner-examples/packer-build.sh) - see the [Golden Images](https://github.com/flaudisio-labs/golden-images)
   repository
1. [User data](_docs/ansible-runner-examples/user-data.sh) - see the [Terraform Catalog](https://github.com/flaudisio-labs/terraform-service-catalog)
   repository
1. [Ansible role](roles/local/ansible-runner)

## License

© 2023 Flaudísio Tolentino

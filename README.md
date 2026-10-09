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
    ansible all -i inventories/oci/servers.ini -m ping

    ansible-playbook -i inventories/oci/servers.ini playbooks/oci/fleet.yml
    ```

1. (Alternative) You can also run Ansible using the helper as a "wrapper":

    ```bash
    # Defaults to 'ansible-playbook [args]'
    ./run -i inventories/oci/servers.ini playbooks/oci/fleet.yml

    # Ansible commands are supported as well
    ./run ansible all -i inventories/oci/servers.ini -m ping
    ./run ansible-vault edit inventories/oci/group_vars/all/vault.yml
    ```

## Lint

To run the linters (yamllint, shellcheck, markdownlint, ...) over the repository:

```bash
mise run lint
```

## Cleanup

To remove the Ansible virtualenv and downloaded collections/roles, run:

```bash
mise run clean
```

## License

© 2023 Flaudísio Tolentino

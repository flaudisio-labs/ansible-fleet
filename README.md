# Ansible Playbooks

Playbooks for service provisioning using Ansible.

## Usage

1. Install Ansible and Galaxy dependencies:

    ```console
    $ make install-ansible
    $ make install-galaxy-deps
    ```

1. Enable the virtualenv:

    ```console
    $ eval $( make activate )
    $ ansible --version
    ```

1. Create the Vault password file:

    ```console
    $ make vault-password-file
    ```

1. Configure any required SSH keys and run Ansible against hosts:

    ```console
    $ export ANSIBLE_PRIVATE_KEY_FILE=~/.ssh/fcorp/example.pem
    $ ansible all -i inventories/oracle/production/example.ini -m ping
    $ ansible-playbook playbooks/example.yml -i inventories/oracle/production/example.ini
    ```

## Cleanup

To remove the Ansible virtualenv and downloaded collections/roles, run:

```console
$ make uninstall
```

## Bootstrapping new servers

New servers only need the `python3` executable, but we create a virtualenv to install dependencies required by some Ansible
modules used by this repository (e.g. `community.docker.docker_compose`). The virtualenv path is defined in both
[`ansible.cfg`](ansible.cfg) and the [bootstrap playbook](playbooks/deployment/bootstrap.yml).

To bootstrap a server, follow the steps below:

1. Add the new server to an inventory file (e.g. `inventories/oracle/production/servers.ini`)
1. Connect to the VPN
1. Run the bootstrap playbook:

    ```console
    $ export ANSIBLE_PRIVATE_KEY_FILE=~/.ssh/fcorp/example.pem
    $ ansible-playbook playbooks/deployment/bootstrap.yml -i inventories/example/production/example.ini
    ```

## License

© 2022 FCorp

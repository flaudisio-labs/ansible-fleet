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

1. Configure the Ansible Vault password:

    ```console
    $ doppler login

    $ make vault-password
    ```

1. Configure any required SSH keys and run Ansible against hosts:

    ```console
    $ export ANSIBLE_PRIVATE_KEY_FILE=~/.ssh/fcorp/oracle/production.pem

    $ ansible all -i inventories/oracle/production/example.ini -m ping

    $ ansible-playbook playbooks/oracle/role-example.yml -i inventories/oracle/production/example.ini
    ```

## Cleanup

To remove the Ansible virtualenv and downloaded collections/roles, run:

```console
$ make uninstall
```

## Bootstrapping new servers

New servers need only the `python3` executable. To bootstrap them so they can be managed by Ansible, we create a Python
virtualenv to install dependencies that may be required for some Ansible modules (e.g. `community.docker.docker_compose`).
The virtualenv path is defined in the [`ansible.cfg`](ansible.cfg) file and the [bootstrap playbook](playbooks/_common/maint-bootstrap-node.yml).

To bootstrap a server, follow the steps below:

1. Add the new server to an inventory file (e.g. `inventories/oracle/production/example.ini`)
1. Connect to the VPN
1. Run the bootstrap playbook:

    ```console
    $ export ANSIBLE_PRIVATE_KEY_FILE=~/.ssh/fcorp/oracle/production.pem
    $ # or...
    $ # ssh-add ~/.ssh/fcorp/oracle/production.pem

    $ ansible-playbook playbooks/_common/maint-bootstrap-node.yml -i inventories/oracle/production/example.ini
    ```

## License

© 2023 FCorp

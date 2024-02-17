# Nomad cluster upgrade

Overview:

- Prepare
- Upgrade servers and make sure the cluster is OK
- Upgrade clients and check workload health

## Preparation

Double-check the related documentation and upgrade paths:

- https://developer.hashicorp.com/nomad/install
- https://developer.hashicorp.com/nomad/docs/upgrade/upgrade-specific
- https://developer.hashicorp.com/nomad/docs/upgrade

## Upgrade servers

Disable `ansible-runner` executions:

```console
$ ansible all -i inventories/homelab/production/nomad-01-servers.ini -m shell -a 'touch /etc/ansible-runner/skip-run'
```

Change version of servers in `inventories/homelab/production/group_vars/nomad_01_servers/main.yml`:

```yaml
nomad_version: 1.7.5
```

Double-check if all raft peers are OK and find out the leader:

```console
$ ansible all -i inventories/homelab/production/nomad-01-servers.ini -m shell -a 'nomad operator raft list-peers ; echo .'
nomad-01-server-01 | CHANGED | rc=0 >>
Node                     ID                                    Address             State     Voter  RaftProtocol
nomad-01-server-01.mga1  a7662334-4afb-fa72-542a-eb66b7efc069  192.168.1.111:4647  leader    true   3
nomad-01-server-02.mga1  df014f6a-43c3-ac91-cf68-4239f2718f5a  192.168.1.112:4647  follower  true   3
nomad-01-server-03.mga1  89776ad3-2fd7-52b2-087a-0315f81a4b09  192.168.1.113:4647  follower  true   3
.
...omitted
```

The leader agent **must be leaved for last**. In this example, it's the `nomad-01-server-01.mga1` node.

For each node:

1. Upgrade the Nomad binary and restart the service:

    ```console
    $ ansible-playbook -i inventories/homelab/production/nomad-01-servers.ini playbooks/homelab/role-nomad-01-servers.yml -t nomad --diff -l nomad-01-server-02
    ```

1. Check if the node is in sync with the cluster:

    ```console
    $ ansible all -i inventories/homelab/production/nomad-01-servers.ini -m shell -a 'nomad agent-info | grep last_log_index'
    ```

1. Check if all cluster members are OK:

    ```console
    $ ansible all -i inventories/homelab/production/nomad-01-servers.ini -m shell -a 'nomad server members ; echo .'
    $ ansible all -i inventories/homelab/production/nomad-01-servers.ini -m shell -a 'nomad node status ; echo .'
    ```

1. Check if raft status is OK:

    ```console
    $ ansible all -i inventories/homelab/production/nomad-01-servers.ini -m shell -a 'nomad operator raft list-peers ; echo .'
    ```

## Upgrade clients

Change version of clients in `inventories/homelab/production/group_vars/nomad_01_clients/main.yml`:

```yaml
nomad_version: 1.7.5
```

For each client node, run a similar process of servers:

```console
$ ansible all -i inventories/homelab/production/nomad-01-clients.ini -m shell -a 'touch /etc/ansible-runner/skip-run'

$ ansible-playbook -i inventories/homelab/production/nomad-01-clients.ini playbooks/homelab/role-nomad-01-clients.yml -t nomad --diff -l nomad-01-client-01

$ ansible all -i inventories/homelab/production/nomad-01-clients.ini -m shell -a 'nomad agent-info ; echo .'

$ ansible all -i inventories/homelab/production/nomad-01-servers.ini -m shell -a 'nomad node status ; echo .'
```

## Post-upgrade steps

Re-enable `ansible-runner`:

```console
$ ansible all -i inventories/homelab/production/nomad-01-servers.ini -m shell -a 'rm -fv /etc/ansible-runner/skip-run'
$ ansible all -i inventories/homelab/production/nomad-01-clients.ini -m shell -a 'rm -fv /etc/ansible-runner/skip-run'
```

Update the [.tool-versions file](https://github.com/fcorp-team/nomad-config-live/blob/main/.tool-versions) accordingly in
Nomad Configuration Live repository.

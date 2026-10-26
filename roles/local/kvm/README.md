# Ansible Role: KVM

Ansible role that installs KVM/QEMU and libvirt, adds users to the virtualization groups and manages
libvirt networks.

## Requirements

- A CPU with hardware virtualization enabled.

## Role Variables

Available variables are listed below, along with default values (see `defaults/main.yml`):

```yaml
# Package sets to install.
kvm_install_server_packages: true
kvm_server_packages:
  - bridge-utils
  - libvirt-clients
  - libvirt-daemon-system
  - qemu-kvm
kvm_install_virt_manager: false
kvm_virt_manager_packages:
  - virt-manager
  - gir1.2-spiceclientgtk-3.0
  - ssh-askpass-gnome
kvm_install_client_utilities: false
kvm_client_utilities_packages:
  - cloud-image-utils
  - genisoimage

# Users and groups.
kvm_system_groups:
  - kvm
  - libvirt
kvm_users: []

# libvirt tuning and networks.
kvm_disable_libvirt_qemu_security_driver: false
kvm_libvirt_manage_networks: false
kvm_libvirt_enable_networks: []
kvm_libvirt_disable_networks: []
```

## Dependencies

None.

## Example Playbook

```yaml
- hosts: all
  roles:
    - role: kvm
      vars:
        kvm_users:
          - ubuntu
```

## License

MIT

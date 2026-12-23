#!/bin/bash

set -xeuo pipefail

# Required by OSTree to sandbox SELinux policy finalization when staging bootc deployments
dnf -y install bubblewrap

# Set up basic networking:
dnf -y install openssh-server NetworkManager
systemctl mask sshd.service sshd.socket

# Set up firewalld
dnf -y install firewalld
systemctl disable firewalld # firewalld must be enabled by host-config confext after provisioning via ssh

# Set up clock synchronization:
/run/chrony/install.sh

# Install cloud-init:
dnf -y install cloud-init
systemctl enable \
  cloud-init-local.service \
  cloud-init.service \
  cloud-config.service \
  cloud-final.service
rm -rf /run/cloud-init

# Install QEMU Guest Agent:
dnf -y install qemu-guest-agent
systemctl enable qemu-guest-agent

# Install Docker:
dnf install -y yum-utils
dnf config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo
dnf install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
systemctl disable docker
printf 'DOCKER_GID=%s\n' "$(getent group docker | cut -d: -f3)" \
  >/usr/lib/host.env # useful for Docker socket proxies which run as non-root users

# Install Netbird:
/run/netbird/install.sh

# Set up host-config confext system:
/run/host-config/install.sh

# Set up sudo:
dnf -y install sudo

# Clean up:
dnf clean all
rm /var/{log,cache,lib}/* -rf

#!/bin/bash
set -ouex pipefail

# Copy any custom system files if present
if [ -d /ctx/system_files ] && [ "$(ls -A /ctx/system_files)" ]; then
    cp -avf /ctx/system_files/. /
fi

# Install pre-signed NVIDIA open kernel modules and Universal Blue MOK certificate
dnf5 -y install \
    /tmp/akmods-rpms/kmods/kmod-nvidia-*.rpm \
    /tmp/akmods-rpms/ublue-os/ublue-os-nvidia-addons-*.rpm

# Enable the negativo17 NVIDIA userspace repo added by ublue-os-nvidia-addons
sed -i 's@enabled=0@enabled=1@g' /etc/yum.repos.d/negativo17-fedora-nvidia.repo

# Install NVIDIA userspace drivers, CUDA, VAAPI, and settings
dnf5 -y install \
    nvidia-driver \
    nvidia-driver-cuda \
    nvidia-settings \
    libva-nvidia-driver

# Disable third-party repo after install and clean DNF metadata for bootc lint
sed -i 's@enabled=1@enabled=0@g' /etc/yum.repos.d/negativo17-fedora-nvidia.repo
dnf5 clean all

# Rebuild initramfs so the NVIDIA kernel modules load early at boot
QUALIFIED_KERNEL="$(rpm -q --qf '%{VERSION}-%{RELEASE}.%{ARCH}\n' kernel)"
/usr/bin/dracut --no-hostonly --kver "$QUALIFIED_KERNEL" --reproducible -v --add ostree -f "/lib/modules/$QUALIFIED_KERNEL/initramfs.img"
chmod 0600 "/lib/modules/$QUALIFIED_KERNEL/initramfs.img"

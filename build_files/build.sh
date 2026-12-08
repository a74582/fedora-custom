#!/bin/bash
set -ouex pipefail

# Copy any custom system files if present
if [ -d /ctx/system_files ] && [ "$(ls -A /ctx/system_files)" ]; then
    cp -avf /ctx/system_files/. /
fi

# 1. Install ublue-os-nvidia-addons FIRST so negativo17-fedora-nvidia.repo is added
dnf5 -y install /tmp/akmods-rpms/ublue-os/ublue-os-nvidia-addons-*.rpm

# 2. Enable the negativo17 NVIDIA userspace repo
sed -i 's@enabled=0@enabled=1@g' /etc/yum.repos.d/negativo17-fedora-nvidia.repo

# 3. Extract the exact kernel version from the kmod filename
KMOD_RPM="$(ls /tmp/akmods-rpms/kmods/kmod-nvidia-*.rpm | head -n 1)"
TARGET_KERNEL="$(basename "$KMOD_RPM" | sed -E 's/^kmod-nvidia-([0-9]+\.[0-9]+\.[0-9]+-[0-9]+\.fc[0-9]+\.[^-]+)-.*/\1/')"

# Ensure the matching Fedora kernel is installed if the base image kernel ever differs
INSTALLED_KERNEL="$(rpm -q --qf '%{VERSION}-%{RELEASE}.%{ARCH}' kernel)"
if [ "$INSTALLED_KERNEL" != "$TARGET_KERNEL" ]; then
    dnf5 -y install "kernel-${TARGET_KERNEL}" "kernel-core-${TARGET_KERNEL}" "kernel-modules-${TARGET_KERNEL}" "kernel-modules-core-${TARGET_KERNEL}"
fi

# 4. Install the pre-signed kmod and userspace NVIDIA drivers together
dnf5 -y install \
    /tmp/akmods-rpms/kmods/kmod-nvidia-*.rpm \
    nvidia-driver \
    nvidia-driver-cuda \
    nvidia-settings \
    libva-nvidia-driver

curl -s -L https://nvidia.github.io/libnvidia-container/stable/rpm/nvidia-container-toolkit.repo -o /etc/yum.repos.d/nvidia-container-toolkit.repo
dnf5 install -y nvidia-container-toolkit
rm -f /etc/yum.repos.d/nvidia-container-toolkit.repo

# 5. Disable third-party repo after install and clean DNF metadata for bootc lint
sed -i 's@enabled=1@enabled=0@g' /etc/yum.repos.d/negativo17-fedora-nvidia.repo
dnf5 clean all

# 6. Rebuild initramfs for the target kernel
/usr/bin/dracut --no-hostonly --kver "$TARGET_KERNEL" --reproducible -v --add ostree -f "/lib/modules/$TARGET_KERNEL/initramfs.img"
chmod 0600 "/lib/modules/$TARGET_KERNEL/initramfs.img"

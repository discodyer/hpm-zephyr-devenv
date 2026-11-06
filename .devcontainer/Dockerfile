# syntax=docker/dockerfile:1.7
# Copyright (c) 2026 The HPM Zephyr Module Contributors
# Copyright (c) 2026 Cody Gu <gujiaqi@iscas.ac.cn>
# SPDX-License-Identifier: Apache-2.0
#
# Reproducible HPM5361 and Zephyr development container.
#
# The Zephyr base image is pinned to a release tag and digest. Dependabot or a
# maintainer should update both together after validating the workspace.
ARG ZEPHYR_DOCKER_IMAGE=ghcr.io/zephyrproject-rtos/zephyr-build:v0.29.4@sha256:ea36f06d4a272d5efd4720ba213a32bf71d19c57b3d487e408dc03497208b117
FROM ${ZEPHYR_DOCKER_IMAGE}

USER root
SHELL ["/bin/bash", "-o", "pipefail", "-c"]
ENV DEBIAN_FRONTEND=noninteractive

# Runtime tools used for USB/JTAG access, serial consoles, networking, GDB, and
# building the pinned OpenOCD backport supplied by the west manifest.
RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        autoconf \
        automake \
        autossh \
        ca-certificates \
        curl \
        gdb-multiarch \
        iproute2 \
        iputils-ping \
        libcapstone-dev \
        libftdi1-dev \
        libgpiod-dev \
        libhidapi-dev \
        libjaylink-dev \
        libjim-dev \
        libtool \
        libtool-bin \
        libusb-1.0-0-dev \
        lsof \
        minicom \
        netcat-openbsd \
        openssh-client \
        picocom \
        pkg-config \
        socat \
        strace \
        tar \
        tcpdump \
        telnet \
        texinfo \
        usbutils \
    && apt-get clean \
    && rm -rf \
        /var/lib/apt/lists/* \
        /var/cache/apt/archives/* \
        /var/cache/apt/archives/partial/* \
        /tmp/*

# Helpers for a locally attached probe or a remote OpenOCD GDB endpoint.
COPY --chmod=0755 scripts/check-remote-gdb.sh /usr/local/bin/check-remote-gdb
COPY --chmod=0755 scripts/remote-gdb-relay.sh /usr/local/bin/remote-gdb-relay
COPY --chmod=0755 scripts/ttyhpm-hotplug /usr/local/bin/ttyhpm-hotplug
COPY --chmod=0755 scripts/zephyr-gdb.sh /usr/local/bin/zephyr-gdb

# Keep the non-root user supplied by the official Zephyr build image. This
# avoids root-owned files in bind-mounted workspaces and is required by the
# Dev Container USB and serial-device workflow.
RUN getent group plugdev >/dev/null || groupadd --system plugdev \
    && usermod -aG dialout,plugdev user

COPY --chown=user:user .devcontainer/gitconfig /home/user/.gitconfig
COPY --chown=user:user .devcontainer/sshconfig /home/user/.ssh/config
RUN chown user:user /home/user/.ssh \
    && chmod 700 /home/user/.ssh \
    && chmod 600 /home/user/.ssh/config

ENV HPM_SDK_BASE=/workdir/zephyr-workspace/modules/hal/hpm_sdk \
    OPENOCD_SCRIPTS=/workdir/zephyr-workspace/.tools/openocd-hpm/share/openocd/scripts \
    ZEPHYR_TOOLCHAIN_VARIANT=zephyr

USER user
WORKDIR /workdir/zephyr-workspace

CMD ["/bin/bash"]

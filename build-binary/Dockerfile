ARG DISTRO_VERSION="26.10"
ARG DISTRO="ubuntu"
ARG BASE_IMAGE=${DISTRO}:${DISTRO_VERSION}
FROM ${BASE_IMAGE}

ARG DISTRO_VERSION
ENV DISTRO_VERSION=${DISTRO_VERSION}
ARG DISTRO
ENV DISTRO=${DISTRO}

# Install Dependencies
RUN export DEBIAN_FRONTEND=noninteractive && \
    apt-get -o Acquire::Retries=3 -qq --error-on=any update && \
    apt-get -o Acquire::Retries=3 -qq -y --no-install-recommends install \
    # Build Tools
    build-essential \
    ca-certificates \
    debhelper \
    devscripts \
    fakeroot \
    libbz2-dev \
    libonig-dev \
    lintian \
    lsb-release \
    minisign \
    pandoc \
    pkgconf \
    quilt \
    wget \
    # Ghostty Dependencies
    # https://ghostty.org/docs/install/build#debian-and-ubuntu
    gettext \
    libadwaita-1-dev \
    libgtk-4-dev \
    libxml2-utils && \
    if [ "$DISTRO" = "ubuntu" ] || [ "$DISTRO" = "kali" ]; then \
        apt-get -qq -y --no-install-recommends install libgtk4-layer-shell-dev; \
    fi && \
    if [ "$DISTRO" = "kali" ]; then \
        apt-get -qq -y --no-install-recommends install gcc-multilib; \
    fi && \
    # Clean up for better caching
    rm -rf /var/lib/apt/lists/*

# Install zig
# https://ziglang.org/download/
ARG ZIG_VERSION="0.17.1"
RUN wget -nv --tries=3 "https://ziglang.org/download/$ZIG_VERSION/zig-$(uname -m)-linux-$ZIG_VERSION.tar.xz" && \
    wget -nv --tries=3 "https://ziglang.org/download/$ZIG_VERSION/zig-$(uname -m)-linux-$ZIG_VERSION.tar.xz.minisig" && \
    minisign -Vm "zig-$(uname -m)-linux-$ZIG_VERSION.tar.xz" -P "RWSGOq2NVecA2UPNdBUZykf1CCb147pkmdtYxgb3Ti+JO/wCYvhbAb/U" && \
    tar -xf "zig-$(uname -m)-linux-$ZIG_VERSION.tar.xz" -C /opt && \
    rm zig-* && \
    ln -s "/opt/zig-$(uname -m)-linux-$ZIG_VERSION/zig" /usr/local/bin/zig

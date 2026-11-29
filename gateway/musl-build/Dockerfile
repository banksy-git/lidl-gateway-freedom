# Lexra MIPS toolchain only (steps 1-4 of jnilo1/rtl8196e-gateway 1-Build-Environment/Dockerfile).
# Silabs toolchain dropped: not needed for userspace C, and silabs.com refuses CLI downloads since 2026-10-22.
# Build context = jnilo1 repo's 1-Build-Environment dir (needs 10-lexra-toolchain/). Result: mips-lexra-linux-musl-gcc.
FROM ubuntu:22.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y build-essential bison flex gawk bc help2man texinfo libtool-bin \
    libncurses5-dev unzip wget curl bzip2 lbzip2 xz-utils zlib1g-dev git python3 file rsync patch sudo ca-certificates \
    && rm -rf /var/lib/apt/lists/*
RUN useradd -m -s /bin/bash builder
USER builder
WORKDIR /home/builder
RUN cd /tmp && wget -q http://crosstool-ng.org/download/crosstool-ng/crosstool-ng-1.28.0.tar.bz2 && \
    tar xjf crosstool-ng-1.28.0.tar.bz2 && cd crosstool-ng-1.28.0 && \
    ./configure --prefix=$HOME/crosstool-ng >/dev/null && make -j$(nproc) >/dev/null && make install >/dev/null && \
    rm -rf /tmp/crosstool-ng*
ENV PATH="/home/builder/crosstool-ng/bin:${PATH}"
COPY --chown=builder:builder 10-lexra-toolchain/crosstool-ng.config /home/builder/toolchain.config
COPY --chown=builder:builder 10-lexra-toolchain/patches /home/builder/patches
RUN mkdir -p ~/.crosstool-ng/patches && cp -r /home/builder/patches/* ~/.crosstool-ng/patches/
RUN mkdir -p /tmp/toolchain-build && cd /tmp/toolchain-build && cp /home/builder/toolchain.config .config && \
    sed -i 's|^CT_PREFIX_DIR=.*|CT_PREFIX_DIR="/home/builder/x-tools/mips-lexra-linux-musl"|' .config && \
    (ct-ng build.$(nproc) || ct-ng build || ct-ng build) && \
    rm -rf /tmp/toolchain-build ~/.crosstool-ng/tarballs ~/.crosstool-ng/src
ENV PATH="/home/builder/x-tools/mips-lexra-linux-musl/bin:${PATH}"

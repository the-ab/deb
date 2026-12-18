FROM rust:1.96.0-slim-bookworm AS toolchain
RUN rustup target add armv7-unknown-linux-gnueabihf
FROM ubuntu:22.04
ENV DEBIAN_FRONTEND=noninteractive
RUN dpkg --add-architecture armhf && sed -i -E 's#^deb http#deb [arch=amd64] http#' /etc/apt/sources.list && \
 printf 'deb [arch=armhf] http://ports.ubuntu.com/ubuntu-ports jammy main universe\ndeb [arch=armhf] http://ports.ubuntu.com/ubuntu-ports jammy-updates main universe\ndeb [arch=armhf] http://ports.ubuntu.com/ubuntu-ports jammy-security main universe\n' > /etc/apt/sources.list.d/armhf.list && \
 apt-get -o Acquire::Retries=3 -o APT::Update::Error-Mode=any update && apt-get install -y --no-install-recommends git ca-certificates python3 curl gcc g++ make gcc-arm-linux-gnueabihf g++-arm-linux-gnueabihf libc6-dev:armhf pkg-config libfuse3-dev:armhf libssl-dev:armhf libzstd-dev:armhf libacl1-dev:armhf libsystemd-dev:armhf libcrypt-dev:armhf uuid-dev:armhf libclang-dev clang dpkg-dev xz-utils && rm -rf /var/lib/apt/lists/*
COPY --from=toolchain /usr/local/rustup/toolchains/ /opt/toolchains/
RUN ln -s /opt/toolchains/*-x86_64-unknown-linux-gnu /opt/rust
ENV PATH=/opt/rust/bin:$PATH CARGO_HOME=/work/cargo CC_armv7_unknown_linux_gnueabihf=arm-linux-gnueabihf-gcc CXX_armv7_unknown_linux_gnueabihf=arm-linux-gnueabihf-g++ CARGO_TARGET_ARMV7_UNKNOWN_LINUX_GNUEABIHF_LINKER=arm-linux-gnueabihf-gcc PKG_CONFIG_ALLOW_CROSS=1 PKG_CONFIG_LIBDIR_armv7_unknown_linux_gnueabihf=/usr/lib/arm-linux-gnueabihf/pkgconfig:/usr/share/pkgconfig OPENSSL_NO_VENDOR=1 ZSTD_SYS_USE_PKG_CONFIG=1
WORKDIR /work
RUN rustc -V && cargo -V && arm-linux-gnueabihf-gcc -dumpmachine

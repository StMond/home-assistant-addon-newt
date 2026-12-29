FROM ghcr.io/hassio-addons/base:22.0.0
ARG PANGOLIN_VERSION=0.25.0
RUN apk add --no-cache bash curl jq
RUN set -eu; \
    case "$(uname -m)" in x86_64) arch=amd64 ;; aarch64) arch=arm64 ;; *) exit 1 ;; esac; \
    curl -fsSL --retry 3 -o /usr/bin/pangolin "https://github.com/fosrl/cli/releases/download/${PANGOLIN_VERSION}/pangolin-cli_linux_${arch}"; \
    chmod 755 /usr/bin/pangolin; \
    /usr/bin/pangolin version
COPY run.sh /run.sh
COPY rootfs /
RUN chmod 755 /run.sh /etc/s6-overlay/s6-rc.d/pangolin/run

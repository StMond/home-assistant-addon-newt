# Copy the official CLI binary from the pinned Fossorial container image.
FROM ghcr.io/fosrl/cli:0.25 AS cli
# Locate the binary instead of assuming a path in the upstream image.
RUN set -eu; binary="$(command -v pangolin-cli)"; test -n "$binary"; cp "$binary" /pangolin-export; chmod 755 /pangolin-export

FROM ghcr.io/hassio-addons/base:22.0.1
RUN apk add --no-cache bash
COPY --from=cli /pangolin-export /usr/bin/pangolin
COPY run.sh /run.sh
COPY rootfs /
RUN chmod 755 /run.sh /etc/s6-overlay/s6-rc.d/pangolin/run && /usr/bin/pangolin version

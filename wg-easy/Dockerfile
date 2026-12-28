FROM ghcr.io/wg-easy/wg-easy:15.5.0@sha256:071f79a639e9361123a5e57733107320207b844ddbbd92dfa6962f541fe8aac8

RUN apk add --no-cache bash iproute2 nginx \
    && test -f /app/server/index.mjs \
    && rmdir /etc/wireguard \
    && ln -s /data/wireguard /etc/wireguard

COPY rootfs/ /
RUN chmod +x /run.sh && nginx -t
WORKDIR /app
ENTRYPOINT ["/usr/bin/dumb-init", "--"]
CMD ["/run.sh"]

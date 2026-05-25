FROM nvidia/cuda:12.8.1-runtime-ubuntu24.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
  && apt-get install -y --no-install-recommends \
    ca-certificates \
    iproute2 \
    libgtk-4-1 \
    libadwaita-1-0 \
    screen \
    socat \
    zenity \
  && rm -rf /var/lib/apt/lists/*

WORKDIR /opt/dit-bench

COPY bin/hash128 /opt/dit-bench/hash128
COPY bin/dit-bench-tls-client.sh /usr/local/bin/dit-bench-tls-client
COPY dit-bench /usr/local/bin/dit-bench
COPY entrypoint.sh /usr/local/bin/dit-bench-entrypoint

RUN chmod +x \
    /opt/dit-bench/hash128 \
    /usr/local/bin/dit-bench \
    /usr/local/bin/dit-bench-tls-client \
    /usr/local/bin/dit-bench-entrypoint \
  && mkdir -p /var/log/dit-bench

ENTRYPOINT ["/usr/local/bin/dit-bench-entrypoint"]

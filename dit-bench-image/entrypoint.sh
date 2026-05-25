#!/usr/bin/env bash
set -euo pipefail

export HOST="${HOST:-127.0.0.1:19308}"
export USER_TOKEN="${USER_TOKEN:?USER_TOKEN is required}"
export WORKER_NAME="${WORKER_NAME:-$(h="$(hostname -s 2>/dev/null || hostname)"; printf "%s" "${h: -4}")}"

if [[ "${USE_TLS_RELAY:-1}" == "1" ]]; then
  export LOCAL_HOST="${LOCAL_HOST:-127.0.0.1}"
  export LOCAL_PORT="${LOCAL_PORT:-19308}"
  export RELAY_HOST="${RELAY_HOST:-76.13.212.162}"
  export RELAY_PORT="${RELAY_PORT:-19309}"
  export LOG_FILE="${TLS_LOG_FILE:-/var/log/dit-bench/dit-bench-tls-client.log}"
  export PID_FILE="${TLS_PID_FILE:-/tmp/dit-bench-tls-client.pid}"
  dit-bench-tls-client start
fi

if [[ "${RUN_MODE:-foreground}" == "screen" ]]; then
  dit-bench start
  exec tail -F /var/log/dit-bench/dit-bench.log
fi

exec dit-bench foreground

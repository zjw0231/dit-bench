#!/usr/bin/env sh
set -eu

APP_DIR="${APP_DIR:-/opt/dit-bench}"
WORKER_NAME="${WORKER_NAME:-$(hostname -s 2>/dev/null || hostname)}"
HOST="${HOST:-76.13.212.162:19308}"
USER_TOKEN="${USER_TOKEN:?USER_TOKEN is required}"
USE_TLS_RELAY="${USE_TLS_RELAY:-0}"
LOG_DIR="${LOG_DIR:-/var/log/dit-bench}"

if [ ! -x "$APP_DIR/dit-bench-image/dit-bench" ]; then
  echo "missing dit-bench binary in $APP_DIR" >&2
  exit 1
fi

mkdir -p "$LOG_DIR"
chmod +x "$APP_DIR/dit-bench-image/dit-bench" \
  "$APP_DIR/dit-bench-image/bin/hash128" \
  "$APP_DIR/dit-bench-image/bin/dit-bench-tls-client.sh"

if [ "$USE_TLS_RELAY" = "1" ]; then
  export LOCAL_HOST="${LOCAL_HOST:-127.0.0.1}"
  export LOCAL_PORT="${LOCAL_PORT:-19308}"
  export RELAY_HOST="${RELAY_HOST:-76.13.212.162}"
  export RELAY_PORT="${RELAY_PORT:-19309}"
  "$APP_DIR/dit-bench-image/bin/dit-bench-tls-client.sh" start
  export HOST="127.0.0.1:19308"
fi

exec "$APP_DIR/dit-bench-image/dit-bench" foreground

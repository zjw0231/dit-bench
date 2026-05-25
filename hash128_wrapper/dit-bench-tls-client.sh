#!/usr/bin/env bash
set -euo pipefail

LOCAL_HOST="127.0.0.1"
LOCAL_PORT="19308"
RELAY_HOST="76.13.212.162"
RELAY_PORT="19309"
LOG_FILE="/root/hash128-logs/dit-bench-tls-client.log"
PID_FILE="/tmp/dit-bench-tls-client.pid"

mkdir -p "$(dirname "${LOG_FILE}")"

is_running() {
  [[ -f "${PID_FILE}" ]] && kill -0 "$(cat "${PID_FILE}")" 2>/dev/null
}

case "${1:-start}" in
  start)
    if is_running; then
      echo "dit-bench tls client already running: $(cat "${PID_FILE}")"
      exit 0
    fi
    nohup socat -d -d TCP-LISTEN:${LOCAL_PORT},fork,reuseaddr,keepalive,bind=${LOCAL_HOST} OPENSSL:${RELAY_HOST}:${RELAY_PORT},verify=0,keepalive >>"${LOG_FILE}" 2>&1 &
    echo $! > "${PID_FILE}"
    sleep 1
    if is_running; then
      echo "dit-bench tls client started: $(cat "${PID_FILE}")"
    else
      echo "dit-bench tls client failed" >&2
      tail -80 "${LOG_FILE}" >&2 || true
      exit 1
    fi
    ;;
  stop)
    if is_running; then
      kill "$(cat "${PID_FILE}")" 2>/dev/null || true
      sleep 1
    fi
    rm -f "${PID_FILE}"
    pkill -f "TCP-LISTEN:${LOCAL_PORT}.*OPENSSL:${RELAY_HOST}:${RELAY_PORT}" 2>/dev/null || true
    echo "dit-bench tls client stopped"
    ;;
  restart)
    "$0" stop
    "$0" start
    ;;
  status)
    if is_running; then
      echo "dit-bench tls client running: $(cat "${PID_FILE}")"
    else
      echo "dit-bench tls client stopped"
    fi
    if command -v ss >/dev/null 2>&1; then
      ss -lntp | grep ":${LOCAL_PORT}" || true
    fi
    tail -20 "${LOG_FILE}" 2>/dev/null || true
    ;;
  logs)
    touch "${LOG_FILE}"
    tail -f "${LOG_FILE}"
    ;;
  *)
    echo "usage: $0 {start|stop|restart|status|logs}" >&2
    exit 2
    ;;
esac

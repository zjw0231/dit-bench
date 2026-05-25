#!/usr/bin/env bash
set -euo pipefail

if [[ -x /root/dit-bench-tls-client.sh ]]; then
  /root/dit-bench-tls-client.sh start >/tmp/dit-bench-tls-client-autostart.log 2>&1 || true
fi

if command -v dit-bench >/dev/null 2>&1; then
  dit-bench start >/tmp/dit-bench-autostart.log 2>&1 || true
fi

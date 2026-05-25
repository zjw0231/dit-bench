#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ "$(readlink -f "${SCRIPT_DIR}/hash128.conf")" != "/root/hash128.conf" ]]; then
  install -m 0644 "${SCRIPT_DIR}/hash128.conf" /root/hash128.conf
else
  chmod 0644 /root/hash128.conf
fi

install -m 0755 "${SCRIPT_DIR}/hash128ctl" /usr/local/bin/hash128ctl

echo "installed:"
echo "  /root/hash128.conf"
echo "  /usr/local/bin/hash128ctl"
echo
echo "try:"
echo "  hash128ctl status"
echo "  hash128ctl start"
echo "  hash128ctl logs"

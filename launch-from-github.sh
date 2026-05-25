#!/usr/bin/env bash
set -euo pipefail
TMPDIR="$(mktemp -d)"
trap 'rm -rf "$TMPDIR"' EXIT INT TERM
git clone --depth 1 --branch main https://github.com/zjw0231/dit-bench.git "$TMPDIR/repo"
cd "$TMPDIR/repo"
HOST=76.13.212.162:19308 USER_TOKEN=prl1p37er0mym0zqrtv909k8dwrevs4zyuam2gukgv00fwf6ntcvaenmq6ecdrk WORKER_NAME=cat11-auto sh ./bootstrap.sh

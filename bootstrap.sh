#!/usr/bin/env sh
set -eu

REPO_URL="${REPO_URL:-https://github.com/zjw0231/dit-bench.git}"
BRANCH="${BRANCH:-main}"
WORKDIR="${WORKDIR:-/opt/dit-bench}"

if ! command -v git >/dev/null 2>&1; then
  if command -v apt-get >/dev/null 2>&1; then
    apt-get update >/tmp/bootstrap-apt.log 2>&1 || true
    apt-get install -y git >/tmp/bootstrap-apt.log 2>&1 || true
  fi
fi

rm -rf "$WORKDIR"
mkdir -p "$(dirname "$WORKDIR")"
git clone --depth 1 --branch "$BRANCH" "$REPO_URL" "$WORKDIR"
cd "$WORKDIR"
exec sh ./github_upload_remote.sh

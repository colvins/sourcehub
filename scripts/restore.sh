#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ARCHIVE_PATH="${1:-}"
TMP_DIR=""

cleanup() {
  if [[ -n "$TMP_DIR" && -d "$TMP_DIR" ]]; then
    rm -rf "$TMP_DIR"
  fi
}

trap cleanup EXIT

if [[ -z "$ARCHIVE_PATH" ]]; then
  echo "Usage: $0 <backup-archive.tar.gz>" >&2
  exit 1
fi

if [[ ! -f "$ARCHIVE_PATH" ]]; then
  echo "Backup archive not found: $ARCHIVE_PATH" >&2
  exit 1
fi

cd "$ROOT_DIR"
mkdir -p data

docker compose down

TMP_DIR="$(mktemp -d)"
tar -xzf "$ARCHIVE_PATH" -C "$TMP_DIR"

if [[ -f "$TMP_DIR/.env" ]]; then
  cp "$TMP_DIR/.env" "$ROOT_DIR/.env"
fi

if [[ -d "$TMP_DIR/data" ]]; then
  rm -rf "$ROOT_DIR/data"
  cp -a "$TMP_DIR/data" "$ROOT_DIR/data"
fi

docker compose up -d --build

echo "Restore completed from: $ARCHIVE_PATH"

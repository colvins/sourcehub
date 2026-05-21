#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="$ROOT_DIR/backups"
ARCHIVE_PATH="$BACKUP_DIR/sourcehub-backup-$TIMESTAMP.tar.gz"

cd "$ROOT_DIR"
mkdir -p "$BACKUP_DIR" data

tar -czf "$ARCHIVE_PATH" \
  --exclude='./backups/*.tar.gz' \
  ./.env \
  ./docker-compose.yml \
  ./data

echo "Backup created: $ARCHIVE_PATH"

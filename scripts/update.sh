#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

cd "$ROOT_DIR"

if [[ ! -f .env ]]; then
  cp .env.example .env
  echo "Created .env from .env.example"
fi

current_branch="$(git rev-parse --abbrev-ref HEAD 2>/dev/null || true)"

if [[ -n "$current_branch" ]] && git rev-parse --verify "origin/$current_branch" >/dev/null 2>&1; then
  git pull --ff-only origin "$current_branch"
else
  echo "No tracked remote branch found, skipping git pull."
fi

docker compose up -d --build

echo "SourceHub updated."

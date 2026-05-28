#!/usr/bin/env bash
set -euo pipefail

# Build a Hive-style mount of Pi session .jsonl files for DataFusion/flite-cli.
# DataFusion's CREATE EXTERNAL TABLE reads directories recursively only through
# partition directories, and directory JSON scans look for *.json by default. This
# creates partition directories plus .json symlinks to the original .jsonl files.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="${PI_SESSIONS_DIR:-$HOME/.pi/agent/sessions}"
DEST="${PI_FLITE_SESSIONS_MOUNT:-$ROOT/.flite/pi_sessions}"

if [[ ! -d "$SRC" ]]; then
  echo "Pi sessions directory not found: $SRC" >&2
  exit 1
fi

rm -rf "$DEST"
mkdir -p "$DEST"

count=0
while IFS= read -r -d '' file; do
  path_key="$(basename "$(dirname "$file")")"
  session_file="$(basename "$file" .jsonl)"
  json_outdir="$DEST/json/path=$path_key/session_file=$session_file"
  raw_outdir="$DEST/raw/path=$path_key/session_file=$session_file"
  mkdir -p "$json_outdir" "$raw_outdir"
  # JSON table: DataFusion scans *.json in directories for STORED AS JSON.
  ln -sf "$file" "$json_outdir/events.json"
  # Raw-lines table: scan the same JSONL as single-column CSV to preserve raw JSON.
  ln -sf "$file" "$raw_outdir/events.csv"
  count=$((count + 1))
done < <(find "$SRC" -mindepth 2 -maxdepth 2 -type f -name '*.jsonl' -print0 | sort -z)

echo "Mounted $count Pi session files under $DEST"

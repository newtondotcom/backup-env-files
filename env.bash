#!/usr/bin/env bash

set -e

REPO_ROOT=${REPO_ROOT:-.}

### CONFIG ###
MAX_DEPTH=5
TIMESTAMP=$(date +"%Y-%m-%d_%H-%M-%S")
BACKUP_DIR="backup-env-$TIMESTAMP"
ARCHIVE_NAME="$BACKUP_DIR.tar.gz"

### SAUVEGARDE ###
mkdir -p "$BACKUP_DIR"

find "$REPO_ROOT" -maxdepth "$MAX_DEPTH" -type f -name ".env*" -print0 | while IFS= read -r -d '' file; do
  # Normalize paths to handle both relative and absolute REPO_ROOT
  repo_abs=$(cd "$REPO_ROOT" && pwd)
  file_abs=$(cd "$(dirname "$file")" && pwd)/$(basename "$file")
  # Get relative path from REPO_ROOT (remove leading slash if present)
  rel_path="${file_abs#$repo_abs/}"
  # Handle edge case where file is at REPO_ROOT itself
  if [ "$rel_path" = "$file_abs" ]; then
    rel_path=$(basename "$file")
  fi
  # Create directory structure in backup directory
  target_dir="$BACKUP_DIR/$(dirname "$rel_path")"
  mkdir -p "$target_dir"
  # Copy file preserving directory structure
  cp "$file" "$BACKUP_DIR/$rel_path"
done

### ARCHIVE ###
tar -czf "$ARCHIVE_NAME" "$BACKUP_DIR"
rm -rf "$BACKUP_DIR"

echo "✅ Archive created: $ARCHIVE_NAME"

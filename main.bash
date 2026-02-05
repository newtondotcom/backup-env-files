#!/usr/bin/env bash

set -e

REPO_ROOT=${REPO_ROOT:-.}

### CONFIG ###
MAX_DEPTH=3
TIMESTAMP=$(date +"%Y-%m-%d_%H-%M-%S")
BACKUP_DIR="backup-env-$TIMESTAMP"
ARCHIVE_NAME="$BACKUP_DIR.tar.gz"

### VÉRIFICATION GIT ###
declare -a GIT_REPOS=()

if [ -d "$REPO_ROOT/.git" ]; then
  GIT_REPOS+=("$REPO_ROOT")
fi

while IFS= read -r -d '' repo; do
  GIT_REPOS+=("$repo")
done < <(find "$REPO_ROOT" -maxdepth 2 -type d -name ".git" -print0 | xargs -0 -n1 dirname -z)

if [ "${#GIT_REPOS[@]}" -eq 0 ]; then
  echo "ℹ️  No Git repositories found under $REPO_ROOT — skipping Git checks"
else
  for repo in "${GIT_REPOS[@]}"; do
    echo "🔍 Git repository detected: $repo"

    if git -C "$repo" rev-parse --abbrev-ref --symbolic-full-name @{u} >/dev/null 2>&1; then
      UNPUSHED_COMMITS=$(git -C "$repo" rev-list --count @{u}..HEAD)

      if [ "$UNPUSHED_COMMITS" -gt 0 ]; then
        echo "❌ $UNPUSHED_COMMITS commit(s) not pushed to remote in $repo."
        echo "➡️  Please push your commits before running this script."
        exit 1
      else
        echo "✅ No unpushed commits in $repo"
      fi
    else
      echo "⚠️  No upstream branch configured for $repo — skipping push check"
    fi
  done
fi

### SAUVEGARDE ###
mkdir -p "$BACKUP_DIR"

find "$REPO_ROOT" -maxdepth "$MAX_DEPTH" -type f -name ".env*" -print0 | while IFS= read -r -d '' file; do
  cp --parents "$file" "$BACKUP_DIR"
done

### ARCHIVE ###
tar -czf "$ARCHIVE_NAME" "$BACKUP_DIR"
rm -rf "$BACKUP_DIR"

echo "✅ Archive created: $ARCHIVE_NAME"

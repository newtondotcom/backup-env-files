#!/usr/bin/env bash

set -e

REPO_ROOT=${REPO_ROOT:-.}

### CONFIG ###
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TIMESTAMP=$(date +"%Y-%m-%d_%H-%M-%S")
LOG_FILE="$SCRIPT_DIR/git-check-$TIMESTAMP.log"

### VÉRIFICATION ###
repo_abs=$(cd "$REPO_ROOT" && pwd)
TEMP_ISSUES=$(mktemp)
has_issues=0

# Créer le fichier de log dès le début
touch "$LOG_FILE"

echo "🔍 Vérification des repos Git à la racine de: $repo_abs" | tee "$LOG_FILE"
echo "📝 Fichier de log: $LOG_FILE" | tee -a "$LOG_FILE"
echo "" | tee -a "$LOG_FILE"

# Trouver tous les répertoires .git dans les sous-répertoires directs de REPO_ROOT
while IFS= read -r git_dir; do
  repo_dir=$(dirname "$git_dir")
  repo_name=$(basename "$repo_dir")
  
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" | tee -a "$LOG_FILE"
  echo "📦 Repo: $repo_name" | tee -a "$LOG_FILE"
  echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━" | tee -a "$LOG_FILE"
  
  cd "$repo_dir"
  
  # Vérifier si c'est un repo git valide
  if ! git rev-parse --git-dir > /dev/null 2>&1; then
    echo "⚠️  Ce n'est pas un repo Git valide" | tee -a "$LOG_FILE"
    echo "1" >> "$TEMP_ISSUES"
    continue
  fi
  
  # Vérifier s'il y a un remote origin
  if ! git remote get-url origin > /dev/null 2>&1; then
    echo "⚠️  Pas de remote 'origin' configuré" | tee -a "$LOG_FILE"
    echo "1" >> "$TEMP_ISSUES"
    continue
  fi
  
  # Récupérer les dernières informations du remote
  git fetch origin --quiet 2>&1 | tee -a "$LOG_FILE" || true
  
  # Obtenir la branche actuelle
  current_branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "unknown")
  echo "📍 Branche actuelle: $current_branch" | tee -a "$LOG_FILE"
  
  # Vérifier s'il y a une branche distante correspondante
  if git rev-parse --verify "origin/$current_branch" > /dev/null 2>&1; then
    # Compter les commits en avance (ahead)
    ahead=$(git rev-list --count "origin/$current_branch..HEAD" 2>/dev/null || echo "0")
    
    if [ "$ahead" -gt 0 ]; then
      echo "❌ $ahead commit(s) local(aux) non poussé(s) sur origin/$current_branch" | tee -a "$LOG_FILE"
      echo "   Commits en avance:" | tee -a "$LOG_FILE"
      git log --oneline "origin/$current_branch..HEAD" 2>/dev/null | sed 's/^/   - /' | tee -a "$LOG_FILE"
      echo "1" >> "$TEMP_ISSUES"
    else
      echo "✅ Aucun commit en avance" | tee -a "$LOG_FILE"
    fi
  else
    echo "⚠️  Pas de branche distante 'origin/$current_branch'" | tee -a "$LOG_FILE"
    echo "1" >> "$TEMP_ISSUES"
  fi
  
  # Vérifier s'il y a des modifications non commitées
  if ! git diff-index --quiet HEAD -- 2>/dev/null; then
    echo "⚠️  Modifications non commitées détectées" | tee -a "$LOG_FILE"
    echo "1" >> "$TEMP_ISSUES"
  fi
  
  # Vérifier s'il y a des fichiers stagés mais non commités
  if ! git diff-index --quiet --cached HEAD -- 2>/dev/null; then
    echo "⚠️  Fichiers stagés mais non commités" | tee -a "$LOG_FILE"
    echo "1" >> "$TEMP_ISSUES"
  fi
  
  echo "" | tee -a "$LOG_FILE"
done < <(find "$REPO_ROOT" -maxdepth 2 -type d -name ".git")

# Vérifier s'il y a eu des problèmes
if [ -f "$TEMP_ISSUES" ] && [ -s "$TEMP_ISSUES" ]; then
  has_issues=1
fi
rm -f "$TEMP_ISSUES"

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
if [ $has_issues -eq 0 ]; then
  echo "✅ Tous les repos sont à jour avec leurs versions distantes"
  exit 0
else
  echo "❌ Certains repos ont des problèmes (voir le log: $LOG_FILE)"
  exit 1
fi

#!/usr/bin/env bash
#
# Push plugin updates to the GitHub marketplace.
# In Cowork, run /plugin marketplace update + /reload-plugins to pick up changes.
#
# Usage:
#   ./bin/deploy.sh                       # commit message defaults to "iterate"
#   ./bin/deploy.sh "update covenant logic"

set -euo pipefail

cd "$(git rev-parse --show-toplevel 2>/dev/null || dirname "$(cd "$(dirname "$0")" && pwd)")"

MSG="${1:-iterate}"

if [[ -z "$(git status --porcelain 2>/dev/null)" ]]; then
  echo "No changes to commit. Nothing to deploy."
  exit 0
fi

git add -A
git commit -m "$MSG"
git push

echo ""
echo "✓ Pushed to GitHub."
echo ""
echo "Next steps in Cowork:"
echo "  /plugin marketplace update"
echo "  /reload-plugins"
echo ""
echo "Or start a fresh Cowork session to pick up the new version automatically."

#!/usr/bin/env bash
# Switches the active gh CLI account to b-limitless (the account that owns
# this private repo), commits any pending changes, pushes to origin, then
# switches the active gh account back to whatever it was before this script
# ran (e.g. a work profile like bharatshah-ui), so Cursor/gh don't stay
# pinned to b-limitless afterward.
#
# Usage:
#   ./push-notes.sh                 -> commits with a default timestamped message if needed, then pushes
#   ./push-notes.sh "your message"  -> commits with your message if needed, then pushes

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

GH_ACCOUNT="b-limitless"
COMMIT_MESSAGE="${1:-"notes update $(date '+%Y-%m-%d %H:%M')"}"

# Whichever account is active before we switch (e.g. a work profile) is what
# we restore at the end, so this never has to be hardcoded or kept in sync.
PREVIOUS_ACCOUNT="$(gh auth status --hostname github.com 2>&1 | awk '
  /Logged in to .* account/ { for (i = 1; i <= NF; i++) if ($i == "account") acct = $(i + 1) }
  /Active account: true/ { print acct; exit }
')"

restore_previous_account() {
  if [[ -n "${PREVIOUS_ACCOUNT}" && "${PREVIOUS_ACCOUNT}" != "${GH_ACCOUNT}" ]]; then
    echo "==> Restoring gh account to ${PREVIOUS_ACCOUNT}"
    gh auth switch --hostname github.com --user "${PREVIOUS_ACCOUNT}"
  fi
}
trap restore_previous_account EXIT

echo "==> Switching gh account to ${GH_ACCOUNT}"
gh auth switch --hostname github.com --user "${GH_ACCOUNT}"

if [[ -n "$(git status --porcelain)" ]]; then
  echo "==> Uncommitted changes found, committing with message: ${COMMIT_MESSAGE}"
  git add .
  git commit -m "${COMMIT_MESSAGE}"
else
  echo "==> No uncommitted changes, skipping commit"
fi

CURRENT_BRANCH="$(git rev-parse --abbrev-ref HEAD)"
echo "==> Pushing ${CURRENT_BRANCH} to origin"
git push origin "${CURRENT_BRANCH}"

echo "==> Done"

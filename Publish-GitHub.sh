#!/bin/sh
set -eu
cd "$(dirname "$0")"
test -f .git/HEAD
command -v git >/dev/null
command -v gh >/dev/null
printf '%s' 'Create a new private repo named dvor17 and push main? [y/N] '
read -r answer
case "$answer" in y|Y) ;; *) exit 0 ;; esac
gh auth status --hostname github.com || gh auth login --web --hostname github.com --git-protocol https
gh repo create dvor17 --private --source=. --remote=origin --push
if test -e ../Dvor17-v2-Windows-x64.zip && test -e ../Dvor17-v2-Linux-x64.zip; then
 gh release create v2.0.0 ../Dvor17-v2-Windows-x64.zip ../Dvor17-v2-Linux-x64.zip --title "Dvor 17 v2.0" --notes "Windows and Linux x64. Server included."
fi

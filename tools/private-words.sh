#!/bin/sh
# Fails if a word from your private list is in this repository: names of employers,
# clients or people, addresses, project names. The list itself is never in the repository
# and never printed. It holds one word or phrase per line, and comes from
#   - the environment variable PRIVATE_WORDS (on GitHub, a secret of that name), or
#   - the file ~/.config/private-words.
# To check before each push on your computer:
#   ln -s ../../tools/private-words.sh .git/hooks/pre-push
set -eu
cd "$(git rev-parse --show-toplevel)"
list=$(mktemp) && trap 'rm -f "$list"' EXIT
if [ -n "${PRIVATE_WORDS:-}" ]; then printf '%s\n' "$PRIVATE_WORDS" > "$list.raw"
elif [ -f "$HOME/.config/private-words" ]; then cat "$HOME/.config/private-words" > "$list.raw"
else echo "No private words are listed, so nothing was checked."; exit 0; fi
# An empty line would match everything.
tr -d '\r' < "$list.raw" | grep -v '^[[:space:]]*$' > "$list" || true; rm -f "$list.raw"
[ -s "$list" ] || { echo "The list of private words is empty, so nothing was checked."; exit 0; }
bad=0
# Every version of every text, since an old one is as public as the newest.
for c in $(git rev-list --all); do
  if git grep -aiIlF -f "$list" "$c" -- 2>/dev/null; then bad=1; fi
  if git log -1 --format='%an %ae%n%cn %ce%n%B' "$c" | grep -aiqF -f "$list"; then echo "$c: its message or author"; bad=1; fi
  if git ls-tree -r --name-only "$c" | grep -aiqF -f "$list"; then echo "$c: a file name"; bad=1; fi
done | sort -u > "$list.found"
if [ -s "$list.found" ]; then
  echo "Private words were found in (commit:file):"; cat "$list.found"; rm -f "$list.found"; exit 1
fi
rm -f "$list.found"; echo "No private words were found."

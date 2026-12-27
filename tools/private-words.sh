#!/bin/sh
# Fails if something private is in this repository, in any version of any file, in a file
# name, or in the message or author of a commit. Two things count as private:
#
# 1. Every email address, except those reserved for examples (RFC 2606), those that take
#    no mail (`noreply`), and those listed in tools/allowed-emails.
# 2. A word from your private list: names of employers, clients or people, addresses,
#    project names. The list itself is never in the repository and never printed. It holds
#    one word or phrase per line, capital letters do not matter, and it comes from
#      - the environment variable PRIVATE_WORDS (on GitHub, a secret of that name), or
#      - the file ~/.config/private-words.
#
# Only the places are printed, since the logs of a public repository are public too.
# To check before each push on your computer:
#   ln -s ../../tools/private-words.sh .git/hooks/pre-push
set -eu
cd "$(git rev-parse --show-toplevel)"
t=$(mktemp -d) && trap 'rm -rf "$t"' EXIT
: > "$t/found"; : > "$t/words"

if [ -n "${PRIVATE_WORDS:-}" ]; then printf '%s\n' "$PRIVATE_WORDS" > "$t/raw"
elif [ -f "$HOME/.config/private-words" ]; then cat "$HOME/.config/private-words" > "$t/raw"
else : > "$t/raw"; fi
# An empty line would match everything.
tr -d '\r' < "$t/raw" | grep -v '^[[:space:]]*$' > "$t/words" || true

email='[[:alnum:]._%+-]+@([[:alnum:]-]+\.)+[[:alpha:]]{2,}'
{ grep -v '^[[:space:]]*\(#.*\)\{0,1\}$' tools/allowed-emails 2>/dev/null || true; } | tr -d '\r' | tr '[:upper:]' '[:lower:]' > "$t/allowed"
# Reads lines that end in `:<address>` and prints the part before it, unless the address is fine.
places() {
  awk -v allowed="$t/allowed" '
    BEGIN { while ((getline line < allowed) > 0) ok[line] = 1 }
    {
      a = $0; sub(/.*:/, "", a); a = tolower(a)
      if (a in ok) next
      if (a ~ /[@.]example\.(com|net|org)$/ || a ~ /\.(example|test|invalid|localhost)$/) next
      if (a ~ /^noreply@/ || a ~ /@users\.noreply\.github\.com$/) next
      print substr($0, 1, length($0) - length(a) - 1) ": an email address"
    }'
}

# Every version of every text, since an old one is as public as the newest.
for c in $(git rev-list --all); do
  git log -1 --format='%an %ae%n%cn %ce%n%B' "$c" > "$t/message"
  git ls-tree -r --name-only "$c" > "$t/names"
  { git grep -aInoE "$email" "$c" -- 2>/dev/null || true; } | places
  { grep -aoE "$email" "$t/message" || true; } | sed "s/^/$c, its message or author:/" | places
  { grep -aoE "$email" "$t/names" || true; } | sed "s/^/$c, a file name:/" | places
  [ -s "$t/words" ] || continue
  git grep -aiIlF -f "$t/words" "$c" -- 2>/dev/null | sed 's/$/: a private word/' || true
  if grep -aiqF -f "$t/words" "$t/message"; then echo "$c, its message or author: a private word"; fi
  if grep -aiqF -f "$t/words" "$t/names"; then echo "$c, a file name: a private word"; fi
done | sort -u > "$t/found"

[ -s "$t/words" ] || echo "No private words are listed, so only email addresses were checked."
if [ -s "$t/found" ]; then
  echo "Found (commit:file:line):"; cat "$t/found"
  echo "A made-up address belongs in tools/allowed-emails, or use one that ends in example.com."
  exit 1
fi
echo "Nothing private was found."

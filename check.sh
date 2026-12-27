#!/bin/bash
# Starts this Scriptorium in a throwaway folder and checks the limits of the five agents.
#   ./check.sh [<path of the ord program>]
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); ord=${1:-ord}
t=$(mktemp -d); trap 'chmod -R u+w "$t"; rm -rf "$t"' EXIT
export ORDINATIO_DATA="$t/data"
bad() { echo "FAILED: $*"; exit 1; }
"$ord" init "$t/s" --config "$here" --as user:laurierloi --machine check >/dev/null
"$ord" apply >/dev/null; "$ord" sync >/dev/null
"$ord" new spec "Search" --domain team >/dev/null; "$ord" sync >/dev/null
spec=$(cd "$t/s/files" && find team -name '*search*.md'); [ -n "$spec" ] || bad "no spec was made"
sed -i 's/^## Requirements/&\n\nFind documents by their words./' "$t/s/files/$spec"; "$ord" sync >/dev/null
rule=rules/architecture-invariants.md
for k in requirement story; do
  "$ord" new "$k" "Try $k" --domain team >/dev/null || bad "there is no template for a $k"
done
"$ord" sync >/dev/null
for f in specs/design-specification requirements/try-requirement stories/try-story; do
  [ -f "$t/s/files/team/project/ordinatio/$f.md" ] || bad "$f is missing"
done
for a in specifier builder verifier auditor steward; do
  "$ord" mount "ord-$a" "$t/$a" --as "agent:$a" >/dev/null
  [ -f "$t/$a/$rule" ] || bad "$a does not get the rules"
  f="$t/$a/${spec#team/}"; [ -f "$f" ] || bad "$a does not get the specification"
  if [ "$a" = builder ]; then grep -q "Builders do not edit" "$t/$a/$rule" || bad "builder misses its rule"
  elif grep -q "Builders do not edit" "$t/$a/$rule"; then bad "$a sees the builder's rule"; fi
done
for a in specifier builder verifier auditor steward; do
  mkdir -p "$t/$a/inbox/proposals"; f="$t/$a/inbox/proposals/idea-of-$a.md"
  printf '# Idea\n\n## Proposal\n\n## Reason\n\n## Sources\n' > "$f"
  "$ord" push "$t/$a" > "$t/out" 2>&1 || bad "$a cannot make a proposal: $(cat "$t/out")"
  [ -f "$f" ] || bad "the proposal vanished from the folder of $a"
done
edit() { chmod u+w "$2"; printf '\n%s was here.\n' "$1" >> "$2"; "$ord" push "$t/$1" > "$t/out" 2>&1; }
refused() { grep -qi "$2" "$t/out" || bad "$1 was refused for another reason: $(cat "$t/out")"; }
if edit builder "$t/builder/${spec#team/}"; then bad "the builder changed a specification"; fi
refused "the specification" "read-only for you"
edit specifier "$t/specifier/${spec#team/}" || bad "the specifier cannot edit a specification"
if edit specifier "$t/specifier/$rule"; then bad "the specifier changed a rule"; fi
refused "the rule" "read-only for you"
"$ord" sync >/dev/null
grep -q "specifier was here" "$t/s/files/$spec" || bad "the specifier's edit is missing"
if grep -rq "builder was here" "$t/s/files"; then bad "the builder's edit got through"; fi
# The agents run in the cloud, so whatever has to stay local never reaches them.
if grep -q "model_policy_floor: local_only" "$here/identities/iam.yaml"; then bad "an agent claims to run locally"; fi
mkdir -p "$t/s/files/team/refs"; echo "outside text" > "$t/s/files/team/refs/outside.md"
printf -- '---\nmodel_policy: local_only\n---\nlocal text\n' > "$t/s/files/team/project/ordinatio/specs/local.md"
"$ord" sync >/dev/null
grep -q "model_policy: local_only" "$t/s/files/team/refs/outside.md" || bad "refs/ is open to cloud models"
grep -q "model_policy: approved_cloud" "$t/s/files/$spec" || bad "a specification is closed to cloud models"
for a in specifier builder verifier auditor steward; do
  "$ord" push "$t/$a" >/dev/null 2>&1 || true
  if grep -rqE "outside text|local text" "$t/$a"; then bad "$a sees a document that must stay local"; fi
done
mkdir -p "$t/builder/session"; echo "trying a new index" > "$t/builder/session/idea.md"
"$ord" push "$t/builder" >/dev/null 2>&1 || true; "$ord" sync >/dev/null
grep -rq "trying a new index" "$t/s/files" || bad "the builder cannot keep notes"
"$ord" push "$t/verifier" >/dev/null 2>&1 || true
if grep -rq "trying a new index" "$t/verifier"; then bad "the verifier sees the builder's notes"; fi
echo "All five agents start, and their limits hold."

#!/bin/bash
# Starts this Scriptorium in a throwaway folder and checks the limits of the agents.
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
"$ord" mount ord-work "$t/worker" --as agent:worker >/dev/null
"$ord" mount ord-review "$t/reviewer" --as agent:reviewer >/dev/null
for a in worker reviewer; do
  for f in "$rule" rules/accepting-changes.md "${spec#team/}" skills/working-in-scriptorium/SKILL.md skills/writing-skills/SKILL.md; do
    [ -f "$t/$a/$f" ] || bad "$a does not get $f"
  done
  # The link that Claude Code needs to find the skills must not end up in the instance.
  mkdir "$t/$a/.claude"; ln -s ../skills "$t/$a/.claude/skills"
done
grep -q "Reviewers name" "$t/reviewer/$rule" || bad "the reviewer misses its rule"
if grep -q "Reviewers name" "$t/worker/$rule"; then bad "the worker sees the reviewer's rule"; fi
for a in worker reviewer; do
  (cd "$t/$a" && "$ord" new proposal "Idea of $a" >/dev/null) || bad "$a cannot start a proposal"
  f="$t/$a/inbox/proposals/idea-of-$a.md"
  "$ord" push "$t/$a" > "$t/out" 2>&1 || bad "$a cannot make a proposal: $(cat "$t/out")"
  [ -f "$f" ] || bad "the proposal vanished from the folder of $a"
done
edit() { chmod u+w "$2"; printf '\n%s was here.\n' "$1" >> "$2"; "$ord" push "$t/$1" > "$t/out" 2>&1; }
for a in worker reviewer; do
  for f in "$rule" skills/writing-skills/SKILL.md; do
    if edit "$a" "$t/$a/$f"; then bad "$a changed $f"; fi
    grep -qi "read-only for you" "$t/out" || bad "$f was refused for another reason: $(cat "$t/out")"
    rm -f "$t/$a/$f"; "$ord" push "$t/$a" >/dev/null 2>&1 || true
  done
  if (cd "$t/$a" && "$ord" promote "$(sed -n 's/^uri: //p' "inbox/proposals/idea-of-$a.md")" --to canonical --type rule --path rules/idea.md --attest-trust) >/dev/null 2>&1; then
    bad "$a accepted its own proposal"; fi
done
# Specifications are for reading. The worker changes stories, the reviewer only its own kinds of documents.
story=project/ordinatio/stories/try-story.md
if edit worker "$t/worker/${spec#team/}"; then bad "the worker changed a specification"; fi
rm -f "$t/worker/${spec#team/}"; "$ord" push "$t/worker" >/dev/null 2>&1 || true
edit worker "$t/worker/$story" || bad "the worker cannot edit a story: $(cat "$t/out")"
"$ord" sync >/dev/null
grep -q "worker was here" "$t/s/files/team/$story" || bad "the worker's edit is missing"
if edit reviewer "$t/reviewer/$story"; then bad "the reviewer changed a story"; fi
rm -f "$t/reviewer/$story"; "$ord" push "$t/reviewer" >/dev/null 2>&1 || true
mkdir -p "$t/reviewer/project/ordinatio/audits"; echo "All points hold." > "$t/reviewer/project/ordinatio/audits/try.md"
"$ord" push "$t/reviewer" > "$t/out" 2>&1 || bad "the reviewer cannot store an audit: $(cat "$t/out")"
# A person sees the text first, and then accepts exactly that.
idea=$(sed -n 's/^uri: //p' "$t/worker/inbox/proposals/idea-of-worker.md")
"$ord" sync >/dev/null
accept=(promote "$idea" --to canonical --type rule --path rules/idea.md --attest-trust)
"$ord" "${accept[@]}" > "$t/out" 2>&1 || true
if [ -e "$t/s/files/team/rules/idea.md" ]; then bad "a rule was accepted before anyone saw its text"; fi
v=$(grep -oE -- '--version [^ `]+' "$t/out" | tail -1 | cut -d' ' -f2); [ -n "$v" ] || bad "no version is named: $(cat "$t/out")"
if (cd "$t/worker" && "$ord" "${accept[@]}" --version "$v") >/dev/null 2>&1; then bad "the worker accepted a rule"; fi
"$ord" "${accept[@]}" --version "$v" > "$t/out" 2>&1 || bad "the rule cannot be accepted: $(cat "$t/out")"
"$ord" sync >/dev/null
[ -f "$t/s/files/team/rules/idea.md" ] || bad "the accepted rule is missing: $(cat "$t/out")"
# An agent can ask for it instead, and the person approves exactly what was shown.
idea=$(sed -n 's/^uri: //p' "$t/reviewer/inbox/proposals/idea-of-reviewer.md")
(cd "$t/reviewer" && "$ord" request "Everyone needs this" -- promote "$idea" --to canonical --type rule --path rules/asked.md) > "$t/out" 2>&1 \
  || bad "the reviewer cannot ask: $(cat "$t/out")"
r=$(grep -oE 'ord approve scr://[^ ]+' "$t/out" | cut -d' ' -f3); [ -n "$r" ] || bad "no request is named: $(cat "$t/out")"
"$ord" approve "$r" --cloud > "$t/out" 2>&1 || bad "the request cannot be read: $(cat "$t/out")"
v=$(grep -oE "ord approve $r --version [^ ]+" "$t/out" | cut -d' ' -f5); [ -n "$v" ] || bad "the request names no version: $(cat "$t/out")"
# Neither with what the person was shown, nor with what the reviewer itself is shown.
own=$( (cd "$t/reviewer" && "$ord" approve "$r") 2>&1 | grep -oE "ord approve $r --version [^ ]+" | cut -d' ' -f5 || true)
for w in "$v" ${own:+"$own"}; do
  if (cd "$t/reviewer" && "$ord" approve "$r" --version "$w") >/dev/null 2>&1; then bad "the reviewer approved its own request"; fi
done
"$ord" approve "$r" --cloud --version "$v" --note "They wrote: yes" > "$t/out" 2>&1 || bad "the request cannot be approved: $(cat "$t/out")"
[ -f "$t/s/files/team/rules/asked.md" ] || bad "the approved rule is missing: $(cat "$t/out")"
(cd "$t/reviewer" && "$ord" log "$r") > "$t/out" 2>&1 || bad "the reviewer cannot see the decision: $(cat "$t/out")"
grep -q "They wrote: yes" "$t/out" || bad "the decision has no note: $(cat "$t/out")"
# The same for a rule that was deleted. The reviewer cannot bring it back itself.
rm "$t/s/files/team/rules/asked.md"; "$ord" sync >/dev/null
if (cd "$t/reviewer" && "$ord" restore team/rules/asked.md) >/dev/null 2>&1; then bad "the reviewer brought back a rule"; fi
(cd "$t/reviewer" && "$ord" request "It is still needed" -- restore team/rules/asked.md) > "$t/out" 2>&1 || bad "the reviewer cannot ask for a deleted rule: $(cat "$t/out")"
r=$(grep -oE 'ord approve scr://[^ ]+' "$t/out" | cut -d' ' -f3); [ -n "$r" ] || bad "no request is named: $(cat "$t/out")"
"$ord" approve "$r" --cloud > "$t/out" 2>&1 || bad "the request cannot be read: $(cat "$t/out")"
v=$(grep -oE "ord approve $r --version [^ ]+" "$t/out" | cut -d' ' -f5); [ -n "$v" ] || bad "the request names no version: $(cat "$t/out")"
"$ord" approve "$r" --cloud --version "$v" > "$t/out" 2>&1 || bad "the request cannot be approved: $(cat "$t/out")"
[ -f "$t/s/files/team/rules/asked.md" ] || bad "the rule did not come back: $(cat "$t/out")"
if grep -rq "was here" "$t/s/files/team/rules" "$t/s/files/team/skills"; then bad "an edit of a rule or skill got through"; fi
if [ -e "$t/s/files/team/.claude" ]; then bad "the link to the skills was stored"; fi
# The agents run in the cloud, so whatever has to stay local never reaches them.
if grep -q "model_policy_floor: local_only" "$here/identities/iam.yaml"; then bad "an agent claims to run locally"; fi
mkdir -p "$t/s/files/team/refs"; echo "outside text" > "$t/s/files/team/refs/outside.md"
printf -- '---\nmodel_policy: local_only\n---\nlocal text\n' > "$t/s/files/team/project/ordinatio/specs/local.md"
"$ord" sync >/dev/null
grep -q "model_policy: local_only" "$t/s/files/team/refs/outside.md" || bad "refs/ is open to cloud models"
grep -q "model_policy: approved_cloud" "$t/s/files/$spec" || bad "a specification is closed to cloud models"
for a in worker reviewer; do
  "$ord" push "$t/$a" >/dev/null 2>&1 || true
  if grep -rqE "outside text|local text" "$t/$a"; then bad "$a sees a document that must stay local"; fi
done
mkdir -p "$t/worker/session"; echo "trying a new index" > "$t/worker/session/idea.md"
"$ord" push "$t/worker" >/dev/null 2>&1 || true; "$ord" sync >/dev/null
grep -rq "trying a new index" "$t/s/files" || bad "the worker cannot keep notes"
"$ord" push "$t/reviewer" >/dev/null 2>&1 || true
if grep -rq "trying a new index" "$t/reviewer"; then bad "the reviewer sees the worker's notes"; fi
# The dreamer gets its task and no private text, and stores only dreams.
mkdir -p "$t/s/files/team/private"; echo "a private thought" > "$t/s/files/team/private/thought.md"
cat > "$t/one" <<'X'
#!/bin/sh
case "$2" in *"with the template"*) ;; *) exit 3 ;; esac
if grep -rq "a private thought" .; then exit 4; fi
"$1" new dream "One dream" --domain team >&2
X
chmod +x "$t/one"
"$ord" dream -- "$t/one" "$(command -v "$ord")" > "$t/out" 2>&1 || bad "ord dream fails: $(cat "$t/out")"
[ -f "$t/s/files/team/dreams/one-dream.md" ] || bad "the dream was not stored: $(cat "$t/out")"
echo "The agents start, and their limits hold."

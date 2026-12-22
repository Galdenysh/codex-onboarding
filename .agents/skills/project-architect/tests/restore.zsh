#!/bin/zsh -f
set -eu
here=${0:A:h:h}
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
p="$tmp/Уже есть"
mkdir "$p"
restore() { zsh -f "$here/scripts/resume.zsh" "$p"; }
cd /
if restore; then exit 1; fi
cp "$here/../onboarding/examples/reviews.json" "$p/spec.json"
echo 'Правка' > "$p/STATUS.md"
ln -s "$tmp" "$p/.agents"
if restore; then exit 1; fi
[[ ! -e $p/AGENTS.md ]]
unlink "$p/.agents"
restore
doc=$p/.agents/skills/doctor
grep -q 'googleSheets.md' "$doc/SKILL.md"
[[ $(<"$p/STATUS.md") == Правка ]]
echo 'Строка владельца' >> "$p/AGENTS.md"
zsh -f "$here/scripts/inspect-project.zsh" "$p" > "$tmp/state" 2> "$tmp/diagnostics"
grep -qx partial "$tmp/state"
grep -Fq "template-diff: AGENTS.md" "$tmp/diagnostics"
if grep -Fq "template-diff: STATUS.md" "$tmp/diagnostics"; then exit 1; fi
mv "$doc/scripts/check.zsh" "$tmp/original"
restore
cmp "$doc/scripts/check.zsh" "$tmp/original"
grep -q 'Строка владельца' "$p/AGENTS.md"
[[ ! -e $p/.agents/skills/read-reviews ]]
[[ -z $(find "$p" -name '.resume.*') ]]
echo OK

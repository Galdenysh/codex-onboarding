#!/bin/zsh -f
set -eu
here=${0:A:h:h}
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
p="$tmp/Мой проект"
inspect() { zsh -f "$here/scripts/inspect-project.zsh" "$p"; }
expect() { local result; result=$(inspect); [[ ${result%%$'\n'*} == "$1" ]] || exit 1; }
reject() {
  local rc=0
  inspect >"$tmp/log" 2>&1 || rc=$?
  [[ $rc == 2 ]] && grep -q "^$1:" "$tmp/log" || { cat "$tmp/log"; exit 1; }
}
cd /
expect missing
mkdir "$p"
expect empty
echo private > "$p/.hidden"
reject foreign
echo '{}' > "$p/spec.json"
reject review
cp "$here/../onboarding/examples/reviews.json" "$p/spec.json"
echo 'Всё готово' > "$p/STATUS.md"
expect partial
inspect > "$tmp/missing"
grep -qx 'mcp-plan.toml' "$tmp/missing"
grep -qx '.agents/skills/doctor/references/python.md' "$tmp/missing"
[[ $(<"$p/STATUS.md") == 'Всё готово' ]]
ln -s "$tmp" "$p/.agents"
reject blocked
mv "$p/.agents" "$tmp/link"
git init -q "$p"
reject modified
[[ $(<"$p/.hidden") == private ]]
print OK

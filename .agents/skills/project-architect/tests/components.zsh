#!/bin/zsh -f
set -eu
cd "${0:A:h:h}"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
build() {
  print -r -- '{"goal":"G","test":"T","python":'$1',"skills":[{"name":"fetch","description":"D","steps":"S"}]'$2'}' > "$tmp/request"
  zsh -f scripts/resume.zsh --new "$tmp/request" "$tmp/$3" >"$tmp/log" 2>&1 || { cat "$tmp/log"; exit 1; }
  doc=$tmp/$3/.agents/skills/doctor
  printf '%s\n' --- 'name: fetch' 'description: Get data' --- 'Read data' > "$tmp/$3/.agents/skills/fetch/SKILL.md"
  zsh -f scripts/audit.zsh "$tmp/$3"
}
build false '' local
[[ ! -e $doc/scripts/access.zsh && ! -e $doc/references/python.md ]]
if grep -E 'Python|access.zsh|\$(python|access)' "$tmp/local/AGENTS.md" "$doc/SKILL.md"; then exit 1; fi
build true '' python
[[ -s $doc/references/python.md && ! -e $doc/scripts/access.zsh ]]
grep -q Python "$tmp/python/AGENTS.md"
build false ',"integrations":[{"service":"Drive","task":"Read","decision":"confirmed","method":"connector","access":"read","approvedAccess":"read","skills":["fetch"]}]' remote
[[ ! -e $doc/references/python.md && ! -e $doc/references/mcp.md ]]
grep -q scripts/access.zsh "$doc/SKILL.md"
mv "$tmp/remote" "$tmp/Перенесённый проект"
cd /
p="$tmp/Перенесённый проект"
check=$p/.agents/skills/doctor/scripts
zsh -f "$check/check.zsh"
zsh -f "$check/access.zsh" fetch
if zsh -f "$check/access.zsh" other; then exit 1; fi
sed -i '' 's/"access":"read"/"access":"write"/' "$p/spec.json"
if zsh -f "$check/access.zsh" fetch 2>"$tmp/log"; then exit 1; fi
grep -q ACCESS_CHANGED "$tmp/log"
print 'OK components'

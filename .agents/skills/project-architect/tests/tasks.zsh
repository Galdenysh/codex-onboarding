#!/bin/zsh -f
set -eu
cd "${0:A:h:h}"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
p="$tmp/Проект"
spec=$tmp/request
# Exercise both documented examples verbatim.
awk '/^```json/{n++;next} /^```/{next} /^\{/{copy=1} copy{print > (dir "/" n)} /^\}/{copy=0}' dir="$tmp" examples/tasks.md
{
  print -r -- '{"goal":"G","test":"T","python":false,"skills":['
  cat "$tmp/1"
  print ','
  cat "$tmp/2"
  print -r -- '],"integrations":[{"service":"Drive","task":"Read","access":"read","skills":["read-reviews"],"decision":"pending"}]}'
} > "$spec"
sed '/"rerun":/s/"rerun":.*/"rerun":""/' "$spec" > "$tmp/bad"
if zsh -f scripts/resume.zsh --new "$tmp/bad" "$p"; then exit 1; fi
[[ ! -e $p ]]
zsh -f scripts/resume.zsh --new "$spec" "$p"
first=$p/.agents/skills/sort-files/SKILL.md
second=$p/.agents/skills/read-reviews/SKILL.md
grep -q index.tsv "$first"
[[ ! -e $second ]]
print 'Правка' >> "$first"
cp "$first" "$tmp/saved"
sed -i '' 's/"decision":"pending"/"decision":"confirmed","method":"connector","approvedAccess":"read"/' "$p/spec.json"
zsh -f scripts/resume.zsh "$p"
grep -q reviews.json "$second"
[[ $(grep -c '^## ' "$second") == 5 ]]
cmp "$first" "$tmp/saved"
zsh -f scripts/audit.zsh "$p"

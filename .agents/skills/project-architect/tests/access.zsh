#!/bin/zsh -f
set -eu
cd "${0:A:h:h}"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
p="$tmp/Проект"
spec=$tmp/request.json
log=$tmp/log
request() {
  cat > "$spec" <<JSON
{"goal":"G","test":"T","python":false,
"skills":[{"name":"fetch","description":"D","steps":"S","mcp":["googleSheets"]},
{"name":"send","description":"D","steps":"S"},{"name":"local","description":"D","steps":"S"}],
"integrations":[{"service":"Google Sheets","task":"Read","access":"$1","skills":["fetch"],$2},
{"service":"CRM","task":"Send","access":"send","skills":["send"],"decision":"confirmed","method":"api","approvedAccess":"send"}]}
JSON
}
reject() {
  if zsh -f scripts/audit.zsh "$@" > "$log" 2>&1; then print "Unexpected success: $*"; exit 1; fi
}
request read '"decision":"pending","token":"fake"'
reject --spec "$spec"
request read '"decision":"confirmed"'
reject --spec "$spec"
request read '"decision":"pending"'
zsh -f scripts/resume.zsh --new "$spec" "$p" > "$log" 2>&1 || { cat "$log"; exit 1; }
grep -q 'ACCESS_PENDING Google Sheets' "$log"
skills=$p/.agents/skills
[[ -d $skills/send && -d $skills/local && ! -e $skills/fetch ]]
if grep -q 'Создайте файл.*mcp-plan' "$log"; then exit 1; fi
print 'Моя правка' > "$skills/local/SKILL.md"
reject "$p"
grep -q ACCESS_PENDING "$log"
request read '"decision":"declined"'
cp "$spec" "$p/spec.json"
zsh -f scripts/resume.zsh "$p" > "$log" 2>&1
grep -q ACCESS_DECLINED "$log"
[[ ! -e $skills/fetch ]]
choice='"decision":"confirmed","method":"mcp","approvedAccess":"read"'
request read-write "$choice"
cp "$spec" "$p/spec.json"
reject "$p"
grep -q ACCESS_CHANGED "$log"
request read "$choice"
cp "$spec" "$p/spec.json"
zsh -f scripts/resume.zsh "$p" > "$log" 2>&1
[[ -d $skills/fetch/agents && $(cat "$skills/local/SKILL.md") == 'Моя правка' ]]
grep -q 'Создайте файл.*mcp-plan' "$log"

# A direct API or ready connector does not require MCP declarations.
request read '"decision":"pending"'
sed 's/,"mcp":\["googleSheets"\]//;s/Google Sheets/Google Drive/g' "$spec" > "$tmp/drive"
[[ $(zsh -f scripts/audit.zsh --blocked "$tmp/drive") == fetch ]]
sed 's/"decision":"pending"/"decision":"confirmed","method":"connector","approvedAccess":"read"/' "$tmp/drive" > "$tmp/chosen"
zsh -f scripts/audit.zsh --blocked "$tmp/chosen" > "$log"
[[ ! -s $log ]]
sed 's/"skills":\["fetch"\]/"skills":["unknown"]/' "$tmp/drive" > "$tmp/bad"
reject --spec "$tmp/bad"
print 'OK access'

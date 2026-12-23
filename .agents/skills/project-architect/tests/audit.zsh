#!/bin/zsh -f
set -eu
cd "${0:A:h:h}"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
root=$tmp/'Проект'
skills=$root/.agents/skills
mkdir -p "$skills/local"
audit() { zsh -f scripts/audit.zsh "$@"; }
reject() { if audit "$@" >"$tmp/log" 2>&1; then print "Ошибка не обнаружена: $*"; exit 1; fi; }
audit --spec ../onboarding/examples/reviews.json
spec=$root/spec.json
echo '{"goal":"G","test":"T","python":false,"skills":[{"name":"local","description":"D","steps":"S"}]}' > "$spec"
audit --spec "$spec"
for name in doctor ../escape; do
  sed "s|local|$name|" "$spec" > "$tmp/bad"
  reject --spec "$tmp/bad"
done
cp -R assets/doctor "$skills/"
doc=$skills/doctor
sed '/^\$checks$/d' "$doc/SKILL.md.in" > "$doc/SKILL.md"
mv "$doc/references/"{googleSheets,mcp,python}.md "$tmp/"
sed 's/\$goal/G/;s|\$skills|[local](.agents/skills/local/SKILL.md)|' assets/AGENTS.md.in > "$root/AGENTS.md"
echo "output/" > "$root/.gitignore"
echo T > "$root/acceptance.md"
echo partial > "$root/STATUS.md"
echo '---
name: local
description: D
---
S' > "$skills/local/SKILL.md"
audit "$root"
sed -i '' 's/description: D/description: Задача: отчёт/' "$skills/local/SKILL.md"
reject "$root"
sed -i '' 's/description: Задача: отчёт/description: "Задача: отчёт"/' "$skills/local/SKILL.md"
audit "$root"
[[ $(zsh -f scripts/inspect-project.zsh "$root") == structured ]]
mkdir "$root/.agents/Результаты"
echo "Синтетический отчёт" > "$root/.agents/Результаты/отчёт.tsv"
reject "$root"
grep -Fq ".agents/Результаты" "$tmp/log"
mv "$root/.agents/Результаты" "$root/Результаты"
mkdir "$skills/unknown"
reject "$root"
grep -Fq ".agents/skills/unknown" "$tmp/log"
rmdir "$skills/unknown"
mkdir "$skills/local/assets"
echo "Синтетический шаблон" > "$skills/local/assets/template.tsv"
audit "$root"
mkdir "$root/output"
echo report > "$root/output/report.tsv"
echo report > "$root/report.tsv"
print -r -- "Восстановление начато. Проверьте структуру и выполните приёмку." > "$root/STATUS.md"
delivery() { zsh -f scripts/check-delivery.zsh "$root" "$@"; }
if zsh -f scripts/check-delivery.zsh --prepare-history "$root" report.tsv > "$tmp/delivery" 2>&1; then exit 1; fi
grep -Fq "STATUS.md:" "$tmp/delivery"
grep -Fq "Результат не исключён из Git: report.tsv" "$tmp/delivery"
[[ $(git -C "$root" rev-parse --show-toplevel) == ${root:A} ]]
echo "Сверены отчёт и входные файлы." > "$tmp/checks.md"
zsh -f ../onboarding/scripts/record-checks.zsh "$root" "$tmp/checks.md"
grep -Fq "Сверены отчёт и входные файлы." "$root/STATUS.md"
delivery output
git -C "$root" add -f -- output/report.tsv
if delivery output > "$tmp/delivery" 2>&1; then exit 1; fi
grep -Fq "Git уже отслеживает результат: output" "$tmp/delivery"
mv "$root/.git" "$tmp/delivery-repo"
echo 'Правка пользователя' >> "$root/AGENTS.md"
audit "$root"
grep -q 'Правка пользователя' "$root/AGENTS.md"
[[ $(zsh -f scripts/inspect-project.zsh "$root" 2>"$tmp/inspection") == structured ]]
grep -Fq "template-diff: AGENTS.md" "$tmp/inspection"
sed -i '' 's/"steps"/"mcp":["unknown"],"steps"/' "$spec"
reject --spec "$spec"
sed -i '' 's/"unknown"/"googleSheets","googleSheets"/' "$spec"
reject "$root"
mv "$tmp/"{googleSheets,mcp}.md "$doc/references/"
echo '[mcp](references/mcp.md) [googleSheets](references/googleSheets.md)' >> "$doc/SKILL.md"
mkdir "$skills/local/agents"
declaration=$skills/local/agents/openai.yaml
echo '{"dependencies":{"tools":[{"type":"mcp","value":"googleSheets","transport":"streamable_http","url":"https://sheetsmcp.googleapis.com/mcp/v1"}]}}' > "$declaration"
echo '[mcp_servers.googleSheets]
url = "https://sheetsmcp.googleapis.com/mcp/v1"
enabled = false' > "$root/mcp-plan.toml"
audit "$root"
sed -i '' 's/false/true/' "$root/mcp-plan.toml"
reject "$root"
sed -i '' 's/true/false/' "$root/mcp-plan.toml"
(
  git -C "$root" init -q
  git -C "$root" config user.name Test
  git -C "$root" config user.email test@example.invalid
  echo 'report.tsv' >> "$root/.gitignore"
  echo 'Результаты/' >> "$root/.gitignore"
  git -C "$root" add -- .agents .gitignore AGENTS.md spec.json STATUS.md acceptance.md mcp-plan.toml
  finish_mcp() { zsh -f ../onboarding/scripts/finish.zsh "$root" "$tmp/checks.md" --skills-only output report.tsv Результаты; }
  echo 'MCP googleSheets confirmed confirmed confirmed unchecked' > "$tmp/checks.md"
  if finish_mcp; then exit 1; fi
  grep -q unchecked "$root/STATUS.md"
  git -C "$root" add -- STATUS.md
  echo 'MCP googleSheets confirmed confirmed confirmed confirmed' > "$tmp/checks.md"
  finish_mcp
)
connections=$tmp/connections.json
cp ../integrations/assets/connections-example.json "$connections"
audit --connections "$connections" "$root" | grep -q "Найдено в списке: googleSheets"
printf "%s\n" "{\"connections\":[]}" > "$connections"
audit --connections "$connections" "$root" | grep -q "Отсутствует в списке: googleSheets"
entry='{"name":"googleSheets","url":"https://sheetsmcp.googleapis.com/mcp/v1"}'
printf '{"connections":[%s,%s]}\n' "$entry" "$entry" > "$connections"
reject --connections "$connections" "$root"
grep -q "повторное подключение" "$tmp/log"
sed "s/googleSheets/unknown/" ../integrations/assets/connections-example.json > "$connections"
reject --connections "$connections" "$root"
grep -q "неизвестный сервер" "$tmp/log"
sed "s/googleapis.com/invalid.example/" ../integrations/assets/connections-example.json > "$connections"
reject --connections "$connections" "$root"
grep -q "конфликт URL" "$tmp/log"
sed -i '' 's/googleapis.com/invalid.example/' "$declaration"
reject "$root"
print OK

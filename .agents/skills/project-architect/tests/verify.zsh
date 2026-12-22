#!/bin/zsh -f
set -eu
cd "${0:A:h:h:h:h:h}"
script=$PWD/.agents/skills/project-architect/scripts/verify.zsh
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
root=$tmp/'Проект с пробелами'
mkdir "$root"
cp -R .agents AGENTS.md "$root/"
skills=$root/.agents/skills
verify() { zsh -f "$script" "$root"; }
reject() {
  if verify >"$tmp/log" 2>&1; then print -u2 "Пропущена ошибка $1"; exit 1; fi
  grep -F "$1" "$tmp/log" || { cat "$tmp/log"; exit 1; }
}
verify
extra=$skills/extra
mkdir -p "$extra/scripts"
reject 'наличие'
echo '---
name: extra
description: Проверка
---
Инструкция' > "$extra/SKILL.md"
reject 'Недостижимо из AGENTS.md'
echo '[extra](.agents/skills/extra/SKILL.md)' >> "$root/AGENTS.md"
reject 'Недостижимо из onboarding'
echo '[extra](../extra/SKILL.md)' >> "$skills/onboarding/SKILL.md"
verify
touch "$extra/scripts/report.zsh"
reject 'Недостижимый ресурс'
echo '[report](scripts/report.zsh)' >> "$extra/SKILL.md"
verify
echo '[start](../onboarding/SKILL.md)' >> "$extra/SKILL.md"
reject 'Цикл'
sed -i '' 's/name: extra/name: wrong/' "$extra/SKILL.md"
reject 'description'
echo '[missing](missing.md)' >> "$extra/SKILL.md"
reject 'missing.md'

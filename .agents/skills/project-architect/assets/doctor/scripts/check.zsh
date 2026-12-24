#!/bin/zsh -f
set -eu
cd "${0:A:h:h:h:h:h}"
result=0
for file in AGENTS.md spec.json acceptance.md STATUS.md; do
  if [[ ! -f $file || ! -r $file || ! -s $file ]]; then
    print -ru2 -- "Проверьте наличие, содержимое и права чтения $file"
    result=1
  fi
done
if [[ -f STATUS.md && ! -w STATUS.md ]]; then
  print -ru2 -- "Нет доступа на запись в STATUS.md"
  result=1
fi
if /usr/bin/plutil -type dependencies.system.0 spec.json >/dev/null 2>&1; then
  zsh -f .agents/skills/doctor/scripts/dependencies.zsh || result=1
fi
exit "$result"

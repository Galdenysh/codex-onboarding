#!/bin/zsh -f
set -eu
cd "${0:A:h:h:h:h:h}"
if zsh -f .agents/skills/environment/scripts/check.zsh; then
  print "Базовое окружение проверено"
else
  result=$?
  print -r -- "Архитектура: $(uname -m)"
  for tool in brew uv; do
    whence -pa "$tool" || print "$tool отсутствует в PATH"
  done
  xcode-select -p || print "Проверьте инструменты разработчика"
  exit "$result"
fi

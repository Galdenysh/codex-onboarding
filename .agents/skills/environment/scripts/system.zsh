#!/bin/zsh -f
set -eu
here=${0:A:h}
source "$here/check.zsh"
[[ $# == 3 && $1 == --approved ]] || stop usage 'Нужны --approved SPEC FORMULA после согласия пользователя'
tool=$(zsh -f "$here/../../project-architect/assets/doctor/scripts/dependencies.zsh" --lookup "$2" "$3") || exit 2
if whence -p "$tool" >/dev/null; then exit 0; fi
detect_homebrew
installed=$("$brewbin" list --formula) || stop brew_error 'Не удалось проверить программы'
if [[ $'\n'$installed$'\n' == *$'\n'$3$'\n'* ]]; then
  stop dependency_path "Уже установлено $3. Проверьте путь к $tool"
fi
"$brewbin" install --formula "$3" || stop dependency_install "$3"
rehash
whence -p "$tool" || stop dependency_path "$tool"

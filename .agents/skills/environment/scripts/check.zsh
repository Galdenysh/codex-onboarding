#!/bin/zsh -f
set -eu
stop() { print -ru2 -- "[$1] $2"; exit 2; }
detect_homebrew() {
  [[ $(uname -s) == Darwin ]] || stop platform "Нужна macOS"
  local translated alternate
  translated=$(sysctl -in sysctl.proc_translated) || stop architecture "Не удалось проверить Rosetta"
  [[ $translated != 1 ]] || stop rosetta "Запустите нативную сессию без Rosetta"
  case $(uname -m) in
    arm64) prefix=/opt/homebrew; alternate=/usr/local ;;
    x86_64) prefix=/usr/local; alternate=/opt/homebrew ;;
    *) stop architecture "Неизвестная архитектура" ;;
  esac
  brewbin=$prefix/bin/brew
  uvbin=$prefix/bin/uv
  if [[ ! -x $brewbin ]]; then
    [[ ! -e $brewbin && ! -L $brewbin ]] || stop brew_access "Проверьте доступ и ссылку $brewbin"
    if [[ -x $alternate/bin/brew ]] || command -v brew >/dev/null; then
      stop brew_other "Найден другой Homebrew. Проверьте архитектуру и путь $brewbin"
    fi
    stop brew_missing "Нет $brewbin. После проверки других установок используйте https://brew.sh"
  fi
  local actual
  actual=$("$brewbin" --prefix) || stop brew_error "Ошибка brew --prefix"
  [[ $actual == $prefix ]] || stop brew_prefix "Ожидался $prefix, получен $actual"
  [[ $(command -v brew) == $brewbin ]] || stop brew_path "Проверьте PATH и $brewbin shellenv"
}

detect_uv() {
  local formulas selected
  formulas=$("$brewbin" list --formula) || stop brew_error "Не удалось получить список формул Homebrew"
  selected=$(command -v uv || true)
  if [[ $'\n'$formulas$'\n' != *$'\nuv\n'* ]]; then
    [[ ! -e $uvbin && ! -L $uvbin && -z $selected ]] || stop uv_other "Проверьте происхождение uv"
    return 1
  fi
  [[ -x $uvbin && ${uvbin:A} == "$prefix"/Cellar/uv/* ]] || stop uv_link "Проверьте ссылку $uvbin"
  [[ $selected == $uvbin ]] || stop uv_path "В PATH выбран другой uv. Ожидается $uvbin"
  "$uvbin" --version || stop uv_error "Ошибка запуска uv"
}

detect_python() {
  local installed
  installed=$("$uvbin" python list 3.13 --only-installed --managed-python --no-python-downloads) ||
    stop python_error "Не удалось получить список управляемых Python"
  [[ -n $installed ]] || return 1
  py=$("$uvbin" python find --managed-python --no-python-downloads --no-project 3.13) ||
    stop python_error "Не удалось найти установленный Python 3.13"
  "$py" -I -c 'import sys; assert sys.version_info[:2] == (3,13); print(sys.version)' ||
    stop python_error "Проверка Python 3.13 не прошла"
}

check_environment() {
  detect_homebrew
  detect_uv || stop uv_missing "Формула uv отсутствует. Запустите zsh -f .agents/skills/environment/scripts/install.zsh"
  detect_python || stop python_missing "Управляемый Python 3.13 отсутствует. Запустите zsh -f .agents/skills/environment/scripts/install.zsh"
}

if [[ $ZSH_EVAL_CONTEXT == toplevel ]]; then
  check_environment
fi

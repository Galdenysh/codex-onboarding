#!/bin/zsh -f
set -eu
source "${0:A:h}/check.zsh"
install_environment() {
  detect_homebrew
  if ! detect_uv; then
    "$brewbin" install uv || stop uv_install "Homebrew не установил uv"
    rehash
    detect_uv || stop uv_install "После установки формула uv не найдена"
  fi
  if ! detect_python; then
    "$uvbin" python install 3.13 || stop python_install "Ошибка установки Python 3.13"
  fi
  check_environment
}
install_environment

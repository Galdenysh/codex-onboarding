#!/bin/zsh -f
set -eu
setopt pipefail

fail() { print -ru2 -- "$1"; exit 1; }

[[ $# == 1 ]] || fail "Использование: $0 ВЕРСИЯ"
repo=${0:A:h:h}
source "$repo/scripts/release-dist.zsh"
prepare_dist "$1"
prepare_release_work
trap 'rm -rf -- "$check_dir"' EXIT ZERR
trap 'exit 1' HUP INT TERM

mkdir "$check_dir/build"
build_dist_plugin "$check_dir/build"
check_plugin_archive
prepare_marketplace
push_marketplace

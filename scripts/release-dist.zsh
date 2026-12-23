prepare_dist() {
  version=$1
  [[ $version =~ '^v[0-9]+\.[0-9]+\.[0-9]+$' ]] || fail "Укажите версию в формате v0.1.5"
  out_dir=$repo/dist/$version
  [[ ! -L $repo/dist && ! -L $out_dir ]] || fail "Каталог сборки не должен быть ссылкой"
  mkdir -p -- "$out_dir"
  commit=$(git -C "$repo" rev-parse --verify HEAD)
  asset=codex-onboarding-$version-macos.zip
  plugin_asset=codex-onboarding-plugin-$version.zip
}

build_dist_plugin() {
  local stage=$1
  mkdir -- "$stage/source"
  git -C "$repo" archive "$commit" -- scripts .agents/skills AGENTS.md |
    tar -xf - -C "$stage/source"
  local manifest=$stage/source/scripts/plugin/submission.json
  sed -E -i '' 's/^([[:space:]]*"version":[[:space:]]*)"[^"]*"/\1"'"${version#v}"'"/' "$manifest"
  [[ $(plutil -extract version raw "$manifest") == "${version#v}" ]] || fail "Проверьте версию плагина"
  zsh -f "$stage/source/scripts/build-plugin.zsh" --submission "$stage/plugin" >/dev/null
}

build_dist() {
  local stage=$1
  [[ ! -e $out_dir/$asset && ! -L $out_dir/$asset &&
     ! -e $out_dir/$plugin_asset && ! -L $out_dir/$plugin_asset ]] ||
    fail "В $out_dir уже есть архив. Проверьте версию перед сборкой."
  build_dist_plugin "$stage"
  zsh -f "$repo/scripts/build-release.zsh" "$commit" "$version" "$stage" >/dev/null
  ln -- "$stage/$asset" "$out_dir/$asset"
  if ! ln -- "$stage/plugin/$plugin_asset" "$out_dir/$plugin_asset"; then
    [[ "$stage/$asset" -ef "$out_dir/$asset" ]] && unlink "$out_dir/$asset"
    fail "Не удалось сохранить архив плагина"
  fi
  print -rl -- "$out_dir/$asset" "$out_dir/$plugin_asset"
}

prepare_release_work() {
  local parent=$repo/dist/.tmp
  [[ ! -L $parent ]] || fail "Каталог временных файлов не должен быть ссылкой"
  mkdir -p -- "$parent"
  check_dir=$(mktemp -d "$parent/release.XXXXXXXX")
  export TMPDIR=$check_dir
}

check_plugin_archive() {
  [[ -f $out_dir/$plugin_asset && ! -L $out_dir/$plugin_asset ]] || fail "Нет ZIP плагина в $out_dir"
  cp -- "$out_dir/$plugin_asset" "$check_dir/$plugin_asset"
  ditto -x -k --norsrc "$check_dir/$plugin_asset" "$check_dir/plugin-unpacked"
  mkdir "$check_dir/expected"
  mv "$check_dir/build/plugin/codex-onboarding" "$check_dir/expected/"
  diff -qr "$check_dir/expected" "$check_dir/plugin-unpacked" || fail "Плагин отличается от сборки из HEAD"
}

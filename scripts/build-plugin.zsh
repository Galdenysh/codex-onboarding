#!/bin/zsh -f
set -eu

fail() { print -ru2 -- "$1"; exit 1; }

submission=false
if [[ ${1:-} == --submission ]]; then
  submission=true
  shift
fi
[[ $# == 1 ]] || fail "Использование: $0 [--submission] ПАПКА_НОВОГО_КАТАЛОГА"
repo=${0:A:h:h}
destination=${1:a}
[[ ! -e $destination && ! -L $destination ]] || fail "Папка уже существует: $destination"
mkdir -- "$destination"
complete=false
trap '[[ $complete == true ]] || rm -rf -- "$destination"' EXIT
trap 'exit 1' HUP INT TERM

if [[ $submission == true ]]; then
  package=$destination/codex-onboarding
  mkdir -p -- "$package/.codex-plugin" "$package/assets"
  cp -- "$repo/scripts/plugin/submission.json" "$package/.codex-plugin/plugin.json"
  cp -- "$repo/scripts/plugin/icon.png" "$package/assets/icon.png"
else
  package=$destination/plugins/codex-onboarding-pilot
  marketplace=$destination/.agents/plugins/marketplace.json
  mkdir -p -- "$package/.codex-plugin" "${marketplace:h}"
  cp -- "$repo/scripts/plugin/marketplace.json" "$marketplace"
  cp -- "$repo/scripts/plugin/plugin.json" "$package/.codex-plugin/plugin.json"
fi

while IFS= read -r file; do
  case $file in
    (AGENTS.md|.agents/skills/*) ;;
    (*) continue ;;
  esac
  [[ $file != */tests/* ]] || fail "Тесты в комплекте поставки: $file"
  source_file=$repo/$file
  [[ -f $source_file && ${source_file:A} == "$source_file" ]] || fail "Нет обычного файла: $file"
  target=$package/$file
  mkdir -p -- "${target:h}"
  cp -p -- "$source_file" "$target"
done < "$repo/scripts/release-files.txt"

plugin_manifest=$package/.codex-plugin/plugin.json
[[ $(plutil -extract skills raw -expect string "$plugin_manifest") == ./.agents/skills/ ]] ||
  fail "В манифесте указан неверный путь к навыкам"
onboarding_skill=$(plutil -extract onboardingSkill raw -expect string "$plugin_manifest")
[[ -f $package/$onboarding_skill ]] || fail "Отсутствует стартовый навык"
if [[ $submission == false ]]; then
  [[ $(plutil -extract plugins.0.name raw -expect string "$marketplace") == $(plutil -extract name raw -expect string "$plugin_manifest") &&
     $(plutil -extract plugins.0.source.path raw -expect string "$marketplace") == ./plugins/codex-onboarding-pilot ]] ||
    fail "Манифесты плагина и каталога не согласованы"
fi
zsh -f "$package/.agents/skills/project-architect/scripts/verify.zsh" "$package"

if [[ $submission == true ]]; then
  version=$(plutil -extract version raw -expect string "$plugin_manifest")
  [[ $version =~ '^[0-9]+\.[0-9]+\.[0-9]+$' ]] || fail "Недопустимая версия плагина"
  archive=$destination/codex-onboarding-plugin-v$version.zip
  ditto -c -k --norsrc --keepParent "$package" "$archive"
  complete=true
  print -r -- "$archive"
  exit 0
fi
complete=true
LC_ALL=C /usr/bin/perl -C0 -e '
  my ($path) = @ARGV;
  $path =~ s/([^A-Za-z0-9._~-])/sprintf("%%%02X", ord($1))/ge;
  print "codex://plugins/codex-onboarding-pilot?marketplacePath=$path\n";
' -- "${marketplace:A}"

#!/bin/zsh -f
set -eu
setopt pipefail

fail() { print -ru2 -- "$1"; exit 1; }

repo=${0:A:h:h}
if [[ $# == 1 ]]; then
  source "$repo/scripts/release-dist.zsh"
  prepare_dist "$1"
  work=$(mktemp -d "$out_dir/.build.XXXXXXXX")
  trap 'rm -rf -- "$work"' EXIT ZERR
  trap 'exit 1' HUP INT TERM
  build_dist "$work"
  exit 0
fi
[[ $# == 3 ]] || fail "Использование: $0 ВЕРСИЯ или $0 КОММИТ ВЕРСИЯ ПАПКА_ДЛЯ_ZIP"
version=$2
[[ $version =~ '^v[0-9]+\.[0-9]+\.[0-9]+(-[a-zA-Z0-9]+([.-][a-zA-Z0-9]+)*)?$' ]] ||
  fail "Укажите версию в формате v0.1.0 или v0.1.0-rc.1"
out_dir=${3:A}
[[ -d $out_dir ]] || fail "Папка для ZIP не существует: $out_dir"
archive=$out_dir/codex-onboarding-$version-macos.zip
[[ ! -e $archive && ! -L $archive ]] || fail "Архив уже существует: $archive"

commit=$(git -C "$repo" rev-parse --verify --end-of-options "$1^{commit}")
manifest=$(git -C "$repo" show "${commit}:scripts/release-files.txt")
[[ -n $manifest ]] || fail "Список поставки пуст"
files=("${(@f)manifest}")
for file in "$files[@]"; do
  [[ $file == .gitignore || $file == AGENTS.md || $file == README.md ||
     ( $file == .agents/skills/* && $file != */tests/* ) ]] ||
    fail "Недопустимый путь в списке поставки: $file"
  mode=$(git --literal-pathspecs -C "$repo" ls-tree --format='%(objectmode)' "$commit" -- "$file")
  [[ $mode == 100644 || $mode == 100755 ]] || fail "В коммите нет обычного файла: $file"
done

work=$(mktemp -d "$out_dir/.codex-release.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT ZERR
trap 'exit 1' HUP INT TERM
package=$work/codex-onboarding
mkdir -- "$package"
git --literal-pathspecs -C "$repo" archive "$commit" -- "$files[@]" | tar -xf - -C "$package"

verify=.agents/skills/project-architect/scripts/verify.zsh
zsh -f "$package/$verify" "$package"
git -C "$package" init --quiet --initial-branch=main --template=
git --literal-pathspecs -C "$package" add --force -- "$files[@]"
git -C "$package" \
  -c user.name='Codex Onboarding' -c user.email='codex-onboarding@users.noreply.github.com' \
  -c core.hooksPath=/dev/null -c commit.gpgsign=false \
  commit --quiet -m "Codex Onboarding $version"

ditto -c -k --norsrc --keepParent "$package" "$work/package.zip"
ditto -x -k --norsrc "$work/package.zip" "$work/unpacked"
unpacked=$work/unpacked/codex-onboarding
diff -qr "$package" "$unpacked"
[[ -d $unpacked/.git ]] || fail "После распаковки отсутствует локальная история"
[[ $(git -C "$unpacked" rev-list --all --count) == 1 &&
   $(git -C "$unpacked" for-each-ref --format='%(refname)') == refs/heads/main &&
   -z $(git -C "$unpacked" remote) &&
   -z $(git -C "$unpacked" status --porcelain --untracked-files=all --ignored) ]] ||
  fail "Распакованный проект должен содержать один коммит main и только файлы поставки"
zsh -f "$unpacked/$verify" "$unpacked"

ln -- "$work/package.zip" "$archive" || fail "Не удалось записать новый архив: $archive"
print -r -- "$archive"

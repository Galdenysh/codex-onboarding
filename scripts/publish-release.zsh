#!/bin/zsh -f
set -eu
setopt pipefail

fail() { print -ru2 -- "$1"; exit 1; }

from_zip=false
if [[ ${1:-} == --from-zip ]]; then
  from_zip=true
  shift
fi
[[ $# == 4 ]] || fail "Использование: $0 [--from-zip] КОММИТ ВЕРСИЯ ПАПКА_ДЛЯ_ZIP ВЛАДЕЛЕЦ/РЕПОЗИТОРИЙ"
source_dir=${0:A:h:h}
commit=$(git -C "$source_dir" rev-parse --verify --end-of-options "$1^{commit}")
version=$2
out_dir=${3:A}
repository=$4
[[ $repository =~ '^[A-Za-z0-9][A-Za-z0-9-]*/[A-Za-z0-9._-]+$' ]] ||
  fail "Укажите GitHub-репозиторий в формате ВЛАДЕЛЕЦ/РЕПОЗИТОРИЙ"
git check-ref-format "refs/tags/$version" || fail "Недопустимый тег: $version"
command -v gh >/dev/null || fail "Для публикации нужен GitHub CLI (gh)"

export GH_PROMPT_DISABLED=1
github_repo=github.com/$repository
api_repo=repos/$repository
tag_ref=refs/tags/$version

[[ $(gh api --hostname github.com "$api_repo" --jq .permissions.push) == true ]] ||
  fail "Нет прав на публикацию в $repository. Проверьте вход через gh auth status."
if gh release view "$version" --repo "$github_repo" --json url --jq .url 2>/dev/null; then
  fail "В $repository уже есть выпуск $version. Проверьте его на GitHub или выберите новый номер."
fi

remote_commit=$(gh api --hostname github.com "$api_repo/commits/$commit" --jq .sha) ||
  fail "Сначала отправьте выбранный коммит в $repository"
[[ $remote_commit == "$commit" ]] || fail "GitHub вернул другой исходный коммит"

matching_refs=$(gh api --hostname github.com "$api_repo/git/matching-refs/tags/$version" --jq '.[].ref')
tag_exists=false
if grep -Fxq -- "$tag_ref" <<< "$matching_refs"; then
  tag_exists=true
  remote_tag_commit=$(gh api --hostname github.com "$api_repo/commits/$version" --jq .sha)
  [[ $remote_tag_commit == "$commit" ]] || fail "Тег $version указывает на другой коммит"
fi

asset=codex-onboarding-$version-macos.zip
check_dir=$(mktemp -d "$out_dir/.codex-release-check.XXXXXXXX")
trap 'rm -rf -- "$check_dir"' EXIT
trap 'exit 1' HUP INT TERM
mkdir -- "$check_dir/download"

if [[ $from_zip == true ]]; then
  [[ -f $out_dir/$asset && ! -L $out_dir/$asset ]] || fail "Не найден готовый ZIP: $out_dir/$asset"
else
  zsh -f "$source_dir/scripts/build-release.zsh" "$commit" "$version" "$out_dir"
fi
cp -- "$out_dir/$asset" "$check_dir/$asset"

if [[ $from_zip == true ]]; then
  ditto -x -k --norsrc "$check_dir/$asset" "$check_dir/unpacked"
  package=$check_dir/unpacked/codex-onboarding
  entries=("$check_dir/unpacked"/*(ND))
  [[ ${#entries} == 1 && -d $package && ! -L $package && -d $package/.git && ! -L $package/.git ]] ||
    fail "Ожидается ZIP, созданный сборщиком Codex Onboarding"
  [[ $(git -C "$package" rev-list --all --count) == 1 &&
     $(git -C "$package" for-each-ref --format='%(refname)') == refs/heads/main &&
     $(git -C "$package" log -1 --format=%s) == "Codex Onboarding $version" &&
     -z $(git -C "$package" remote) &&
     -z $(git -C "$package" status --porcelain --untracked-files=all --ignored) ]] ||
    fail "Проверьте версию и состояние проекта в ZIP"
  manifest=$(git -C "$source_dir" show "${commit}:scripts/release-files.txt")
  [[ -n $manifest ]] || fail "Список поставки пуст"
  files=("${(@f)manifest}")
  expected=$(git --literal-pathspecs -C "$source_dir" ls-tree -r "$commit" -- "$files[@]")
  actual=$(git -C "$package" ls-tree -r HEAD)
  [[ $actual == "$expected" ]] || fail "Файлы в ZIP отличаются от выбранного коммита: $commit"
  zsh -f "$package/.agents/skills/project-architect/scripts/verify.zsh" "$package"
fi

if [[ $tag_exists == false ]]; then
  gh api --hostname github.com --method POST "$api_repo/git/refs" \
    -f "ref=$tag_ref" -f "sha=$commit" --silent
fi

notes=$(cat <<NOTES
Пробный выпуск Codex Onboarding для macOS.

1. Скачайте вложение **$asset**.
2. Распакуйте архив и выберите папку **codex-onboarding** при создании локального проекта в Codex Desktop.
3. Откройте в проекте новый чат в режиме **«Этот компьютер»** и опишите задачу своими словами.
NOTES
)
(
  cd -- "$check_dir"
  gh release create "$version" "./$asset" --repo "$github_repo" --verify-tag \
    --draft --prerelease --title "Codex Onboarding $version · пробный выпуск" --notes "$notes"
)
if ! gh release download "$version" --repo "$github_repo" --pattern "$asset" --dir "$check_dir/download" ||
   ! cmp -- "$check_dir/$asset" "$check_dir/download/$asset"; then
  fail "Проверка вложения не пройдена. Выпуск $version остался черновиком."
fi
gh release edit "$version" --repo "$github_repo" --draft=false
print -r -- "Скачать: https://github.com/$repository/releases/download/$version/$asset"

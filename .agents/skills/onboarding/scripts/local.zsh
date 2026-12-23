#!/bin/zsh -f
# Один новый проект. Код приходит от агента, запуск остаётся отдельным действием.
set -eu
here=${0:A:h}
arch=$here/../../project-architect/scripts
fail() { print -ru2 -- "$1"; exit 2; }
[[ $# == 4 && $1 == /* ]] || fail 'Нужны DEST, имя навыка, цель и критерий. Передайте код run.zsh на stdin.'
dest=$1
name=${2:l}
name=${name//_/-}
[[ $name =~ '^[a-z][a-z0-9-]{0,62}$' && $name != doctor ]] || fail 'Используйте имя вроде run-task из строчных латинских букв, цифр и дефисов.'
goal=$3
test=$4
state=$(zsh -f "$arch/inspect-project.zsh" "$dest")
[[ $state == empty || $state == missing ]] || fail 'Папка уже занята. Продолжите по состоянию проекта.'
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cat > "$tmp/run.zsh"
grep -Eq '^[[:space:]]*[^#[:space:]]' "$tmp/run.zsh" || fail 'Передайте реализацию обработчика.'
zsh -fn "$tmp/run.zsh"
spec=$tmp/spec.json
print -r -- '{"python":false,"skills":[{}]}' > "$spec"
steps='Из корня проекта выполни zsh -f ./run.zsh. При запуске из другой папки укажи абсолютный путь к run.zsh этого проекта.'
for key value in goal "$goal" test "$test" skills.0.name "$name" skills.0.description "$goal" \
    skills.0.input "Сверь входные данные с задачей — $goal" skills.0.steps "$steps" \
    skills.0.output 'Результаты в output в корне проекта.' skills.0.check "$test" \
    skills.0.rerun 'Сохрани ручные правки и проверь отсутствие дубликатов при повторе.'; do
  /usr/bin/plutil -insert "$key" -string "$value" "$spec"
done
/usr/bin/plutil -convert json "$spec"
zsh -f "$arch/resume.zsh" --new "$spec" "$dest"
root=${dest:A}
# Публикация без перезаписи, включая повтор после прерывания.
publish() {
  local file=$1 temporary
  temporary=$(mktemp "$file:h/.local.XXXXXXXX")
  { cat > "$temporary" && ln "$temporary" "$file" } always { unlink "$temporary" }
}
publish "$root/run.zsh" < "$tmp/run.zsh"
zsh -f "$arch/audit.zsh" "$root"
required=$(zsh -f "$arch/audit.zsh" --required "$root/spec.json")
printf '%s\n' "${(@f)required}" run.zsh
print -r -- "Критерий для сверки: $test"
print 'Сверьте список выше. Обработчик ещё не запускался. Выполните сейчас, проверьте результат и сохранность правок при повторе:'
printf 'zsh -f %q\n(cd / && zsh -f %q)\n' "$root/run.zsh" "$root/run.zsh"
print 'Завершите передачу в этом ходе. После сверки замените текст в кавычках фактическими результатами и запустите:'
printf 'zsh -f %q %q - --local output <<< "CHECK %s | вход и повтор | ожидание | факт"\n' "$here/finish.zsh" "$root" "$name"

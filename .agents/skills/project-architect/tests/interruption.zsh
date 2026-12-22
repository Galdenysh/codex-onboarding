#!/bin/zsh -f
set -eu
here=${0:A:h:h}/scripts
tmp=$(mktemp -d)
tmp=${tmp:A}
trap 'rm -rf -- "$tmp"' EXIT
spec=$tmp/source.json
echo '{"goal":"G","test":"T","python":false,"skills":[{"name":"local","description":"D","steps":"S"}]}' > "$spec"
# В тестовом PATH останавливаем только наш отдельный процесс resume перед публикацией файла.
mkdir "$tmp/bin"
cat > "$tmp/bin/ln" <<'SH'
#!/bin/zsh -f
if [[ $PPID == "$WRITER" && $2 == "$BREAK_AT" ]]; then
  kill -TERM "$WRITER"
  exit 0
fi
exec /bin/ln "$@"
SH
chmod +x "$tmp/bin/ln"
create() { zsh -f "$here/resume.zsh" --new "$spec" "$1" >"$tmp/log" 2>&1 || { cat "$tmp/log"; exit 1; }; }
create "$tmp/reference"
for rel in spec.json STATUS.md .agents/skills/doctor/references/files.md; do
  p=$tmp/$rel.project
  mkdir -p "$p:h"
  rc=0
  PATH="$tmp/bin:$PATH" BREAK_AT="$p/$rel" /bin/zsh -fc 'export WRITER=$$; exec /bin/zsh -f "$@"' test "$here/resume.zsh" --new "$spec" "$p" >"$tmp/log" 2>&1 || rc=$?
  [[ $rc == 143 && -d $p && ! -e $p/$rel ]] || { cat "$tmp/log"; exit 1; }
  [[ -z $(find "$p" -name '.resume.*') ]]
  if [[ -f $p/AGENTS.md ]]; then
    echo 'Правка пользователя' >> "$p/AGENTS.md"
    echo 'Заметка' > "$p/notes.md"
  fi
  create "$p"
  create "$p"
  if [[ $rel != spec.json ]]; then
    diff <(cat "$tmp/reference/AGENTS.md"; echo 'Правка пользователя') "$p/AGENTS.md"
    [[ $(<"$p/notes.md") == Заметка ]]
    diff -r -x AGENTS.md -x notes.md "$tmp/reference" "$p"
  else
    diff -r "$tmp/reference" "$p"
  fi
  print "OK TERM $rel"
done

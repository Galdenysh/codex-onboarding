#!/bin/zsh -f
set -eu
here=${0:A:h:h}
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
p="$tmp/Уже есть"
mkdir "$p"
restore() { zsh -f "$here/scripts/resume.zsh" "$p"; }
cd /
if restore; then exit 1; fi
cp "$here/../onboarding/examples/reviews.json" "$p/spec.json"
echo 'Правка' > "$p/STATUS.md"
ln -s "$tmp" "$p/.agents"
if restore; then exit 1; fi
[[ ! -e $p/AGENTS.md ]]
unlink "$p/.agents"
restore
doc=$p/.agents/skills/doctor
grep -q 'googleSheets.md' "$doc/SKILL.md"
[[ $(<"$p/STATUS.md") == Правка ]]
echo 'Строка владельца' >> "$p/AGENTS.md"
zsh -f "$here/scripts/inspect-project.zsh" "$p" > "$tmp/state" 2> "$tmp/diagnostics"
grep -qx partial "$tmp/state"
grep -Fq "template-diff: AGENTS.md" "$tmp/diagnostics"
if grep -Fq "template-diff: STATUS.md" "$tmp/diagnostics"; then exit 1; fi
mv "$doc/scripts/check.zsh" "$tmp/original"
restore
cmp "$doc/scripts/check.zsh" "$tmp/original"
grep -q 'Строка владельца' "$p/AGENTS.md"
[[ -d $p/.agents/skills/read-reviews && ! -e $p/.agents/skills/read-reviews/SKILL.md ]]
[[ -d $p/.agents/skills/read-reviews/agents ]]
[[ -z $(find "$p" -name '.resume.*') ]]
echo OK

# Use an isolated mkdir stub to reproduce an OS refusal at .agents.
p="$tmp/Проект с ограничением"
mkdir "$p" "$tmp/bin"
cat > "$tmp/bin/mkdir" <<'SH'
#!/bin/zsh -f
case ${argv[-1]} in
  */.agents|*/.agents/*)
    print -ru2 -- 'mkdir: Operation not permitted'
    exit 1 ;;
esac
exec /bin/mkdir "$@"
SH
chmod +x "$tmp/bin/mkdir"
rc=0
fixture=$here/../onboarding/examples/reviews.json
PATH="$tmp/bin:$PATH" zsh -f "$here/scripts/resume.zsh" --new "$fixture" "$p" > "$tmp/log" 2>&1 || rc=$?
[[ $rc == 2 && ! -e $p/.agents ]]
grep -Fq 'blocked:' "$tmp/log"
grep -Fq "$p/.agents/" "$tmp/log"
grep -Fq 'Operation not permitted' "$tmp/log"
grep -Fq "$p/spec.json" "$tmp/log"
grep -Fq 'resume.zsh' "$tmp/log"
cmp "$fixture" "$p/spec.json"
print 'Правка пользователя' >> "$p/AGENTS.md"
restore > "$tmp/resumed"
grep -Fq 'Стандартный каркас готов' "$tmp/resumed"
grep -Fq 'Правка пользователя' "$p/AGENTS.md"
[[ -s $p/.agents/skills/doctor/SKILL.md ]]
cmp "$fixture" "$p/spec.json"

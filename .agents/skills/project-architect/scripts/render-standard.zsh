links=''
checks=''
access_check=false
python_check=false
for rel in "${(@f)required}"; do
  case $rel in
    .agents/skills/doctor/references/files.md|.agents/skills/doctor/SKILL.md) ;;
    .agents/skills/doctor/scripts/access.zsh)
      access_check=true ;;
    .agents/skills/doctor/references/*.md)
      if [[ $rel:t == python.md ]]; then python_check=true; fi
      checks+="[${rel:t:r}](references/$rel:t) " ;;
    .agents/skills/*/SKILL.md)
      links+="[$rel:h:t]($rel) " ;;
  esac
done
render() {
  local line
  case $1 in
    AGENTS.md)
      while IFS= read -r line; do
        if [[ $line == '$goal' ]]; then
          /usr/bin/plutil -extract goal raw "$spec" || return 1
        elif [[ $line == '$access '* ]]; then
          if $access_check; then print -r -- "${line#* }"; fi
        elif [[ $line == '$python '* ]]; then
          if $python_check; then print -r -- "${line#* }"; fi
        else
          print -r -- "${line//\$skills/${links% }}"
        fi
      done < "$assets/AGENTS.md.in" ;;
    acceptance.md) /usr/bin/plutil -extract test raw "$spec" ;;
    STATUS.md) print 'Восстановление начато. Проверьте структуру и выполните приёмку.' ;;
    .gitignore) printf '%s\n' '.env*' '.venv/' '.codex/' 'output/' '__pycache__/' ;;
    .agents/skills/doctor/SKILL.md)
      while IFS= read -r line; do
        if [[ $line == '$access '* ]]; then
          if $access_check; then print -r -- "${line#* }"; fi
        elif [[ $line == '$checks' ]]; then print -r -- "${checks% }"; else print -r -- "$line"; fi
      done < "$assets/doctor/SKILL.md.in" ;;
    .agents/skills/doctor/*) cat "$assets/${1#.agents/skills/}" ;;
  esac
}

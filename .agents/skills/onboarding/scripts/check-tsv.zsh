#!/bin/zsh -f
# Check the shape of a TSV with one header and one physical line per record.
set -eu
setopt extended_glob
if [[ $# != 3 || ! -f $1 || ! -r $1 || $2 != [1-9][0-9]# || $3 != (0|[1-9][0-9]#) ]]; then
  print -ru2 -- 'Укажите файл TSV, число столбцов и ожидаемое число строк данных.'
  exit 2
fi
/usr/bin/awk -F '\t' -v columns="$2" -v rows="$3" '
  NF != columns {
    printf "Строка %d: полей %d, ожидалось %d. Проверьте разделители.\n", NR, NF, columns > "/dev/stderr"
    invalid = 1
  }
  END {
    if (NR == 0) {
      print "Отчёт пуст, ожидался заголовок." > "/dev/stderr"
      exit 1
    }
    if (NR - 1 != rows) {
      printf "Строк данных %d, ожидалось %d. Заголовок в ROWS не входит. Сверьте число записей с входом и повторите проверку.\n", NR - 1, rows > "/dev/stderr"
      invalid = 1
    }
    if (invalid) exit 1
    printf "TSV: %d столбцов, %d строк данных.\n", columns, rows
  }
' < "$1"

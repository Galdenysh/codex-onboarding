---
name: project-architect
description: Выбор расположения и структуры самостоятельного проекта перед созданием или при продолжении работы.
---
При прерванной работе с согласованным spec.json сразу запусти [восстановление](scripts/resume.zsh). Скрипт сам проверяет состояние и добавляет только отсутствующие стандартные файлы. Затем создай недостающие предметные навыки и обработчики, выполни задание и аудит. Без spec.json начни с инспектора ниже.

```zsh
zsh -f .agents/skills/project-architect/scripts/resume.zsh "$DEST"
```

Если пользователь уже выбрал путь, сразу проверь [состояние проекта](scripts/inspect-project.zsh). DEST — согласованный абсолютный путь. Из корня онбордера выполни

```zsh
zsh -f .agents/skills/project-architect/scripts/inspect-project.zsh "$DEST"
```

Действуй по [таблице состояний](references/resume.md). При empty продолжай в этой папке, при partial добавляй только недостающее. Не применяй проверку свободного имени к существующему проекту.

Ссылки на шаблоны заданы относительно папки навыка. Для partial инспектор выводит абсолютные пути источников и назначений. Проверяй их из корня онбордера, даже если в дочерней папке ещё нет .agents. Для каждой команды явно указывай рабочий каталог.

```zsh
ls -R .agents/skills/project-architect/assets/doctor
```

Если путь ещё не выбран, предложи новый через [подбор папки](scripts/destination.zsh). Замени имя по смыслу задачи. При необходимости передай родительский каталог вторым аргументом. Согласуй путь по [примеру диалога](examples/location.md), затем проверь состояние как выше.

```zsh
zsh -f .agents/skills/project-architect/scripts/destination.zsh reviews-automation
```

## Создание и проверка

После функциональной проверки самостоятельного проекта примени [version-control](../version-control/SKILL.md) для проверки границ Git и подготовки локальной истории.

При missing или empty для одного локального обработчика на zsh используй [генератор локального проекта](../onboarding/scripts/local.zsh). Он сам создаст ТЗ и выведет команды проверки и сохранения. Для остальных новых проектов сохрани согласованный JSON вне папки назначения. SPEC — путь к этому файлу. См. [формат ТЗ](references/spec.md). Команда ниже проверит снимок ТЗ через [аудит](scripts/audit.zsh) до записи в DEST, затем добавит только стандартные файлы.

```zsh
zsh -f .agents/skills/project-architect/scripts/resume.zsh --new "$SPEC" "$DEST"
```

При конфликте остановись. Не заменяй пользовательские файлы. Сверь [правила](assets/AGENTS.md.in) и исключения .gitignore с задачей. После прерывания можно повторить ту же команду с неизменённым ТЗ.

При наличии встроенного `$skill-creator` используй его для разработки и проверки навыков. Для каждого имени из skills создай .agents/skills/ИМЯ/SKILL.md с однострочными name и description в YAML-заголовке и конкретными действиями по steps. Сверь [стандарт ссылок](references/skill-standards.md). Не инициализируй существующие каталоги повторно.

Проверь собранный скриптом doctor по [шаблону](assets/doctor/SKILL.md.in). Проверь [скрипт](assets/doctor/scripts/check.zsh), [справочник по файлам](assets/doctor/references/files.md) и [пример](assets/doctor/examples/retry.md). Проверь применимые справочники [Python](assets/doctor/references/python.md), [MCP](assets/doctor/references/mcp.md) и [Google Sheets](assets/doctor/references/googleSheets.md). Вместо $checks должны быть прямые ссылки на добавленные справочники или пустая строка. Не копируй сам файл .in. Подключения оформляй по [integrations](../integrations/SKILL.md).

Из корня онбордера проверь проект. Аудит включает [проверку ссылок](scripts/validate-links.zsh). После исправлений повтори проверку. Для старого проекта зафиксируй различия без автоматической перезаписи.

```zsh
zsh -f .agents/skills/project-architect/scripts/audit.zsh "$DEST"
```

## Проверка онбордера

После изменений навыков самого онбордера запусти [проверку достижимости](scripts/verify.zsh) из его корня. Для дочернего проекта используй аудит выше.

```zsh
zsh -f .agents/skills/project-architect/scripts/verify.zsh .
```

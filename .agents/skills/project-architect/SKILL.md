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

Для нового проекта проверь подготовленный JSON до записи. SPEC — путь к спецификации. Из корня онбордера запусти [аудит](scripts/audit.zsh).

```zsh
zsh -f .agents/skills/project-architect/scripts/audit.zsh --spec "$SPEC"
```

Только для missing после проверки пути и ТЗ создай конечный каталог командой mkdir без -p. Первым сохрани spec.json. При конфликте остановись. Не заменяй пользовательские файлы. Подготовь STATUS.md, acceptance.md и .gitignore для секретов, .venv, .codex и результатов. Оформи [правила](assets/AGENTS.md), заменив $goal целью, а $skills относительными Markdown-ссылками на навыки.

При наличии встроенного `$skill-creator` используй его для разработки и проверки навыков. Для каждого имени из skills создай .agents/skills/ИМЯ/SKILL.md с однострочными name и description в YAML-заголовке и конкретными действиями по steps. Сверь [стандарт ссылок](references/skill-standards.md). Не инициализируй существующие каталоги повторно.

Создай самостоятельный doctor по [шаблону](assets/doctor/SKILL.md.in). Скопируй [скрипт](assets/doctor/scripts/check.zsh), [справочник по файлам](assets/doctor/references/files.md) и [пример](assets/doctor/examples/retry.md), сохраняя структуру каталогов. Добавь применимые справочники [Python](assets/doctor/references/python.md), [MCP](assets/doctor/references/mcp.md) и [Google Sheets](assets/doctor/references/googleSheets.md). Замени $checks прямыми ссылками на добавленные справочники или пустой строкой. Не копируй сам файл .in. Подключения оформляй по [integrations](../integrations/SKILL.md).

Из корня онбордера проверь проект. Аудит включает [проверку ссылок](scripts/validate-links.zsh). После исправлений повтори проверку. Для старого проекта зафиксируй различия без автоматической перезаписи.

```zsh
zsh -f .agents/skills/project-architect/scripts/audit.zsh "$DEST"
```

## Проверка онбордера

После изменений навыков самого онбордера запусти [проверку достижимости](scripts/verify.zsh) из его корня. Для дочернего проекта используй аудит выше.

```zsh
zsh -f .agents/skills/project-architect/scripts/verify.zsh .
```

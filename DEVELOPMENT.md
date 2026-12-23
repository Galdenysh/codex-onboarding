# Разработка Codex Onboarding

## Как устроена работа

- [onboarding](.agents/skills/onboarding/SKILL.md) переводит задачу в спецификацию и координирует приёмку. Есть [пример ТЗ](.agents/skills/onboarding/examples/reviews.json).
- [environment](.agents/skills/environment/SKILL.md) проверяет и при необходимости готовит Python через Homebrew и uv. Для локального проекта без Python достаточно инструментов, которые нужны самой задаче и аудиту.
- [project-architect](.agents/skills/project-architect/SKILL.md) отвечает за папку и структуру. Агент создаёт файлы, используя встроенный skill-creator при его наличии. Скрипты проверяют ТЗ, ссылки и структуру.
- [integrations](.agents/skills/integrations/SKILL.md) сопоставляет подключения с [реестром](.agents/skills/integrations/assets/registry.json). План MCP остаётся отключённым. Реальный доступ проверяется отдельно.
- [doctor](.agents/skills/doctor/SKILL.md) помогает установить причину сбоя. Дочерний проект получает собственный навык диагностики.
- [version-control](.agents/skills/version-control/SKILL.md) подготавливает локальную историю и описывает сохранение и восстановление рабочей версии.

## Проверки для разработчика

Из корня онбордера в zsh запустите изолированные тесты и проверку примера. Скрипты используют штатные средства macOS, включая plutil. Тесты установки имитируют Homebrew и uv.

```zsh
(
  set -e
  for test_file in .agents/skills/*/tests/*.zsh; do
    zsh -f "$test_file"
  done
  zsh -f .agents/skills/project-architect/scripts/audit.zsh --spec .agents/skills/onboarding/examples/reviews.json
)
```

Для существующего проекта передайте аудитору абсолютный путь в DEST.

```zsh
zsh -f .agents/skills/project-architect/scripts/audit.zsh "$DEST"
```

Аудит работает только на чтение. Он проверяет структуру, однострочные Markdown-ссылки, заголовки навыков, декларации MCP в JSON-синтаксисе YAML и отключённый план в формате из integrations. Соответствие предметной логики ТЗ, реальные права и результаты работы проверяются при приёмке.

[План разработки и критерии приёмки](TASKS.md)

## Достижимость инструкций

После изменения навыков запустите из корня онбордера

```zsh
zsh -f .agents/skills/project-architect/scripts/verify.zsh .
```

[Verify](.agents/skills/project-architect/scripts/verify.zsh) находит навыки по каталогам, проверяет однострочные name и description, наличие инструкций и пути из AGENTS.md и onboarding. Допускаются косвенные ссылки. Возврат через AGENTS.md при обходе из onboarding не учитывается. Циклы в графе инструкций, битые ссылки и недостижимые файлы в scripts, references, examples и assets дают ненулевой код выхода.

Используется [формат ссылок проекта](.agents/skills/project-architect/references/skill-standards.md). Тесты запускаются отдельно. Шаблоны в assets проверяются как цели ссылок, их внутренние пути проверяются после развёртывания. Статический обход не проверяет выбор навыка моделью, внешние адреса или якоря.

## Продолжение после прерывания

Укажите абсолютный путь к проекту в `DEST`. Из корня онбордера запустите инспектор.

```zsh
zsh -f .agents/skills/project-architect/scripts/inspect-project.zsh "$DEST"
```

[Инспектор](.agents/skills/project-architect/scripts/inspect-project.zsh) ничего не записывает. Первая строка стандартного вывода при успехе содержит missing, empty, partial или structured. Для partial далее идут отсутствующие файлы. Подсказки и причины остановки выводятся отдельно. Код 2 требует проверки человеком или агентом до записи. Подробности в [таблице состояний](.agents/skills/project-architect/references/resume.md).

Без истории Git инспектор не определяет, кто изменил файл. Существующие файлы сохраняются. Проверка структуры не подтверждает наличие всей бизнес-логики или работоспособность зависимостей.

Для частичного проекта после сверки spec.json с запросом пользователя доступно [восстановление стандартных файлов](.agents/skills/project-architect/scripts/resume.zsh).

```zsh
zsh -f .agents/skills/project-architect/scripts/resume.zsh "$DEST"
```

Команда добавляет только отсутствующие документы каркаса, .gitignore и ресурсы doctor. Предметные навыки, интеграции, проверка результата и обновление статуса остаются за агентом. Основная модель независимой приёмки — GPT-6 Luna (Medium).

## Создание по согласованному ТЗ

Подготовьте [спецификацию](.agents/skills/project-architect/references/spec.md) вне целевой папки. Укажите путь к этому файлу в `SPEC`, а абсолютный путь к новой или пустой папке в `DEST`. При необходимости скрипт создаст недостающие родительские папки.

```zsh
zsh -f .agents/skills/project-architect/scripts/resume.zsh --new "$SPEC" "$DEST"
```

Команда проверяет копию спецификации до записи в DEST. После прерывания можно повторить команду с тем же ТЗ. Если spec.json уже существует, его содержимое должно побайтово совпадать с переданным файлом. При расхождении запись останавливается для сверки.

## Сборка выпуска

Для локальной сборки запустите команду из корня репозитория. `HEAD` означает текущий коммит. Сборщик берёт файлы и список поставки из указанного коммита. Последний аргумент — существующая папка для архива.

```zsh
zsh -f scripts/build-release.zsh HEAD v0.1.1 /private/tmp
```

Список файлов поставки задан в [release-files.txt](scripts/release-files.txt). Если в пакет нужен новый файл, добавьте его в список. Результат — `/private/tmp/codex-onboarding-v0.1.1-macos.zip` с рабочими файлами и одним исходным коммитом для восстановления. Сборщик запускает `verify` до упаковки и после распаковки.

## Сборка и публикация одной командой

Сохраните изменения и отправьте выбранный коммит на GitHub. Войдите в GitHub CLI через `gh auth login`, если вход ещё не выполнен. Для публикации выполните из корня репозитория команду ниже с новым номером версии. Она включает сборку ZIP.

```zsh
zsh -f scripts/publish-release.zsh HEAD v0.1.1 /private/tmp Galdenysh/codex-onboarding
```

Скрипт привяжет тег к выбранному коммиту, загрузит ZIP в черновик и скачает вложение обратно. Если файлы совпадут побайтно, скрипт опубликует пробный выпуск и выведет прямую ссылку на ZIP. Для скачивания из приватного репозитория получателю нужен доступ к нему.

## Публикация готового ZIP

Если вы уже собрали ZIP локально, используйте тот же коммит, номер версии и папку, что и при сборке.

```zsh
zsh -f scripts/publish-release.zsh --from-zip HEAD v0.1.1 /private/tmp Galdenysh/codex-onboarding
```

Если `HEAD` изменился после сборки, укажите исходный коммит вместо `HEAD`. Скрипт проверит рабочие файлы, локальную историю и номер версии в архиве, затем загрузит этот ZIP. Локальный архив сохранится.

Если загрузка или проверка завершилась ошибкой, проверьте состояние выпуска. Скрипт сохраняет локальный ZIP и защищает существующий выпуск и архив от перезаписи.

```zsh
gh release view v0.1.1 --repo Galdenysh/codex-onboarding
```

После самостоятельной приёмки переведите этот же выпуск в обычный. Вложение останется прежним.

```zsh
gh release edit v0.1.1 --prerelease=false --repo Galdenysh/codex-onboarding
```

## Пробный плагин для Codex Desktop

Локальный каталог собирается из текущих файлов поставки. В пакет входят те же шесть навыков и их ресурсы. Манифесты плагина и каталога лежат в `scripts/plugin`. Для пилота используется совместимый формат Codex, который сохраняет существующие пути навыков.

```zsh
pilot_parent=$(mktemp -d /private/tmp/codex-onboarding-pilot.XXXXXXXX)
zsh -f scripts/build-plugin.zsh "$pilot_parent/marketplace"
```

Откройте ссылку из вывода в Codex Desktop и установите плагин **«Онбординг для macOS»**. Запустите настройку плагина, если приложение её предложит. Опишите задачу своими словами в локальном чате в режиме «Этот компьютер» вне репозитория разработки. Сверьте результат и повторный запуск. Нажмите выданную агентом ссылку **«Открыть в Codex»** и убедитесь, что она открывает созданную папку проекта.

Папку каталога сохраняйте до окончания проверки. Для обновления пилота соберите его в новой папке и откройте ссылку на новый каталог.

## Пакет для публичного каталога

Соберите отдельный ZIP с навыками и метаданными Desktop only. Версия и карточка плагина заданы в `scripts/plugin/submission.json`.

```zsh
submission_parent=$(mktemp -d /private/tmp/codex-onboarding-submission.XXXXXXXX)
zsh -f scripts/build-plugin.zsh --submission "$submission_parent/package"
```

Загрузите получившийся `codex-onboarding-plugin-v<версия>.zip` в [портал OpenAI Platform](https://platform.openai.com/plugins) под подтверждённым профилем разработчика. После проверки опубликуйте одобренный пакет. Пользовательская приёмка проводится после публикации.

## Каталог плагина на GitHub

Codex загружает ветку [marketplace](https://github.com/Galdenysh/codex-onboarding/tree/marketplace), читает `.agents/plugins/marketplace.json` и берёт пакет из `plugins/codex-onboarding`. Для первой установки в Codex Desktop откройте **Plugins → Add plugin marketplace**. В **Source** укажите `https://github.com/Galdenysh/codex-onboarding.git`, в **Git ref** — `marketplace`. Поле **Sparse paths** оставьте пустым. Для приватного репозитория Codex должен иметь доступ на чтение. Если HTTPS запрашивает вход, используйте `git@github.com:Galdenysh/codex-onboarding.git` с уже настроенным SSH-ключом GitHub.

Для обновления увеличьте `version` в `scripts/plugin/submission.json`, проверьте и сохраните изменения в `main`. Из корня репозитория соберите пакет и обновите его в отдельной временной копии ветки:

```zsh
marketplace_work=$(mktemp -d /private/tmp/codex-marketplace-update.XXXXXXXX) &&
  zsh -f scripts/build-plugin.zsh --submission "$marketplace_work/build" &&
  git clone --single-branch --branch marketplace \
    git@github.com:Galdenysh/codex-onboarding.git "$marketplace_work/catalog" &&
  rsync -a --delete "$marketplace_work/build/codex-onboarding/" \
    "$marketplace_work/catalog/plugins/codex-onboarding/" &&
  git -C "$marketplace_work/catalog" diff --check &&
  git -C "$marketplace_work/catalog" status --short
```

Сверьте изменения. Затем в том же терминале сохраните новый пакет и отправьте ветку на GitHub:

```zsh
git -C "$marketplace_work/catalog" add -- plugins/codex-onboarding &&
  git -C "$marketplace_work/catalog" diff --cached --check &&
  git -C "$marketplace_work/catalog" commit -m 'Обновить плагин онбординга' &&
  git -C "$marketplace_work/catalog" push origin marketplace
```

В Codex Desktop обновите уже подключённый каталог и проверьте номер плагина. Выпуск ZIP в GitHub Releases обновляется отдельной командой.

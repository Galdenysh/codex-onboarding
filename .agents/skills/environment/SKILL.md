---
name: environment
description: Проверка и подготовка окружения онбордера на macOS через Homebrew и uv.
---
Из корня онбордера запусти [проверку](scripts/check.zsh).

```zsh
zsh -f .agents/skills/environment/scripts/check.zsh
```

При uv_missing или python_missing объясни изменения и выполни [установку](scripts/install.zsh) в пределах разрешений.

```zsh
zsh -f .agents/skills/environment/scripts/install.zsh
zsh -f .agents/skills/environment/scripts/check.zsh
```

При других ошибках примени [doctor](../doctor/SKILL.md). Зависимости дочернего проекта проверяются отдельно. См. [команды](references/commands.md) и [пример повторного запуска](examples/retry.md).

[Изолированные тесты](tests/run.zsh) запускаются из корня онбордера.

```zsh
zsh -f .agents/skills/environment/tests/run.zsh
```

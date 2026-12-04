# Gamemode для Noctalia

Небольшой плагин для [Noctalia](https://noctalia.dev/), который добавляет плитку
**Gamemode** на главную вкладку **Центра управления** (Control Center → Home).

Поддерживает **Hyprland** и **Umbriel** (композитор определяется автоматически).

- **Левый клик** — включить тиринг для полноэкранных приложений.
- **Правый клик** — перечитать текущее состояние композитора и обновить плитку.
- Повторный левый клик — выключить тиринг.

Плагин **не отключает и не меняет эффекты композитора**: анимации, тени, размытие,
прозрачность и всё остальное остаётся как есть.

Репозиторий: https://github.com/h4ze404/tearing_noctalia

## Структура репозитория

Это репозиторий-источник плагинов Noctalia. Каждый плагин лежит в отдельной
папке, имя которой совпадает с частью ID после слеша. Для `h4ze404/gamemode`
это папка [`gamemode/`](gamemode/).

```text
.
├── README.md              # этот файл: описание и установка
├── catalog.toml           # каталог плагинов для Noctalia
├── LICENSE                # лицензия MIT
└── gamemode/
    ├── plugin.toml        # манифест плагина
    ├── shortcut.luau      # логика плитки в Центре управления
    └── README.md          # описание плагина (показывается в магазине)
```

## Требования

- Noctalia v5.x с plugin API **24 или новее** (проверено на v5.6.0).
- Один из композиторов:
  - **Hyprland 0.57+** с Lua-конфигурацией (`hyprctl` в `PATH`; используется `hyprctl eval`).
  - **Umbriel** (`umbriel` в `PATH`; используется `umbriel config set/get`).

## Установка с GitHub

### 1. Если раньше плагин стоял локально — удалите старую копию

Локальная копия в `~/.local/share/noctalia/plugins/` имеет более высокий
приоритет, чем git-источник. Пока она есть, обновления с GitHub не будут
применяться.

```sh
noctalia msg plugins disable h4ze404/gamemode
rm -rf ~/.local/share/noctalia/plugins/gamemode
```

### 2. Добавьте репозиторий как источник

```sh
noctalia msg plugins source add tearing-noctalia git https://github.com/h4ze404/tearing_noctalia.git
```

### 3. Включите плагин

```sh
noctalia msg plugins enable h4ze404/gamemode
```

### 4. Добавьте плитку на главную вкладку Центра управления

В файле `~/.config/noctalia/config.toml`:

```toml
[[control_center.shortcuts]]
type = "h4ze404/gamemode:toggle"
```

Если у вас уже есть другие плитки, просто добавьте эту в список. Плиток на
главной вкладке — максимум 6 штук.

### 5. Перезагрузите конфиг

```sh
noctalia msg config-reload
```

Всё то же самое можно сделать через графический интерфейс:
**Настройки → Плагины → Добавить источник**, включить плагин, затем
**Настройки → Центр управления** и добавить ярлык.

## Как пользоваться

Нажмите на часы на панели → вкладка **Home** → плитка **Gamemode Off/On**.

Плитка при загрузке считывает реальное состояние композитора, поэтому не
сбивается после перезапуска.

## Обновление

```sh
noctalia msg plugins update tearing-noctalia
```

## Локальная разработка

Если хотите тестировать прямо из папки на диске:

```sh
noctalia msg plugins source add my-dev path ~/dev/noctalia-gamemode
noctalia msg plugins enable h4ze404/gamemode
```

Изменения в `.luau` подхватываются автоматически (горячая перезагрузка), а
изменения в `plugin.toml` требуют перезагрузки конфига.

## Удаление

```sh
noctalia msg plugins disable h4ze404/gamemode
noctalia msg plugins source remove tearing-noctalia
```

Если плитка больше не нужна, уберите из конфига блок:

```toml
[[control_center.shortcuts]]
type = "h4ze404/gamemode:toggle"
```

## Важно про тиринг

Тиринг работает только когда окно действительно полноэкранное и поверх
него ничего нет: ни панели, ни уведомлений, ни других окон. Если панель
Noctalia мешает тирингу, скройте её отдельно, например:

```sh
noctalia msg bar-hide
```

Плагин намеренно этого не делает — он только переключает тиринг.

## Лицензия

MIT — см. [LICENSE](LICENSE).

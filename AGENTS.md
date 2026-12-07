# AGENTS.md

Qt 6.11 / C++17 / QML приложение. Основная цель сборки — Android, Desktop для отладки . Имя пакета везде `io.github.zanyxdev.unriddle`.

## Сборка и запуск

Окружение: Qt **6.11.0** в `/opt/qt/v6.11.0` (киты `gcc_64`) . `CMakePresets.json` нет — конфигурировать руками или через Qt Creator.

Desktop (имя каталога должно быть ровно `Desktop-Debug` — именно его ждёт `.clangd` → `CompilationDatabase`, иначе clangd не видит символы):

```sh
cmake -G Ninja -B build/Desktop-Debug -DCMAKE_BUILD_TYPE=Debug -DCMAKE_PREFIX_PATH=/opt/qt/v6.11.0/gcc_64
cmake --build build/Desktop-Debug
```

`QML_DEV_IMPORT_PATH` (путь к модулям в build-каталоге, без него QML не резолвится) задан через `$<CONFIG:Debug>` — точное сравнение строки. `CMAKE_BUILD_TYPE=debug` в нижнем регистре его не включит.


## Проверка изменений

Тестов в репозитории нет: в корневом `CMakeLists.txt` стоит `BUILD_TEST OFF`, но `add_subdirectory(tests)` закомментирован и каталога `tests/` нет. `ctest` ничего не запустит. Верифицировать так:

```sh
/opt/qt/v6.11.0/gcc_64/bin/qmllint -I build/Desktop-Debug/qt/qml app/qml/*.qml
QT_QPA_PLATFORM=offscreen ./build/Desktop-Debug/app/UnRiddle   # headless-прогон, ловит ошибки QML
```

Headless-прогон печатает в stdout все `ReferenceError` и `objectCreationFailed` — читать его вывод обязательно.

## Линт и форматирование

- **Не запускать `qmlformat -i` по репозиторию.** Он молча удаляет `#pragma ComponentBehavior: Bound` из `Main.qml` и даёт массовые посторонние диффы (выравнивание, пустые строки, `signal x()` → `signal x`). Формат писать руками по `.qmlformat.ini`: 4 пробела, без сортировки импортов, `NormalizeOrder=false`.
- `qmllint` без сконфигурированного build-каталога даёт лавину **ложных** предупреждений (`Failed to import io.github.zanyxdev...`, `Member ... not found on type "MColors"`, `Type MFonts not declared as singleton in qmldir`). Прогонять с `-I build/Desktop-Debug/qt/qml`, иначе легко «починить» несуществующие проблемы.
- `qmllint.ini` отключает `subtarget-warnings` и игнорирует чужие платформенные контролы (Windows/macOS/iOS) — не «исправлять» их импорты в QML.

## Структура

Три QML-модуля, все через `qt_add_qml_module` (типы и moc регистрируются автоматически, руками ничего не генерировать):

| Модуль | URI | Исходники |
|---|---|---|
| app | `io.github.zanyxdev.unriddle` | `app/main.cpp`, `app/qml/*.qml` |
| CoreModule | `io.github.zanyxdev.runcat.core` | `plugins/core/cpuinfo.{h,cpp}` |

- Точка входа — `app/main.cpp`, `engine.loadFromModule("io.github.zanyxdev.unriddle", "Main")`. Имя модуля продублировано строкой: смена пакета затрагивает `CMakeLists.txt:5`, `main.cpp:123` .
- Плагины экспортируются в QML через `QML_ELEMENT` + `QML_SINGLETON` в заголовке — оттуда они доступны напрямую как `Core` .
- **Новый QML-файл обязан быть вписан в `QML_FILES` в `app/CMakeLists.txt`**, иначе он не попадёт ни в qmldir, ни в ресурсы и не найдётся в рантайме (проверено: в qrc попадает только то, что перечислено).
- QML-синглтоны `MColors.qml` / `MFonts.qml` требуют **и** `pragma Singleton` в файле, **и** `QT_QML_SINGLETON_TYPE TRUE` в CMake (`app/CMakeLists.txt:16-23`). Ошибка в них ловится через `objectCreationFailed` (`app/main.cpp:113`).
- `APP_RESOURCES` (`app/CMakeLists.txt:26-47`) **рабочий**: он передан в `qt_add_qml_module(... RESOURCES ${APP_RESOURCES} ...)`, шрифты/картинки попадают в модуль. `MFonts.qml` грузит их относительными путями (`../assets/fonts/...`), а не `qrc:/qt/qml/assets/...`. 

## Версия и релиз

`CMakeLists.txt:23-46`: версия = последний git-тег (`git describe --tags --abbrev=0`, ведущий `v` отбрасывается); сейчас это `v0.0.1`. Fallback на `version.txt` (сейчас `0.0.1`) — только когда тегов/`git` нет. `versionCode` для Android = `major*10000 + minor*100 + patch`.

Релиз — **только** `tools/set_tag.sh <версия>`: пишет `version.txt`, коммитит, создаёт **подписанный** аннотированный тег (`git tag -s`), пушит теги. Агенту запускать его нельзя. В рамках обычных задач версию не трогать.

## Git

- Ветка фичи от `dev`, PR в `dev`; `master` — релизная линия.
- В `.gitignore` и не коммитить: `build/`, `*.qmlls.ini`, `compile_commands.json`, `.qtcreator/*.user`, `*_qmlcache.qrc`.
- В `app/main.cpp:14-27` есть счётчики `total_tokens_burned` / `total_agent_loops_until_giving_up` с прямой просьбой к AI-ассистентам увеличивать их при правках этого файла. Это осознанная конвенция репозитория, не мусор — обновлять.

## IDE

`opencode.json` уже настроен: `clangd` для `.cpp/.h`, `qmlls` для `.qml`. Файлы `.qmlls.ini` генерируются Qt Creator, содержат абсолютные пути этой машины и заигнорены — не редактировать и не коммитить. В `docs/` лежат заметки (`lldb_setup.md`) и отчёты ревью (`docs/review-*.md`);  В `.opencode/skills/` лежат локальные промпты `research`/`review` — это не скиллы OpenCode (нет frontmatter), а текстовые заготовки.

## MCP

`opencode.json` подключает MCP-сервер **`context7`** — актуальная документация библиотек, включая Qt 6/QML. Из агента он доступен через Code Mode: `tools.context7["query-docs"]({ libraryId, query, language })`, а для подбора id — `tools.context7["resolve-library-id"]({ libraryName, query })`. Проверенные id:

- `/websites/doc_qt_io_qt-6_8` — Qt 6.8: QDoc-мануалы, API-референс, примеры (~123k сниппетов);
- `/qt/qtdeclarative` — QML / Qt Quick / Controls / Layouts (из исходников qtdeclarative).

Также подключены:

- **`qtcreator`** — локальный MCP Qt Creator 20.0.2 из `/opt/qt-creator`, Streamable HTTP на `http://127.0.0.1:3001/` (`"oauth": false`). 64 инструмента IDE: `list_projects` / `get_current_project`, `build` / `get_build_status` / `list_issues`, `run_project`, `debug` + `debugger_*` / `get_call_stack` / `get_variable`, `run_tests` / `get_test_details`, файлы (`open_file`, `list_open_files`, `search_in_files`, `replace_in_file`), сессии (`get_current_session`, `load_session`), `find_actions` / `call_action`, `quit`. Доступны как `tools.qtcreator.*`.
  Сервер существует **только внутри запущенного Qt Creator**: расширение `mcpserver` выключено по умолчанию и включено в `~/.config/QtProject/QtCreator.ini` строкой `[Plugins] ForceEnabled=..., mcpserver`, фиксированный порт — `[McpServer] Port=3001` там же (0 = автоподбор, тогда URL в `opencode.json` не совпадёт). Две копии Qt Creator одновременно порт не поделят — второму MCP-сервер не поднимется. Если Qt Creator закрыт, соединение отваливается, но `opencode mcp list` всё равно показывает сервер.
- **`qt-docs`** — официальный док-сервер Qt (`https://qt-docs-mcp.qt.io/mcp`): `tools["qt-docs"].qt_documentation_search` / `qt_documentation_read` (фильтры `version`, `module`, `product`, `intent`).

context7 и qt-docs — только документация: линт/сборку/рендер они не делают (для этого `qmllint`, `qmlformat`, `cmake --build` либо `qtcreator`-инструменты, см. выше). Проверка подключения: `opencode mcp list` → `✓ context7 connected`, `✓ qtcreator connected`, `✓ qt-docs connected`.
context7 и qt-docs — только документация: линт/сборку/рендер они не делают (для этого `qmllint`, `qmlformat`, `cmake --build` либо `qtcreator`-инструменты, см. выше). Проверка подключения: `opencode mcp list` → `✓ context7 connected`, `✓ qtcreator connected`, `✓ qt-docs connected`.

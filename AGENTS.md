# AGENTS.md

Qt 6.12 / C++17 / QML приложение — игра-головоломка с простой подстановочной шифровкой (simple substitution cipher): текст шифруется, игрок подбирает буквы. Основная цель сборки — Android, Desktop нужен для отладки. Имя пакета везде `io.github.zanyxdev.unriddle`.

## Сборка и запуск

Окружение: Qt **6.12.0** в `/opt/qt/v6.12.0` (киты `gcc_64`), генератор Ninja. `CMakePresets.json` нет — конфигурировать руками или через Qt Creator.

```sh
cmake -G Ninja -B build/Desktop_Debug -DCMAKE_BUILD_TYPE=Debug -DCMAKE_PREFIX_PATH=/opt/qt/v6.12.0/gcc_64
cmake --build build/Desktop_Debug
```

- Имя каталога сборки произвольное (`build/Desktop_Debug`, `build/Desktop_Release`, ...). `.clangd` читает `build/compile_commands.json` — это симлинк на БД **последней** сконфигурированной конфигурации; его пересоздаёт корневой `CMakeLists.txt` (`CMAKE_EXPORT_COMPILE_COMMANDS ON`). После переключения Debug↔Release clangd может потребовать перезапуска LSP.
- `QML_DEV_IMPORT_PATH` (путь к модулям в build-каталоге, без него QML не резолвится) задан в `app/CMakeLists.txt` через `$<CONFIG:Debug>` — точное сравнение строки. `CMAKE_BUILD_TYPE=debug` в нижнем регистре его не включит.
- `tbuild.sh` — Release-сборка с установкой в `deploy/`. Он удаляет `build/*` и не задаёт `CMAKE_PREFIX_PATH`, поэтому Qt должен быть в `PATH`; для отладки им не пользоваться.

## Проверка изменений

Тестов в репозитории нет: в корневом `CMakeLists.txt` стоит `BUILD_TEST OFF`, `add_subdirectory(tests)` закомментирован и каталога `tests/` нет. `ctest` ничего не запустит. Верифицировать так:

```sh
/opt/qt/v6.12.0/gcc_64/bin/qmllint -I build/Desktop_Debug/qt/qml app/qml/*.qml
QT_QPA_PLATFORM=offscreen ./build/Desktop_Debug/app/UnRiddle   # headless-прогон, ловит ошибки QML
```

- `qmllint` даже с `-I` продолжает ругаться на `MColors`/`MFonts` («Member … not found», «Type … not declared as singleton in qmldir»): он линтит исходники, а не сгенерированный qmldir. Это известный шум — не «исправлять».
- Headless-прогон печатает `ReferenceError`, `objectCreationFailed` и `Unable to assign [undefined] to …` — читать обязательно. На текущем HEAD он выдаёт ~390 ошибок `Unable to assign [undefined] to QString` из `CipherBlock.qml` / `Main.qml`: это реальные ошибки биндинга ролей модели, а не шум. Любое `Unable to assign` считать дефектом.

## Линт и форматирование

- **Не запускать `qmlformat -i` по репозиторию.** Он молча удаляет `#pragma ComponentBehavior: Bound` из `Main.qml` и даёт массовые посторонние диффы (выравнивание, пустые строки, `signal x()` → `signal x`). Формат писать руками по `.qmlformat.ini`: 4 пробела, без сортировки импортов, `NormalizeOrder=false`. Файла `qmllint.ini` в репозитории нет.
- `.qmlls.ini` генерируются Qt Creator (`QT_QML_GENERATE_QMLLS_INI ON`), содержат абсолютные пути машины и заигнорены — не редактировать и не коммитить.

## Структура

Три QML-модуля, все через `qt_add_qml_module` (типы и moc регистрируются автоматически, руками ничего не генерировать):

| Модуль | URI | Исходники |
|---|---|---|
| app | `io.github.zanyxdev.unriddle` | `app/main.cpp`, `app/qml/*.qml` |
| CoreModule | `io.github.zanyxdev.unriddle.core` | `plugins/core/core.{h,cpp}` |
| AndroidUtilsModule | `io.github.zanyxdev.unriddle.androidutils` | `plugins/androidutils/androidutils.{h,cpp}` |

- Точка входа — `app/main.cpp`, `engine.loadFromModule("io.github.zanyxdev.unriddle", "Main")`. Имя пакета продублировано строкой: смена пакета затрагивает `CMakeLists.txt:11` и `app/main.cpp:124`.
- Плагины экспортируются в QML через `QML_ELEMENT` + `QML_SINGLETON` в заголовке — оттуда доступны напрямую как `Core` и `AndroidUtils`. `AndroidUtils` создаётся фабрикой `create(QQmlEngine*, QJSEngine*)` со статическим указателем, `Core` — обычным конструктором. `Core` сейчас в QML не используется (импорт в `Main.qml` лишний).
- **Новый QML-файл обязан быть вписан в `QML_FILES` в `app/CMakeLists.txt`**, иначе он не попадёт ни в qmldir, ни в ресурсы и не найдётся в рантайме. Сейчас `Main/MColors/MFonts` идут через переменную `QML_FILES`, а `KeyButton/CipherBlock/CipherModel` — тремя отдельными аргументами `QML_FILES` в `qt_add_qml_module`; при добавлении файла придерживайтесь одного стиля.
- QML-синглтоны `MColors.qml` / `MFonts.qml` требуют **и** `pragma Singleton` в файле, **и** `QT_QML_SINGLETON_TYPE TRUE` в CMake (`app/CMakeLists.txt:10-14`). Ошибка в них ловится через `objectCreationFailed` (`app/main.cpp:86-91`).
- Ассеты регистрируются отдельным `qt_add_resources(... PREFIX "/assets" BASE ../assets)` (`app/CMakeLists.txt:31-51`), а не через `RESOURCES` у `qt_add_qml_module`. В QML пути абсолютные: `qrc:/assets/fonts/...`, `qrc:/assets/images/...` (см. `MFonts.qml`). Из пяти шрифтов реально используются `nokia-sans-condensed-regular.ttf` и `681-font.otf`.

## i18n

`qt_add_translations` подключён (`app/CMakeLists.txt:53-58`), но в рантайме переводы не работают: в `main.cpp` нет `QTranslator`, а `.ts` — остатки другого проекта (одно пустое сообщение от «RunCat»). Переключатель языка в UI меняет только алфавит клавиатуры и источник фраз, но не пересобирает шифр. Не считать i18n готовым.

## Android

- Манифест `app/android/AndroidManifest.xml` — шаблон Qt: плейсхолдеры `-- %%INSERT_*%% --` подставляет androiddeployqt, руками не заменять. `versionCode` = `major*10000 + minor*100 + patch` (`CMakeLists.txt:52-71`).
- В манифесте **нет ни одного `<uses-permission>` и нет `<service>`**. Код `AndroidUtils` при этом использует `POST_NOTIFICATIONS`, `FOREGROUND_SERVICE`, `BLUETOOTH_CONNECT` (API 31+), `ACCESS_WIFI_STATE` и запускает `.NearbyConnectionService` — без записей в манифесте это падает. При доработке Android-функций манифест обновлять вместе с кодом.
- Каталога `app/android/src` нет, `MainActivity` отсутствует: JNI-вызов `MainActivity.setQtRendered` в `AndroidUtils::hideSplashScreen()` на устройстве не сработает. Для сплэша использовать нативный `QNativeInterface::QAndroidApplication::hideSplashScreen()`.
- Имя приложения в `app/android/res/values/strings.xml` до сих пор шаблонное (`My New Android App`), есть `values-en` / `values-ru`.
- `.gradle` подключает `androidx.core:core`; `resConfigs = "en", "ru"`.

## Версия и релиз

`CMakeLists.txt:26-73`: версия = последний git-тег (`git describe --tags --abbrev=0`, ведущий `v` отбрасывается), иначе fallback на `version.txt`. **Тегов в репозитории сейчас нет**, поэтому реально используется `version.txt` = `0.0.10`, и `git describe` при конфигурации падает (это ожидаемо, ERROR_QUIET).

Релиз — **только** `tools/ci/set_tag.sh <версия>`: пишет `version.txt`, коммитит, создаёт **подписанный** аннотированный тег (`git tag -s -a`) и пушит теги (`git push --tags`; сам коммит в ветку не пушится). Агенту запускать нельзя. В обычных задачах версию не трогать.

## Git

- Ветки: `main` — релизная линия, `dev` — интеграция, текущая рабочая — `qt6_migration`. Ветка фичи от `dev`, PR в `dev`.
- В `.gitignore` и не коммитить: `build/`, `*.qmlls.ini`, `compile_commands.json`, `.qtcreator/*.user`, `*_qmlcache.qrc`, `*.qm`, `doc/` (паттерн `*doc`).
- В `app/main.cpp` нет счётчиков `total_tokens_burned` / `total_agent_loops_until_giving_up` — соответствующие договорённости в репозитории больше не действуют.

## IDE и документация

- `opencode.json` настроен: `clangd` для `.cpp/.h`, `qmlls` для `.qml`. `.clangd` указывает на `build/compile_commands.json` (см. «Сборка и запуск»), поэтому имя каталога сборки не важно.
- `doc/` (в `.gitignore`) — локальные заметки (`lldb_setup.md`). Отчёты ревью класть в `docs/` — этот каталог не игнорируется, но пока не создан. В `.opencode/skills/` лежат локальные промпты `research`/`review` — это не скиллы OpenCode (нет frontmatter), а текстовые заготовки.

## MCP

`opencode.json` подключает MCP-сервер **`context7`** — актуальная документация библиотек, включая Qt 6/QML. Из агента он доступен через Code Mode: `tools.context7["query-docs"]({ libraryId, query, language })`, а для подбора id — `tools.context7["resolve-library-id"]({ libraryName, query })`. Проверенные id:

- `/websites/doc_qt_io_qt-6_8` — Qt 6.8: QDoc-мануалы, API-референс, примеры (~123k сниппетов);
- `/qt/qtdeclarative` — QML / Qt Quick / Controls / Layouts (из исходников qtdeclarative).

Также подключены:

- **`qtcreator`** — локальный MCP Qt Creator из `/opt/qt-creator`, Streamable HTTP на `http://127.0.0.1:3001/` (`"oauth": false`). Инструменты IDE: `list_projects` / `get_current_project`, `build` / `get_build_status` / `list_issues`, `run_project`, `debug` + `debugger_*` / `get_call_stack` / `get_variable`, `run_tests` / `get_test_details`, файлы (`open_file`, `list_open_files`, `search_in_files`, `replace_in_file`), сессии (`get_current_session`, `load_session`), `find_actions` / `call_action`, `quit`. Доступны как `tools.qtcreator.*`.
  Сервер существует **только внутри запущенного Qt Creator**: расширение `mcpserver` выключено по умолчанию и включено в `~/.config/QtProject/QtCreator.ini` строкой `[Plugins] ForceEnabled=..., mcpserver`, фиксированный порт — `[McpServer] Port=3001` там же (0 = автоподбор, тогда URL в `opencode.json` не совпадёт). Две копии Qt Creator одновременно порт не поделят — второму MCP-сервер не поднимется. Если Qt Creator закрыт, соединение отваливается, но `opencode mcp list` всё равно показывает сервер.
- **`qt-docs`** — официальный док-сервер Qt (`https://qt-docs-mcp.qt.io/mcp`): `tools["qt-docs"].qt_documentation_search` / `qt_documentation_read` (фильтры `version`, `module`, `product`, `intent`).

context7 и qt-docs — только документация: линт/сборку/рендер они не делают (для этого `qmllint`, `qmlformat`, `cmake --build` либо `qtcreator`-инструменты, см. выше). Проверка подключения: `opencode mcp list` → `✓ context7 connected`, `✓ qtcreator connected`, `✓ qt-docs connected`.

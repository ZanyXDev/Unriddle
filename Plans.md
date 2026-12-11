# Plans.md — поэтапное устранение недостатков

Документ составлен по результатам ревью HEAD `45d05de` (Qt 6.12.0, Desktop Debug + Android). Проверки: `cmake --build`, `qmllint -I build/Desktop_Debug/qt/qml`, headless-прогон с `QT_QPA_PLATFORM=offscreen`.

- Порядок этапов — от блокеров к инфраструктуре: каждый этап оставляет проект собираемым и запускаемым.
- Один этап = один PR (ветка от `dev`, PR в `dev`).
- Не запускать `qmlformat -i`, не трогать версию/релиз, не коммитить `build/`, `*.qmlls.ini`, `compile_commands.json` (см. `AGENTS.md`).
- После каждого этапа — блок «Проверка» и зелёный headless-прогон.

## Сводка

| Этап | Содержание | Критичность | Оценка |
|---|---|---|---|
| 0 | Инфраструктура проверки, clangd, baseline | P0 | 0.5 дня |
| 1 | Блокеры QML: биндинги ролей, зависание | P0 | 0.5–1 день |
| 2 | Игровой цикл: выбор, ввод, подсказки | P1 | 1–2 дня |
| 3 | Состояние UI: тема, сплэш, мёртвый код, адаптивность | P1 | 1 день |
| 4 | Android: манифест, разрешения, сервис, сплэш | P1 | 1–2 дня |
| 5 | C++ модули: `Core`, `AndroidUtils`, DRY | P1–P2 | 1 день |
| 6 | i18n и локализация | P2 | 1 день |
| 7 | Сборка, релиз, документация, CI | P2–P3 | 0.5–1 день |

Итого ≈ 6–9 рабочих дней одного разработчика.

---

## Этап 0. Инфраструктура проверки (P0)

- [x] **0.1. clangd для Debug и Release.** `.clangd` переведён на `CompileFlags.CompilationDatabase: build` (раньше ключ лежал на верхнем уровне, где clangd его не читает). В корневом `CMakeLists.txt` включён `CMAKE_EXPORT_COMPILE_COMMANDS ON` и создаётся симлинк `build/compile_commands.json` → БД последней сконфигурированной конфигурации. Ручной `-DQT_QML_DEBUG` из `.clangd` убран: Qt сам добавляет его в Debug (проверено: 27 вхождений в Debug-БД, 0 в Release).
  - Проверка: `readlink -f build/compile_commands.json` указывает на `build/Desktop_Debug/...` или `build/Desktop_Release/...`; в Release-БД нет `-DQT_QML_DEBUG`.
- [ ] **0.2. Скрипт проверки `tools/ci/check.sh`.** Сборка + `qmllint` + headless с ненулевым exit code при `ReferenceError`, `objectCreationFailed`, `Unable to assign`, `Binding loop`; известный шум `MColors`/`MFonts` из `qmllint` фильтровать.
  ```sh
  cmake --build build/Desktop_Debug
  timeout 8 env QT_QPA_PLATFORM=offscreen ./build/Desktop_Debug/app/UnRiddle > /tmp/unriddle.log 2>&1 || true
  ! grep -E "ReferenceError|objectCreationFailed|Unable to assign|Binding loop" /tmp/unriddle.log
  ```
- [ ] **0.3. Зафиксировать baseline.** На текущем HEAD headless даёт ~390 `Unable to assign [undefined] to QString`; после этапа 1 их должно быть 0. Записать это в описание PR этапа 1.

---

## Этап 1. Блокеры QML (P0)

- [ ] **1.1. `CipherBlock.qml:52,66` — несуществующие `plainChar`/`cipherChar`.** После коммита `45d05de` свойства переименованы в `letterOpen`/`letterCipher`, а `Text` остался на старых именах → `undefined`, пустые блоки.
  - Сделать `letterOpen`, `letterCipher`, `letterOriginal` обязательными: `required property string ...` (роли `ListModel` заполнят их автоматически).
  - В `Text`: `text: root.letterOpen` и `text: root.letterCipher`.
- [ ] **1.2. `Main.qml:134-136` — роли читаются с модели, а не с делегата.** `cipherModel.letterOpen` — свойство `ListModel`, а не текущего элемента; роли `orig` не существует.
  - Удалить три ручных биндинга: при `required property` в `CipherBlock` они не нужны.
  - Если оставлять явные биндинги — только `letterOriginal: model.letterOriginal` (не `orig`).
- [ ] **1.3. `CipherModel.qml:41-71` — потенциальный вечный цикл.** `buildCipherMap()` требует дерранжмент, которого не существует для одной уникальной буквы.
  - `if (letters.length < 2) return map` (для одной буквы шифр остаётся пустым/тождественным — обработать в `nextText`).
- [ ] **1.4. Проверка.** Headless-прогон без `Unable to assign`; в сетке видны буквы; переключение языка и повторный `nextText()` не вешают UI.
  - `grep -c "Unable to assign" /tmp/unriddle.log` → `0`.
  - Вручную: фраза из одной повторяющейся буквы (`"ААА АА"`) не вешает приложение.

**DoD этапа:** сборка Debug/Release, 0 ошибок в headless, сетка шифра отображается.

---

## Этап 2. Игровой цикл (P1)

- [ ] **2.1. `nextText()` недоступен из UI** (`CipherModel.qml:74`). Добавить кнопку «Дальше» / вызов при старте и по завершении; убрать «мёртвый» `textUpdated` или подписаться на него.
- [ ] **2.2. Ввод букв не реализован** (`Main.qml:183-185` — только `console.log`).
  - Выбор блока: `CipherBlock.isSelected` выставлять по клику (одновременно выбран ровно один).
  - По нажатию клавиши: если буква совпала с `letterOriginal` — `letterOpen = letterOriginal`, иначе визуальная ошибка/счётчик попыток.
  - Хранить состояние в модели (`ListModel.setProperty`), а не только в делегате.
- [ ] **2.3. Раскраска гласных не работает** (`CipherBlock.qml:13,57`): `isVowel` всегда `false`, поэтому все буквы красные.
  - Вычислять от `letterOriginal` (RU `АЕЁИОУЫЭЮЯ`, EN `AEIOU`) или приходить из модели.
- [ ] **2.4. Смена языка не пересобирает шифр** (`CipherModel.qml:5`, `Main.qml:224`).
  - Убрать неявную зависимость от `appWnd` в `CipherModel.qml`, передавать явно: `CipherModel { russian: appWnd.isRusMode }`.
  - `onRussianChanged: { clearSelection(); nextText() }`.
- [ ] **2.5. Согласно README:** режимы light/hard (пробелы/пунктуация, длина текста), проверка, статистика, подсказка. Реализовывать после 2.1–2.4, отдельными задачами; сейчас в коде их нет.
- [ ] **2.6. Проверка:** пройти полный цикл вручную (новая фраза → выбор → ввод → открытие букв → следующая фраза) для RU и EN; headless без ошибок; быстрый клик по клавиатуре не роняет модель.

**DoD этапа:** играбельный базовый цикл без `console.log`-заглушек; язык влияет и на клавиатуру, и на текст.

---

## Этап 3. Состояние UI и чистота QML (P1)

- [ ] **3.1. Тёмная тема ломает биндинг** (`Main.qml:34` + `:231`). Клик присваивает в `isDark`, привязанный к `Application.styleHints.colorScheme`.
  - Ввести `themeMode` (System/Light/Dark), `isDark` сделать `readonly` производным; клик меняет `themeMode`; сохранять выбор (`Settings`/`QSettings`).
- [ ] **3.2. Двойное скрытие сплэша** (`main.cpp:48` + `Main.qml:276` + `AndroidUtils.cpp:104-122`). Оставить один механизм; JNI-вызов `MainActivity.setQtRendered` удалить (класса нет), использовать `QNativeInterface::QAndroidApplication::hideSplashScreen()`.
- [ ] **3.3. Мёртвый код и свойства.** Удалить или задействовать: `screenWidth/Height/Available`, `screenOrientation`, `buildQtVersion`, `isDebugMode`, `sourceTitle`, `cardBackgroundColor`, `activeColor`, `inactiveColor`, `baseSpacing`, `radius`, `menuWidth`, `CipherBlock.accentColor`, `isSelected` (после 2.2), лишний `import io.github.zanyxdev.unriddle.core`.
- [ ] **3.4. Адаптивность.** Убрать жёсткие `width: 360; height: 720` и `Layout.preferredHeight: 120`; учесть safe area/вырез, проверить 320/360/411 dp и landscape/portrait. `GridLayout.rows` при `flow: LeftToRight` игнорируется (`Main.qml:171-172`) — оставить только `columns`.
- [ ] **3.5. Layout-мелочи.** `ScrollView` внутри `Pane` с `padding` игнорирует отступы (`anchors.fill`); связка `contentWidth: availableWidth` + `GridLayout.width` — риск binding loop. `verticalAlignment: Text.AlignVCenter | Qt.AlignVCenter` (`Main.qml:247`) — смешение enum, оставить один.
- [ ] **3.6. Логи.** Убрать `console.log` из `Main.qml` (5 мест) и `CipherModel`; при необходимости — категория логирования.
- [ ] **3.7. Accessibility.** `Accessible.name`/`toolTip` для переключателей темы и языка, порядок фокуса, размер touch-target ≥ 48 dp.
- [ ] **3.8. Проверка:** переключение темы 10 раз не снимает биндинг (включить `qt.qml.binding.removal` корректным правилом), размеры не «прыгают», поворот экрана не ломает сетку.

**DoD этапа:** нет мёртвых свойств/логов, тема и сплэш работают предсказуемо, UI адаптивен.

---

## Этап 4. Android (P1)

- [ ] **4.1. Манифест пуст по разрешениям** (`app/android/AndroidManifest.xml`). Добавить только то, что реально используется:
  - `POST_NOTIFICATIONS`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_CONNECTED_DEVICE` (тип зависит от сервиса), `BLUETOOTH_CONNECT` (API 31+), `ACCESS_WIFI_STATE`;
  - `<service android:name=".NearbyConnectionService" android:exported="false" android:foregroundServiceType="..."/>` — **если** сервис действительно нужен.
  - Если фича не входит в релиз — удалить `startService`/`stopService`/`NearbyConnectionService` из `AndroidUtils`, а не добавлять разрешения «на будущее».
- [ ] **4.2. `MainActivity` отсутствует** (`app/android/src` нет), JNI в `AndroidUtils::hideSplashScreen()` не сработает. Убрать JNI; при необходимости Java-кода — добавить `src/.../MainActivity.java` с явным `android:name` в манифесте.
- [ ] **4.3. Имя приложения** (`res/values/strings.xml` = `My New Android App`). Заменить на `UnRiddle`, синхронизировать `values-en`/`values-ru`, проверить `resConfigs`.
- [ ] **4.4. Разрешение на уведомления** (`AndroidUtils.cpp:203-241`): результат запроса никуда не возвращается, `FindClass`/локальные ссылки не освобождаются.
  - Вернуть статус в QML сигналом/`Q_PROPERTY`; использовать `QPermission`/`QCoreApplication::requestPermission` либо `ActivityCompat` с колбэком; освобождать `JNIEnv`-ссылки.
- [ ] **4.5. Bluetooth/Wi-Fi** (`AndroidUtils.cpp:131-158`): `BluetoothAdapter.isEnabled()` на API 31+ требует `BLUETOOTH_CONNECT`, Wi-Fi — `ACCESS_WIFI_STATE`; сейчас возможен `SecurityException`.
  - Проверять API level и разрешения, не ронять приложение; `connectivityChanged` должен эмититься реально (сейчас только из `checkHardwareStatus()`).
- [ ] **4.6. Версия/подпись.** `versionCode` = `major*10000 + minor*100 + patch` уже считается; тегов нет → используется `version.txt` (`0.0.10`). Решение о теге принимает мейнтейнер через `tools/ci/set_tag.sh` (агенту не запускать).
- [ ] **4.7. Проверка:** debug APK на устройстве/эмуляторе Android 13+: запрос уведомлений, toast, «настройки приложения», старт/стоп сервиса, отсутствие `SecurityException` и `ClassNotFoundException` в logcat.

**DoD этапа:** манифест соответствует коду, все Android-вызовы либо работают, либо удалены.

---

## Этап 5. C++ модули (P1–P2)

- [ ] **5.1. `Core`** (`plugins/core/core.{h,cpp}`):
  - инициализировать `m_HideCard = false` (сейчас UB при чтении);
  - `setHideCard()` не должен всегда писать в `index(0,0)` значение `Qt::Unchecked` независимо от аргумента — разделить состояние и операцию над моделью;
  - переименовать `HideCard` → `hideCard` (стиль Q_PROPERTY), проверить NOTIFY;
  - демо-данные под `QT_DEBUG` → вынести в `seedDemoBoard()`, в Release модель пустая и не «магическая»;
  - убрать `qDebug`/`QTime` без include, добавить `<QTime>` или логирование категорией;
  - решить судьбу модуля: он не используется в QML — либо задействовать как источник модели, либо удалить.
- [ ] **5.2. `AndroidUtils`** (`plugins/androidutils/androidutils.{h,cpp}`):
  - `create()` — гонка `load/store` (два экземпляра); сделать `std::call_once`/CAS и определиться с владением (утечка + висячий указатель при уничтожении движка);
  - добавить `#include <atomic>` (сейчас `std::atomic` живёт на транзитивных include);
  - `PERMISSION_REQUEST_CODE` → `static constexpr`;
  - удалить неиспользуемый `#include <QPermission>` и пару «desktop-заглушек» привести к одному поведению (`isWifiOn` = `true`, `isBluetoothOn` = `false` — задокументировать).
- [ ] **5.3. DRY.** `KeyButton.qml` и `CipherBlock.qml` дублируют `AbstractButton` + `Rectangle` + Material-цвета/радиус/бордер. Вынести общий `BaseKey.qml` (или `MStyle.qml` с размерами/цветами), не меняя внешний вид.
- [ ] **5.4. Архитектура шифра.** Сейчас логика в QML (`CipherModel.qml`), а `Core` — мёртвый `QStandardItemModel`; `notes.md` описывает C++-генерацию. Выбрать один источник истины: либо перенести генерацию/проверку в C++ (`QAbstractListModel` с ролями) и покрыть QTest, либо оставить QML и удалить `Core`. Зафиксировать решение в `notes.md`/`AGENTS.md`.
- [ ] **5.5. Тесты.** QTest для `buildCipherMap`-аналога и `Core`; Qt Quick Test для модели/делегатов. `BUILD_TEST` включить только когда тесты есть (сейчас `add_subdirectory(tests)` закомментирован).
- [ ] **5.6. Проверка:** `cmake --build` без предупреждений о неинициализированных полях, `qmllint` без новых warning, headless стабилен.

**DoD этапа:** нет UB/гонок в синглтонах, дублирование стилей убрано, архитектура шифра однозначна.

---

## Этап 6. i18n (P2)

- [ ] **6.1. Пересобрать `.ts`:** `tools/ci/update_transl.sh` (или `cmake --build build/Desktop_Debug --target update_translations`). Сейчас в `app/i18n/*.ts` одно пустое сообщение от другого проекта («RunCat»), контекст `Main`.
- [ ] **6.2. Подключить переводы в рантайме:** `QTranslator` + `installTranslator`, `engine.retranslate()` при смене языка; переключатель должен менять и UI-строки (`qsTr`), и язык контента.
- [ ] **6.3. Убрать хардкод:** все видимые строки — через `qsTr`; фразы и алфавит клавиатуры оставить данными, но отделить от UI-локали (два независимых состояния).
- [ ] **6.4. Проверка:** RU↔EN меняет подписи, версию, фразы и раскладку; после перезапуска выбранный язык сохраняется.

**DoD этапа:** i18n реально работает, `.ts` не содержат чужих строк.

---

## Этап 7. Сборка, релиз, документация (P2–P3)

- [ ] **7.1. `CMakeLists.txt`:** убрать неиспользуемый `ShaderTools` из `find_package` (шейдеров в проекте нет); `CMAKE_VERBOSE_MAKEFILE ON` не нужен с Ninja; `QT_QMLCACHE_GENERATOR_AOT_COMPILER_ENABLED OFF` перенести до `add_subdirectory`, иначе он не влияет на уже созданные цели; `CMAKE_UNITY_BUILD OFF` оставить осознанно.
- [ ] **7.2. `main.cpp`:** убрать мёртвую проверку `flip.vert.qsb`/`flip.frag.qsb` и `scanDirectoryPaths` (или спрятать под категорию); исправить `QT_LOGGING_RULES` — лишняя `;` даёт «Ignoring malformed logging rule»; убрать неиспользуемый `#include <QVariant>`; при желании заменить лямбды `isMobile`/`isDebugMode` на `#ifdef`-константы.
- [ ] **7.3. `tbuild.sh`:** задать `CMAKE_PREFIX_PATH=/opt/qt/v6.12.0/gcc_64`, не удалять весь `build/*` (ломает инкрементальность/кэш), собирать в отдельный `build/Release`.
- [ ] **7.4. Ассеты:** 3 из 5 шрифтов не используются (+~260 КБ в APK) — удалить или задействовать; решить судьбу `assets/sbornik_citat_po_temam.txt`, `assets/typing_trainer_texts.txt`, `assets/sound` (сейчас не в ресурсах).
- [ ] **7.5. AGENTS/доки:** поддерживать `AGENTS.md` в актуальном состоянии (уже обновлён под Qt 6.12, clangd, отсутствие тегов, Android); поправить шаблон `.opencode/skills/review/SKILL.md` (незакрытый блок в разделе 3); сложить отчёты ревью в `docs/review-*.md`.
- [ ] **7.6. CI (опционально):** GitHub Actions + aqtinstall (см. `notes.md`): сборка Debug, `qmllint`, headless-прогон и `tools/ci/check.sh`.
- [ ] **7.7. Релиз:** мейнтейнер запускает `tools/ci/set_tag.sh <версия>` (подписанный тег); проверить, что коммит `version.txt` и тег уходят в remote (`git push --tags` пушит только теги — коммит нужно пушить отдельно).

**DoD этапа:** Release-сборка и `deploy/` воспроизводимы, документация соответствует коду, CI ловит регрессии.

---

## Сквозные критерии готовности

1. `cmake --build build/Desktop_Debug` и Release-сборка — без ошибок.
2. Headless-прогон: 0 `ReferenceError`, `objectCreationFailed`, `Unable to assign`, `Binding loop`.
3. `qmllint -I build/Desktop_Debug/qt/qml app/qml/*.qml` — только известный шум `MColors`/`MFonts`.
4. Android 13+: установка, запуск, сплэш, toast, разрешение уведомлений, смена языка/темы, полный игровой цикл.
5. Нет мёртвых QML-свойств, C++-синглтонов без использования и чужих `.ts`.
6. Версия/тег не менялись в рамках обычных PR.

## Риски и ограничения

- `required property` в делегатах меняет контракт `CipherBlock`: проверить, что `Repeater` действительно заполняет роли (Qt 6.12), иначе оставить явные `model.*`-биндинги.
- Перенос логики в C++ (5.4) затронет API модели — делать после стабилизации QML (этапы 1–2).
- Android-разрешения и `foregroundServiceType` зависят от `targetSdk`; проверять на реальном устройстве, а не только в эмуляторе.
- Смена языка/темы должна сохраняться; не хранить состояние в `isDark`/`isRusMode` напрямую, иначе снова потеряются биндинги.
- Не «чинить» предупреждения `qmllint` про `MColors`/`MFonts`: это артефакт линта исходников без сгенерированного qmldir (см. `AGENTS.md`).

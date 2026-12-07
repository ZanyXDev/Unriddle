qt_add_executable(${APP_NAME}
    main.cpp
)

set(QML_FILES
    qml/Main.qml
    qml/MColors.qml
    qml/MFonts.qml
)
set_source_files_properties(qml/MColors.qml
    PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

set_source_files_properties(qml/MFonts.qml
    PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

# Перечисляем ассеты проекта (картинки и шрифты) для включения в модуль
set(APP_RESOURCES
    "../assets/fonts/Buira/Buira.otf"
    "../assets/images/app_icon.png"
)

qt_add_qml_module(${APP_NAME}
    URI ${APP_PACKAGE_NAME}
    VERSION 1.0
    RESOURCES ${APP_RESOURCES}
    QML_FILES ${QML_FILES}
    DEPENDENCIES
    QtQml
    QtQuick
    QtQuick.Controls
)

qt_standard_project_setup(I18N_SOURCE_LANGUAGE "en" I18N_TRANSLATED_LANGUAGES ru en)

qt_add_translations(${APP_NAME}
    RESOURCE_PREFIX "/i18n"  # Важно: это создаст виртуальный путь ":/i18n/"
    TS_FILES
    i18n/${APP_NAME}_ru_RU.ts
    i18n/${APP_NAME}_en.ts
)

message(STATUS "QT_I18N_SOURCE_LANGUAGE: ${QT_I18N_SOURCE_LANGUAGE}")
message(STATUS "QT_I18N_TRANSLATED_LANGUAGES: ${QT_I18N_TRANSLATED_LANGUAGES}")

target_compile_definitions(${APP_NAME} PRIVATE
    $<$<CONFIG:Debug>:
    QML_DEV_IMPORT_PATH="${QT_QML_OUTPUT_DIRECTORY}"
    >
)

target_link_libraries(${APP_NAME}
    PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Qml            # Базовый QML движок
    Qt6::Quick          # Необходим для визуального UI <-- обязательно, если есть #include <QQuickWindow>
    Qt6::QuickControls2 # Необходим для работы Popup и Button
    # Подключаем ваши внутренние модули, чтобы IDE видела весь проект в едином контексте:
    CorePluginModule
)

qt_finalize_target(${APP_NAME})

install(TARGETS ${APP_NAME}
    BUNDLE DESTINATION .
    LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
)

# === DEPLOYMENT CONFIG ===
#include(GNUInstallDirs)

# === MODERN DEPLOYMENT (Qt 6.5+) ===
qt_generate_deploy_qml_app_script(
    TARGET ${APP_NAME}
    OUTPUT_SCRIPT deploy_script
    NO_UNSUPPORTED_PLATFORM_ERROR
    # Qt автоматически просканирует QML-импорты, скопирует либы, плагины и создаст qt.conf
)
install(SCRIPT ${deploy_script})

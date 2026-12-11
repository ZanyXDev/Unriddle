pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import QtQml

import io.github.zanyxdev.unriddle.core
import io.github.zanyxdev.unriddle.androidutils
ApplicationWindow {
    id: appWnd

    // ----- Property Declarations
    // Required properties should be at the top.
    readonly property int screenOrientation: Qt.PortraitOrientation
    property var screenWidth: Screen.width
    property var screenHeight: Screen.height
    property var screenAvailableWidth: Screen.desktopAvailableWidth
    property var screenAvailableHeight: Screen.desktopAvailableHeight

    // Свойство для версии приложения
    property string appVersion
    property string buildQtVersion
    property bool isMobile: false

    // Свойство-флаг для режима отладки
    property bool isDebugMode
    // Флаг для предотвращения повторного запуска анимации при возврате в приложение
    property bool isSplashRemoved: false
    property string sourceTitle:qsTr("UnRiddle")

    // -------------------- Глобальные стиль --------------------------------
    // Автоматическое динамическое определение темы в Qt 6.11+
    property bool isDark: Application.styleHints.colorScheme === Qt.ColorScheme.Dark

    property bool isRusMode: true
    // 🔹 Базовая тема Material (влияет на ripple, скругления, тени, default-цвета)
    Material.theme: isDark ? Material.Dark : Material.Light

    // 🔹 Solarized цвета через Material attached properties
    Material.background: isDark ? MColors.solarizedBase03 : MColors.solarizedBase3
    Material.foreground: isDark ? MColors.solarizedBase0 : MColors.solarizedBase00
    Material.primary:    isDark ? MColors.solarizedCyan : MColors.solarizedBlue
    Material.accent:     isDark ? MColors.solarizedBlue : MColors.solarizedCyan

    property color cardBackgroundColor: appWnd.isDark ? MColors.solarizedBase02 : MColors.solarizedBase3
    property color activeColor: appWnd.isDark ? MColors.solarizedCyan : MColors.solarizedBlue
    property color inactiveColor: appWnd.isDark ? MColors.solarizedBase03 : MColors.solarizedBase2

    property real  baseSpacing: 8
    property real  padding: 16
    property real  radius: 12
    property real  menuWidth: 220

    // ----- Signal declarations


    // ----- Size information
    /**
    * @brief
    * При работе с Android системами обычно выбирается базовый фрейм 360×640,
    * для адаптации под удлиненные экраны 18:9 можно использовать размер фрейма 360×720.
    * Размер фрейма для приложения на системе IOS чаще всего используется 375×812.
    */
    width: 360
    height: 720
    // ----- Then comes the other properties. There's no predefined order to these.
    visible: true // Окно открыто сразу, так как его закрывает оверлей
    visibility: (isMobile) ? Window.FullScreen : Window.Windowed
    flags: Qt.Window | Qt.ExpandedClientAreaHint | Qt.NoTitleBarBackgroundHint

    // Синхронизируем фон окна с Material.background
    //color: Material.background


    onIsDarkChanged:{
        console.log(`Theme isDark: ${appWnd.isDark}`)
    }

    Component.onCompleted: {

        //CpuInfo.start(500)

        console.log(`Theme isDark: ${appWnd.isDark}`)
    }

    // ----- Qt provided visual children

    ColumnLayout{
        id: mainLayout
        spacing: 8
        anchors.fill: parent
        anchors.margins: 8
        Pane {
            id: cardChipher
            Layout.fillWidth: true
            Layout.fillHeight: true
            padding: 4

            Material.elevation: 4
            Material.containerStyle: Material.Filled
            Material.background: appWnd.isDark ? MColors.solarizedBase02 : MColors.solarizedBase2
            CipherModel{
                id:cipherModel
            }
            ScrollView {
                id: cipherScroll
                anchors.fill: parent
                clip: true

                // Отключаем горизонтальный скролл, оставляем только вертикальный
                ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
                ScrollBar.vertical.policy: ScrollBar.AsNeeded

                // Устанавливаем ширину контента равной доступной ширине ScrollView
                contentWidth: availableWidth

                GridLayout {
                    id: cipherGrid
                    width: cipherScroll.availableWidth
                    columns: 10
                    columnSpacing: 2
                    rowSpacing: 4

                    Repeater {
                        model: cipherModel

                        CipherBlock {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1

                            isDark: appWnd.isDark
                            accentColor: appWnd.Material.accent
                            letterOpen: cipherModel.letterOpen
                            letterCipher: cipherModel.letterCipher
                            letterOriginal: cipherModel.orig
                        }
                    }
                }
            }
        }
        Pane {
            id: cardKeyboard
            Layout.fillWidth: true
            Layout.preferredHeight: 120
            padding: 4 // Уменьшаем стандартный padding (12 -> 4), чтобы влезли 11 кнопок

            // Задаем эффект тени (Z-ось в Material Design)
            Material.elevation: 4
            // Делает карточку контрастной относительно фона в стиле Material 3
            Material.containerStyle: Material.Filled
            // Контрастный цвет поверхности относительно фона окна:
            Material.background: appWnd.isDark ? MColors.solarizedBase02 : MColors.solarizedBase2

            // 3 ряда по 11 букв (33 буквы русского алфавита)
            readonly property var keysRus: [
                "Й", "Ц", "У", "К", "Е", "Н", "Г", "Ш", "Щ", "З", "Х",
                "Ф", "Ы", "В", "А", "П", "Р", "О", "Л", "Д", "Ж", "Э",
                "Я", "Ч", "С", "М", "И", "Т", "Ь", "Б", "Ю", "Ё", "Ъ"
            ]
            // 3 ряда по 11 элементов (33 элемента с пустыми ячейками по краям для центровки QWERTY)
            readonly property var keysEng: [
                "Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P", " ",
                " ", "A", "S", "D", "F", "G", "H", "J", "K", "L", " ",
                " ", " ", "Z", "X", "C", "V", "B", "N", "M", " ", " "
            ]
            readonly property var currentKeys: appWnd.isRusMode ? keysRus : keysEng

            GridLayout {
                anchors.fill: parent
                columns: 11
                rows: 3
                columnSpacing: 4
                rowSpacing: 5

                Repeater {
                    model: cardKeyboard.currentKeys.length
                    KeyButton {
                        letter: cardKeyboard.currentKeys[index]
                        isDark: appWnd.isDark
                        accentColor: appWnd.Material.accent

                        onKeyClicked: (pressedLetter) => {
                                          console.log("Нажата буква:", pressedLetter)
                                      }
                    }
                }
            }

            Component.onCompleted: {
                console.log(`cardKeyboard size: ${cardKeyboard.width},${cardKeyboard.height}`)
            }
        }
        Component.onCompleted: {
            console.log(`mainLayout size: ${mainLayout.width},${mainLayout.height}`)
        }
    }

    footer: ToolBar{
        id:footerToolBar
        // 0..6 (рекомендуется 2..4 для футеров)
        Material.elevation: 3

        // Явный фон обязателен для корректной отрисовки тени
        Material.background: appWnd.Material.background

        // Чтобы левая/правая тень не обрезалась краями окна
        anchors.leftMargin: 0
        anchors.rightMargin: 0
        opacity: 0.7
        RowLayout {
            spacing: 2
            anchors{
                fill: parent
            }
            Item{
                Layout.fillWidth: true
                Layout.fillHeight: true
            }
            ToolButton{
                id:languageSwitch
                icon.source: (appWnd.isRusMode) ?  "qrc:/assets/images/ru-language.png" :"qrc:/assets/images/en-language.png"
                onClicked: {
                    appWnd.isRusMode = !appWnd.isRusMode
                }
            }
            ToolButton{
                id:themeSwitch
                icon.source: (appWnd.isDark) ?  "qrc:/assets/images/sun.png" :"qrc:/assets/images/moon.png"
                onClicked: {
                    appWnd.isDark = !appWnd.isDark
                }
            }
            Label {
                id:appVerText
                z: 1
                Layout.alignment: Qt.AlignRight
                Layout.rightMargin: appWnd.padding

                opacity:0

                text: qsTr("v.")+ appWnd.appVersion + " "
                font{
                    family: MFonts.digitalFont.name
                    pixelSize: 12
                }
                verticalAlignment: Text.AlignVCenter | Qt.AlignVCenter
                horizontalAlignment: Text.AlignHCenter
            }
        }
    }

    // Дублирующая заставка для реализации плавного Fade-эффекта
    // Заставка лежит ВНЕ MainLayout, но ниже по коду (значит, она выше по Z-слою)
    Rectangle {
        id: qmlSplashOverlay
        anchors.fill: parent
        // Оптимизация: меняем резкий цвет на нативный цвет темы, чтобы сгладить визуальный переход
        color: appWnd.isDark ? MColors.solarizedBase03 : MColors.solarizedBase3
        z: 99999 // Гарантированно поверх всего UI, включая шрифты и картинки

        // Защита от случайных кликов пользователя сквозь заставку во время анимации
        MouseArea { anchors.fill: parent }
    }
    //--------------------- non Visual items -------------------------------------
    // Единая декларативная цепочка стартовой анимации приложения
    SequentialAnimation {
        id: startSequenceAnimation

        // Шаг 1: Небольшая пауза для стабилизации графического конвейера после инициализации
        PauseAnimation { duration: 250 }

        // Шаг 2: Сначала скрываем нативный сплэш Android. К этому моменту QML-оверлей (qmlSplashOverlay)
        // уже гарантированно отрисован поверх и имеет тот же цвет фона, поэтому пользователь не заметит стыка.
        ScriptAction {
            script: AndroidUtils.hideSplashScreen();
        }

        // Небольшой зазор в 50мс, чтобы нативная Activity успела передать фокус отрисовки Qt-слою без фризов
        PauseAnimation { duration: 50 }

        // Шаг 3: Плавно растворяем QML-оверлей, открывая готовый интерфейс главной страницы
        ScriptAction {
            script: splashFadeAnimator.start();
        }

        // Шаг 4: Как только оверлей начал таять, параллельно красиво проявляем элементы индикации
        NumberAnimation {
            targets: [appVerText]
            property: "opacity"
            from: 0.0
            to: 0.8
            duration: 1000
            easing.type: Easing.OutCubic // Сменили OutBounce на более строгий OutCubic для аккуратного UI
        }
    }

    // Использование аппаратного OpacityAnimator для рендеринга в Render Thread
    OpacityAnimator {
        id: splashFadeAnimator
        target: qmlSplashOverlay
        from: 1.0
        to: 0.0
        duration: 800 // Увеличено время затухания для более мягкого кинематографичного перехода
        easing.type: Easing.InOutQuad // Плавное начало и плавное завершение без рывков

        // Когда Лоджик-эффект Fade ПОЛНОСТЬЮ завершился:
        onFinished: {
            console.log("OpacityAnimator finished. Removing splash screen overlay.")
            qmlSplashOverlay.visible = false; // Полностью отключаем заставку, убирая её из дерева отрисовки

        }
    }

    // Ловим момент, когда графический контекст GPU Adreno на 100% готов к выводу пикселей
    Connections {
        target: appWnd

        function onSceneGraphInitialized() {
            if (!appWnd.isSplashRemoved) {
                appWnd.isSplashRemoved = true;

                // Запускаем стартовый таймлайн.
                startSequenceAnimation.start();
            }
        }
    }

}

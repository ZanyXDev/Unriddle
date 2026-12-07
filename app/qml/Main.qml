#pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts
import QtQml

import io.github.zanyxdev.unriddle.core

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
    // Свойство-флаг для режима отладки
    property bool isDebugMode

    // Автоматическое динамическое определение темы в Qt 6.11+
    property bool isDark: Application.styleHints.colorScheme === Qt.ColorScheme.Dark
    property string sourceTitle:qsTr("RunCat")
    // 🔹 Базовая тема Material (влияет на ripple, скругления, тени, default-цвета)
    Material.theme: isDark ? Material.Dark : Material.Light

    // 🔹 Solarized цвета через Material attached properties
    Material.background: isDark ? MColors.solarizedBase03 : MColors.solarizedBase3
    Material.foreground: isDark ? MColors.solarizedBase0 : MColors.solarizedBase00
    Material.primary:    isDark ? MColors.solarizedCyan : MColors.solarizedBlue
    Material.accent:     isDark ? MColors.solarizedOrange : MColors.solarizedRed

    property real  baseSpacing: 8
    property real  padding: 16
    property real  radius: 12
    property real  menuWidth: 220

    // ----- Signal declarations

    // ----- Size information
    width: 320
    height: 240
    // ----- Then comes the other properties. There's no predefined order to these.
    visible: false
    flags: Qt.Window  | Qt.FramelessWindowHint

    color: "transparent"
    Rectangle{
          anchors.fill: parent

        border.color:appWnd.Material.frameColor
        border.width: 2
        color:appWnd.Material.background
        Pane{
            anchors.fill: parent
            // Чтобы левая/правая тень не обрезалась краями окна
            anchors.leftMargin: 0
            anchors.rightMargin: 0

            // Явный фон обязателен для корректной отрисовки тени
            Material.background: appWnd.Material.background
            opacity: 0.7

            
    }

    onIsDarkChanged:{
        console.log(`Theme isDark: ${appWnd.isDark}`)
    }

    Component.onCompleted: {
      
        //CpuInfo.start(500)

        console.log(`Theme isDark: ${appWnd.isDark}`)
    }
    // ----- Qt provided visual children
    
    
}

#pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

AbstractButton {
    id: root
    required property int index

    // Входные параметры клавиши
    property string letter: ""
    property bool isDark: false
    property color accentColor: Material.accent
    property string fontFamily: MFonts.nokiaSansFont.name
    property int fontSize: 18

    readonly property bool isBlank: letter.trim().length === 0
    // Сигнал, передающий нажатую букву наверх
    signal keyClicked(string letter)
    text: letter
    enabled: !isBlank
    opacity: isBlank ? 0.0 : 1.0

    padding: 0
    Layout.fillWidth: true
    Layout.fillHeight: true
    Layout.preferredWidth: 1
    Layout.preferredHeight: 1

    font {
        family: root.fontFamily
        pixelSize: root.fontSize
        bold:true
    }

    background: Rectangle {
        radius: 4
        color: root.pressed
               ? root.accentColor
               : (root.isDark ? MColors.solarizedBase03 : MColors.solarizedBase3)
        border.color: root.Material.frameColor
        border.width: 1
    }

    contentItem: Text {
        id: btnLabel
        text: root.text
        font: root.font
        color: root.pressed ? MColors.solarizedBase3 : root.Material.foreground
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    onClicked: {
        root.keyClicked(root.letter)
    }
}

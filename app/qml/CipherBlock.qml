pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Controls.Material
import QtQuick.Layouts

AbstractButton {
    id: root

    property string cipherChar: "А"
    property string plainChar: "Б"
    property bool isSelected: false
    // Входные параметры клавиши
    property string letterOpen: ""
    property string letterCipher: ""
    property bool isVowel: false //гласная
    property bool isDark: false
    property color vowelColor: MColors.solarizedBlue
    property color consonantsColor: MColors.solarizedRed
    property color accentColor: Material.accent

    required property int index
    property string fontFamily: MFonts.nokiaSansFont.name
    property int fontSize: 18
    padding: 4
    implicitWidth: 28
    implicitHeight: 56

    background: Rectangle {
        radius: 4
        color: root.isSelected
               ? root.Material.accent
               : root.Material.background
        border.color: root.isSelected
                      ? root.Material.accent
                      : root.Material.frameColor
        border.width: root.isSelected ? 2 : 1
    }

    contentItem: Column {
        spacing: 2
        anchors.centerIn: parent

        Text {
            width: parent.width
            text: root.plainChar
            font.family: root.fontFamily
            font.pixelSize: 14
            font.bold: true
            color: root.isVowel ? root.vowelColor : root.consonantsColor
            horizontalAlignment: Text.AlignHCenter
        }
        Text {
            width: parent.width
            text: "-"
            font.pixelSize: 12
            color: root.Material.hintTextColor
            horizontalAlignment: Text.AlignHCenter
        }
        Text {
            width: parent.width
            text: root.cipherChar
            font.pixelSize: 14
            font.bold: true
            color: root.Material.foreground
            horizontalAlignment: Text.AlignHCenter
        }
    }
}



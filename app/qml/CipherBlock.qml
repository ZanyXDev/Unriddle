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
    property string letterOpen: ""
    property string letterCipher: ""
    property bool isVowel: false
    property bool isDark: false
    property color vowelColor: MColors.solarizedBlue
    property color consonantsColor: MColors.solarizedRed
    property color accentColor: Material.accent

    required property int index
    property string fontFamily: MFonts.nokiaSansFont.name
    property int fontSize: 14

    // Явные отступы сверху/снизу от рамки до букв
    topPadding: 4
    bottomPadding: 4
    leftPadding: 2
    rightPadding: 2

    implicitWidth: 28
    implicitHeight: 48

    Layout.fillWidth: true
    Layout.preferredWidth: 1
    Layout.preferredHeight: implicitHeight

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

    contentItem: ColumnLayout {
        spacing: 1

        Text {
            Layout.fillWidth: true
            text: root.plainChar
            font.family: root.fontFamily
            font.pixelSize: root.fontSize
            font.bold: true
            lineHeight: 0.85
            color: root.isVowel ? root.vowelColor : root.consonantsColor
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }



        Text {
            Layout.fillWidth: true
            text: root.cipherChar
            font.family: root.fontFamily
            font.pixelSize: root.fontSize
            font.bold: true
            lineHeight: 0.85
            color: root.Material.foreground
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }
}

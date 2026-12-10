import QtQuick 2.15
import QtQuick.Controls 2.15 as QQC2

import common 1.0

Item {
  id: root
  property string keyValue
  property bool assigned: false

  property bool isActive: root.enabled && mArea.containsMouse
  width: 31
  height: 31

  signal hoverChanged
  signal selectLetter(string letter)
  enabled: !(keyValue === undefined)

  Rectangle {
    id: bgr
    anchors.fill: parent
    radius: 4
    color: "steelblue"
    border {
      color: (root.assigned) ? "darkgrey" : "white"
      width: (root.assigned) ? 3 : 1
    }
    opacity: (root.assigned) ? 0.8 : 1.0
    Text {
      id: toolBarPageTitle
      anchors.fill: parent
      text: root.keyValue
      color: "white"
      verticalAlignment: Text.AlignVCenter
      horizontalAlignment: Text.AlignHCenter
      font {
        bold: (root.assigned) ? true : false
        family: AppSingleton.astraFont.name
        pointSize: AppSingleton.smallFontSize
      }
    }
    MouseArea {
      id: mArea
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: isActive ? Qt.PointingHandCursor : Qt.ArrowCursor

      onClicked: {
        selectLetter(root.keyValue)
        root.assigned = true
      }
      onHoveredChanged: {
        root.hoverChanged()
      }
    }
    state: mArea.pressed ? "buttonDown" : "buttonUp"
    states: [
      State {
        name: "buttonDown"
        PropertyChanges {
          target: bgr
          scale: 0.7
        }
      },
      State {
        name: "buttonUp"
        PropertyChanges {
          target: bgr
          scale: 1.0
        }
      }
    ]
    transitions: Transition {
      NumberAnimation {
        properties: scale
        easing.type: Easing.InOutQuad
        duration: AppSingleton.timer200
      }
    }
  }
}

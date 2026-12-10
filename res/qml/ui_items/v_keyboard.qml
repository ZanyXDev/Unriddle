import QtQuick 2.15
import QtQuick.Controls 2.15 as QQC2

import common 1.0

Item {
  id: root

  Grid {
    id: keyGrid
anchors.centerIn: parent
    columns: 11
    rows: 3
    columnSpacing: 1
    rowSpacing: 2
    Repeater {
      model: 33
      KeyItem {
        keyValue: qsTr("B")
        assigned: true
      }
    }
  }
}

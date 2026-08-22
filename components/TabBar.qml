import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Commons
import qs.Ui

Row {
    id: root

    property int currentIndex: 0
    property var bar: null
    readonly property color fg: bar ? bar.foreground : Color.foreground
    readonly property color accent: Color.accent

    signal tabChanged(int index)

    spacing: Style.space(2)

    Repeater {
        model: ["Today", "Week", "Month"]

        Item {
            width: tabText.implicitWidth + Style.space(12)
            height: Style.space(28)

            readonly property bool isActive: index === root.currentIndex

            Rectangle {
                anchors.fill: parent
                anchors.bottomMargin: 2
                radius: Style.cornerRadius
                color: parent.isActive ? Util.alpha(root.accent, 0.15) : "transparent"

                Behavior on color { ColorAnimation { duration: 150 } }
            }

            // Active indicator line
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 2
                radius: 1
                color: root.accent
                visible: parent.isActive

                Behavior on opacity { NumberAnimation { duration: 150 } }
            }

            Text {
                textFormat: Text.PlainText
                id: tabText
                anchors.centerIn: parent
                text: modelData
                color: parent.isActive ? root.accent : Util.alpha(root.fg, 0.5)
                font.family: root.bar ? root.bar.fontFamily : Style.font.family
                font.pixelSize: Style.font.caption
                font.bold: parent.isActive

                Behavior on color { ColorAnimation { duration: 150 } }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.tabChanged(index)
            }
        }
    }
}

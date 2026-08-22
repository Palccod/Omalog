import QtQuick
import Quickshell
import qs.Commons
import qs.Ui

// Uppercase, dim, bold section header.
Text {
    textFormat: Text.PlainText
    id: root

    property var bar: null
    property string label: ""

    readonly property color fg: bar ? bar.foreground : Color.foreground

    text: root.label.toUpperCase()
    color: Util.alpha(fg, 0.5)
    font.family: bar ? bar.fontFamily : Style.font.family
    font.pixelSize: Style.font.caption
    font.bold: true
    bottomPadding: Style.space(4)
}

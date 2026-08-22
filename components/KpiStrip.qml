import QtQuick
import Quickshell
import qs.Commons
import qs.Ui
import "../Model.js" as Model

Item {
    id: root

    property var bar: null
    property var kpiData: ({})
    property bool showWindow: true
    property bool showPattern: true
    readonly property color fg: bar ? bar.foreground : Color.foreground
    readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family

    implicitHeight: kpiGrid.implicitHeight

    Grid {
        id: kpiGrid
        anchors.fill: parent
        columns: 4
        columnSpacing: Style.space(16)
        rowSpacing: Style.space(4)

        // Active time
        Column {
            spacing: 1
            Text {
                textFormat: Text.PlainText
                text: "ACTIVE"
                color: Util.alpha(root.fg, 0.4)
                font.family: root.fontFamily
                font.pixelSize: Style.font.bodySmall
            }
            Text {
                textFormat: Text.PlainText
                text: Model.formatDuration(kpiData.active_secs || 0)
                color: root.fg
                font.family: root.fontFamily
                font.pixelSize: Style.font.subtitle
                font.bold: true
            }
        }

        // Longest stretch
        Column {
            spacing: 1
            Text {
                textFormat: Text.PlainText
                text: "LONGEST"
                color: Util.alpha(root.fg, 0.4)
                font.family: root.fontFamily
                font.pixelSize: Style.font.bodySmall
            }
            Text {
                textFormat: Text.PlainText
                text: {
                    var ls = kpiData.longest_stretch
                    if (!ls || !ls.seconds) return "\u2014"
                    return Model.formatDuration(ls.seconds) + " " + (ls.category_root || "")
                }
                color: root.fg
                font.family: root.fontFamily
                font.pixelSize: Style.font.subtitle
                font.bold: true
            }
        }

        // Best window
        Column {
            visible: root.showWindow
            spacing: 1
            Text {
                textFormat: Text.PlainText
                text: "BEST WINDOW"
                color: Util.alpha(root.fg, 0.4)
                font.family: root.fontFamily
                font.pixelSize: Style.font.bodySmall
            }
            Text {
                textFormat: Text.PlainText
                text: {
                    var bw = kpiData.best_window
                    if (!bw || !bw.seconds) return "\u2014"
                    return Model.formatWindow(bw.start_hour, bw.end_hour)
                }
                color: root.fg
                font.family: root.fontFamily
                font.pixelSize: Style.font.subtitle
                font.bold: true
            }
        }

        // Pattern shift
        Column {
            visible: root.showPattern
            spacing: 1
            Text {
                textFormat: Text.PlainText
                text: "PATTERN"
                color: Util.alpha(root.fg, 0.4)
                font.family: root.fontFamily
                font.pixelSize: Style.font.bodySmall
            }
            Text {
                textFormat: Text.PlainText
                text: Model.formatPatternShift(kpiData.pattern_shift) || "\u2014"
                color: root.fg
                font.family: root.fontFamily
                font.pixelSize: Style.font.subtitle
                font.bold: true
            }
        }
    }
}

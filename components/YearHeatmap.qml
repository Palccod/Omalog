import QtQuick
import Quickshell
import qs.Commons
import qs.Ui
import "../Model.js" as Model

// GitHub-style year heatmap: one column per week (Sun..Sat top to bottom),
// intensity scaled against the busiest day of the trailing year.
Column {
    id: root

    property var bar: null
    property var heatmap: []          // array of weeks; each = [7 ints (secs, -1 = out of range)]
    property var monthLabels: []      // [[weekIndex, "Jan"], ...]
    readonly property color fg: bar ? bar.foreground : Color.foreground
    readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family

    readonly property real cellSize: 7
    readonly property real cellGap: 2
    readonly property real gutterWidth: Style.space(16)
    readonly property int numWeeks: heatmap ? heatmap.length : 0

    spacing: Style.space(2)

    readonly property real maxValue: {
        var m = 0
        var weeks = root.heatmap || []
        for (var w = 0; w < weeks.length; w++) {
            var col = weeks[w] || []
            for (var d = 0; d < col.length; d++) {
                var v = Number(col[d]) || 0
                if (v > m) m = v
            }
        }
        return m
    }

    // Month labels row
    Item {
        visible: root.numWeeks > 0
        width: root.gutterWidth + root.numWeeks * (root.cellSize + root.cellGap)
        height: Style.font.caption + 2

        Repeater {
            model: root.monthLabels

            Text {
                textFormat: Text.PlainText
                required property int index
                required property var modelData
                x: root.gutterWidth + modelData[0] * (root.cellSize + root.cellGap)
                text: modelData[1]
                color: Util.alpha(root.fg, 0.35)
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
            }
        }
    }

    // Grid: 7 rows (Sun..Sat), one cell per week column
    Column {
        spacing: root.cellGap

        Repeater {
            model: 7   // day index, Sun = 0

            Row {
                id: dayRow
                required property int index
                spacing: root.cellGap

                // Weekday markers on Mon / Wed / Fri
                Text {
                    textFormat: Text.PlainText
                    visible: dayRow.index === 1 || dayRow.index === 3 || dayRow.index === 5
                    width: root.gutterWidth - root.cellGap
                    text: dayRow.index === 1 ? "M"
                        : dayRow.index === 3 ? "W" : "F"
                    color: Util.alpha(root.fg, 0.3)
                    font.family: root.fontFamily
                    font.pixelSize: Math.max(7, root.cellSize)
                    horizontalAlignment: Text.AlignRight
                    anchors.verticalCenter: parent.verticalCenter
                }

                Item {
                    visible: !(dayRow.index === 1 || dayRow.index === 3 || dayRow.index === 5)
                    width: root.gutterWidth - root.cellGap
                    height: 1
                }

                Repeater {
                    model: root.numWeeks

                    Rectangle {
                        required property int index
                        readonly property var cellValue: root.heatmap && root.heatmap[index]
                            ? root.heatmap[index][dayRow.index] : -1
                        readonly property real opacityForCell: Model.heatmapOpacity(cellValue, root.maxValue)

                        width: root.cellSize
                        height: root.cellSize
                        radius: 1
                        color: cellValue < 0
                            ? "transparent"
                            : (opacityForCell > 0
                               ? Util.alpha(Model.heatmapBaseColor, opacityForCell)
                               : Util.alpha(root.fg, 0.08))
                    }
                }
            }
        }
    }

    // Intensity legend
    Row {
        spacing: Style.space(4)
        topPadding: Style.space(2)

        Text {
            textFormat: Text.PlainText
            anchors.verticalCenter: parent.verticalCenter
            text: "less"
            color: Util.alpha(root.fg, 0.35)
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
        }

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Repeater {
                model: [0.0, 0.25, 0.5, 0.75, 1.0]

                Rectangle {
                    required property int index
                    required property real modelData
                    width: root.cellSize
                    height: root.cellSize
                    radius: 1
                    color: modelData > 0
                        ? Util.alpha(Model.heatmapBaseColor, modelData)
                        : Util.alpha(root.fg, 0.08)
                }
            }
        }

        Text {
            textFormat: Text.PlainText
            anchors.verticalCenter: parent.verticalCenter
            text: "more"
            color: Util.alpha(root.fg, 0.35)
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
        }
    }
}

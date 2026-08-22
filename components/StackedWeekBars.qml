import QtQuick
import Quickshell
import qs.Commons
import qs.Ui
import "../Model.js" as Model

// Seven horizontal bars (Mon..Sun of the current ISO week), each stacked by
// category root and scaled against the busiest day.
Column {
    id: root

    property var bar: null
    property var days: []   // [{weekday, date, total_secs, is_future, is_peak, roots: [{name, secs}]}]
    readonly property color fg: bar ? bar.foreground : Color.foreground
    readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family

    readonly property real labelWidth: Style.space(32)
    readonly property real durationWidth: Style.space(44)
    readonly property real peakWidth: Style.space(48)
    readonly property real barWidth: width - labelWidth - durationWidth - peakWidth - Style.space(12)
    readonly property real rowHeight: Style.space(18)

    spacing: Style.space(4)

    readonly property real maxTotal: {
        var m = 0
        var list = root.days || []
        for (var i = 0; i < list.length; i++) {
            var v = Number(list[i].total_secs) || 0
            if (v > m) m = v
        }
        return m
    }

    // Inline category legend (roots present this week, fixed order)
    Row {
        visible: root.legendRoots.length > 0
        spacing: Style.space(10)

        Repeater {
            model: root.legendRoots

            Row {
                required property string modelData
                spacing: Style.space(4)

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Style.space(7)
                    height: Style.space(7)
                    radius: 2
                    color: Model.categoryColor(modelData)
                }

                Text {
                    textFormat: Text.PlainText
                    anchors.verticalCenter: parent.verticalCenter
                    text: modelData
                    color: Util.alpha(root.fg, 0.55)
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.caption
                }
            }
        }
    }

    readonly property var legendRoots: {
        var present = {}
        var list = root.days || []
        for (var i = 0; i < list.length; i++) {
            var roots = list[i].roots || []
            for (var j = 0; j < roots.length; j++) {
                present[roots[j].name] = true
            }
        }
        var out = []
        for (var k = 0; k < Model.WEEK_ROOT_ORDER.length; k++) {
            if (present[Model.WEEK_ROOT_ORDER[k]]) out.push(Model.WEEK_ROOT_ORDER[k])
        }
        return out
    }

    // Day rows
    Column {
        width: parent.width
        spacing: 2

        Repeater {
            model: root.days

            Item {
                required property int index
                required property var modelData
                width: parent.width
                height: root.rowHeight

                readonly property bool isFuture: modelData.is_future === true
                readonly property bool isPeak: modelData.is_peak === true
                readonly property real total: Number(modelData.total_secs) || 0

                // Weekday label
                Text {
                    textFormat: Text.PlainText
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.labelWidth
                    text: modelData.weekday || ""
                    color: isFuture ? Util.alpha(root.fg, 0.3) : root.fg
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.bodySmall
                    font.bold: !isFuture && total > 0
                }

                // Duration
                Text {
                    textFormat: Text.PlainText
                    anchors.left: parent.left
                    anchors.leftMargin: root.labelWidth
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.durationWidth
                    horizontalAlignment: Text.AlignRight
                    text: isFuture ? "" : Model.formatDurationShort(total)
                    color: Util.alpha(root.fg, 0.55)
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.bodySmall
                }

                // Stacked bar
                Item {
                    anchors.left: parent.left
                    anchors.leftMargin: root.labelWidth + root.durationWidth + Style.space(12)
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.barWidth
                    height: Style.space(10)

                    Row {
                        anchors.fill: parent
                        spacing: 0

                        Repeater {
                            // Segments sorted in the fixed week-root order
                            model: {
                                var order = Model.WEEK_ROOT_ORDER
                                var roots = modelData.roots || []
                                return roots.slice().sort(function(a, b) {
                                    var ia = order.indexOf(a.name)
                                    var ib = order.indexOf(b.name)
                                    if (ia < 0) ia = order.length
                                    if (ib < 0) ib = order.length
                                    return ia - ib
                                })
                            }

                            Rectangle {
                                required property int index
                                required property var modelData
                                readonly property real frac: root.maxTotal > 0
                                    ? (Number(modelData.secs) || 0) / root.maxTotal
                                    : 0

                                width: frac * parent.width
                                height: parent.height
                                radius: index === 0 ? 0 : 0
                                color: Model.categoryColor(modelData.name)
                            }
                        }
                    }

                    // Zero-activity dot
                    Text {
                        textFormat: Text.PlainText
                        visible: !isFuture && total <= 0
                        text: "\u00b7"
                        color: Util.alpha(root.fg, 0.35)
                        font.family: root.fontFamily
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                // Peak annotation
                Text {
                    textFormat: Text.PlainText
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: root.peakWidth
                    horizontalAlignment: Text.AlignRight
                    text: isPeak ? "\u2190 peak" : ""
                    color: Util.alpha(root.fg, 0.55)
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.caption
                }
            }
        }
    }
}

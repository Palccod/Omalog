import QtQuick
import Quickshell
import qs.Commons
import qs.Ui
import "../Model.js" as Model

// 24 vertical bars, one per hour, colored by the 5-band daylog spectrum.
Item {
    id: root

    property var bar: null
    property var hourly: []   // [{hour, duration}]
    readonly property color fg: bar ? bar.foreground : Color.foreground
    readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family

    readonly property real chartHeight: Style.space(72)
    readonly property real axisHeight: Style.font.caption + Style.space(4)

    implicitHeight: chartHeight + axisHeight

    readonly property real maxDuration: {
        var m = 0
        var list = root.hourly || []
        for (var i = 0; i < list.length; i++) {
            var v = Number(list[i].duration) || 0
            if (v > m) m = v
        }
        return m
    }

    Item {
        id: chartArea
        width: parent.width
        height: root.chartHeight

        Repeater {
            model: root.hourly.length > 0 ? root.hourly.length : 24

            Item {
                required property int index
                // Index into hourly directly: with required properties present,
                // modelData is not injected into the delegate.
                readonly property var entry: root.hourly[index] || {}
                readonly property int hour: {
                    var h = Number(entry.hour)
                    return isNaN(h) ? index : h
                }
                readonly property real duration: Number(entry.duration) || 0
                readonly property real barWidth: chartArea.width / 24

                x: hour * barWidth
                width: Math.max(2, barWidth - 1)
                height: chartArea.height

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: root.maxDuration > 0
                        ? Math.max(duration > 0 ? 2 : 0,
                                   (duration / root.maxDuration) * (chartArea.height - 2))
                        : 0
                    radius: 1
                    color: Model.spectrumColor(hour)
                }
            }
        }
    }

    // Hour axis
    Item {
        id: axisArea
        anchors.top: chartArea.bottom
        anchors.topMargin: Style.space(2)
        width: parent.width
        height: root.axisHeight

        Repeater {
            model: [0, 6, 12, 18, 23]

            Text {
                textFormat: Text.PlainText
                required property int index
                required property var modelData
                x: Math.min(axisArea.width - implicitWidth,
                            (modelData / 24) * axisArea.width)
                text: modelData < 10 ? "0" + modelData : "" + modelData
                color: Util.alpha(root.fg, 0.35)
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
            }
        }
    }
}

import QtQuick
import Quickshell
import qs.Commons
import qs.Ui
import "../Model.js" as Model

// Full-width barcode of today's activity. Each slot is colored by the
// dominant category root active during that slice of the day.
Item {
    id: root

    property var bar: null
    property var timeline: []   // [{timestamp, duration, category: [str, ...]}]
    property int slots: 96
    readonly property color fg: bar ? bar.foreground : Color.foreground
    readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family

    readonly property real barHeight: Style.space(22)
    readonly property real axisHeight: Style.font.caption + Style.space(4)

    implicitHeight: barHeight + axisHeight

    // [{root: string}] or null per slot
    readonly property var slotData: {
        var acc = []
        for (var i = 0; i < root.slots; i++) acc.push({})
        var slotSecs = 86400 / root.slots
        var events = root.timeline || []
        for (var e = 0; e < events.length; e++) {
            var ev = events[e]
            var d = new Date(ev.timestamp)
            if (isNaN(d.getTime())) continue
            var midnight = new Date(d.getFullYear(), d.getMonth(), d.getDate())
            var startSecs = (d.getTime() - midnight.getTime()) / 1000
            var endSecs = startSecs + (Number(ev.duration) || 0)
            var cat = ev.category || []
            var rootName = (cat.length > 0 && cat[0]) ? cat[0] : "Uncategorized"
            var s0 = Math.max(0, Math.floor(startSecs / slotSecs))
            var s1 = Math.min(root.slots - 1, Math.floor((endSecs - 0.001) / slotSecs))
            for (var s = s0; s <= s1; s++) {
                var ovStart = Math.max(startSecs, s * slotSecs)
                var ovEnd = Math.min(endSecs, (s + 1) * slotSecs)
                var overlap = ovEnd - ovStart
                if (overlap > 0) {
                    acc[s][rootName] = (acc[s][rootName] || 0) + overlap
                }
            }
        }
        var out = []
        for (var j = 0; j < root.slots; j++) {
            var best = null
            var bestV = 0
            var has = false
            for (var k in acc[j]) {
                has = true
                if (acc[j][k] > bestV) {
                    bestV = acc[j][k]
                    best = k
                }
            }
            out.push(has ? { root: best } : null)
        }
        return out
    }

    // Barcode
    Item {
        id: barcodeArea
        width: parent.width
        height: root.barHeight

        Repeater {
            model: root.slots

            Rectangle {
                required property int index
                readonly property var slot: root.slotData ? root.slotData[index] : null

                x: index * (barcodeArea.width / root.slots)
                width: Math.max(1, barcodeArea.width / root.slots - 1)
                height: barcodeArea.height
                radius: 1
                color: slot ? Model.categoryColor(slot.root) : Util.alpha(root.fg, 0.07)
            }
        }
    }

    // Hour axis
    Item {
        id: axisArea
        anchors.top: barcodeArea.bottom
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

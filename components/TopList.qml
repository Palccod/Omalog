import QtQuick
import Quickshell
import qs.Commons
import qs.Ui
import "../Model.js" as Model

Column {
    id: root

    property var bar: null
    property string title: ""
    property var items: []           // [{name, duration_secs}] or [{domain, duration_secs}]
    property string barColorKey: ""  // "app", "category", "domain"
    property bool isDomainList: false
    readonly property color fg: bar ? bar.foreground : Color.foreground
    readonly property string fontFamily: bar ? bar.fontFamily : Style.font.family

    spacing: Style.space(3)

    // Section header
    SectionLabel {
        bar: root.bar
        label: root.title
        width: parent.width
    }

    // Loading state
    Text {
        textFormat: Text.PlainText
        visible: root.items.length === 0
        text: "No data yet"
        color: Util.alpha(root.fg, 0.3)
        font.family: root.fontFamily
        font.pixelSize: Style.font.bodySmall
    }

    // Item rows
    Repeater {
        model: Math.min(root.items.length, 5)

        Row {
            id: entryRow
            width: parent.width
            spacing: Style.space(4)

            readonly property var item: root.items[index]
            readonly property real maxSecs: Model.topListMax(root.items, "duration_secs")
            readonly property real itemSecs: Number(item.duration_secs) || 0
            readonly property real barRatio: maxSecs > 0 ? itemSecs / maxSecs : 0
            readonly property real rankW: Style.space(14)
            readonly property real durW: Style.space(36)
            readonly property real barW: Style.space(40)
            readonly property real nameW: Math.max(Style.space(30),
                width - rankW - durW - barW - spacing * 3)

            // Rank number
            Text {
                textFormat: Text.PlainText
                anchors.verticalCenter: parent.verticalCenter
                text: (index + 1) + "."
                color: Util.alpha(root.fg, 0.3)
                font.family: root.fontFamily
                font.pixelSize: Style.font.bodySmall
                width: entryRow.rankW
            }

            // Name (takes the remaining width)
            Text {
                textFormat: Text.PlainText
                anchors.verticalCenter: parent.verticalCenter
                text: {
                    if (root.isDomainList) return item.domain || ""
                    var n = item.name
                    return Array.isArray(n) ? n.join(" \u203a ") : (n || "")
                }
                color: root.fg
                font.family: root.fontFamily
                font.pixelSize: Style.font.bodySmall
                font.bold: true
                elide: Text.ElideRight
                width: entryRow.nameW
            }

            // Duration
            Text {
                textFormat: Text.PlainText
                anchors.verticalCenter: parent.verticalCenter
                text: Model.formatDurationShort(itemSecs)
                color: root.fg
                font.family: root.fontFamily
                font.pixelSize: Style.font.bodySmall
                width: entryRow.durW
                horizontalAlignment: Text.AlignRight
            }

            // Bar
            Item {
                width: entryRow.barW
                height: parent.height
                anchors.verticalCenter: parent.verticalCenter

                Rectangle {
                    width: parent.width * barRatio
                    height: Style.space(4)
                    anchors.verticalCenter: parent.verticalCenter
                    radius: 1
                    color: {
                        if (root.barColorKey === "app") return "#8DBD8E"
                        if (root.barColorKey === "category") return Model.categoryColor(
                            Array.isArray(item.name) ? item.name[0] : "Uncategorized"
                        )
                        if (root.barColorKey === "domain") return "#73B4CA"
                        return Util.alpha(root.fg, 0.3)
                    }
                }
            }
        }
    }
}

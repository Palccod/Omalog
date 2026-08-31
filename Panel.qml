pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Commons
import qs.Ui
import "Model.js" as Model
import "components"

KeyboardPanel {
    id: root

    property var hostWidget: null
    property var omalogService: null

    // bar/anchorItem are REQUIRED properties on KeyboardPanel; without an
    // inline initializer the Loader-created component fails instantly (and
    // silently). Real values arrive via BarWidget.injectPanel() right after
    // load — null until then.
    bar: null
    anchorItem: null

    readonly property var service: root.omalogService
        || (root.bar && root.bar.shell && typeof root.bar.shell.serviceFor === "function"
            ? root.bar.shell.serviceFor("palccod.omalog")
            : null)
    readonly property var barIdentity: hostWidget || root
    readonly property color fg: root.bar ? root.bar.foreground : Color.foreground
    readonly property string fontFamily: root.bar ? root.bar.fontFamily : Style.font.family

    property bool opened: false
    open: opened
    owner: barIdentity
    focusTarget: keyCatcher

    function open() {
        opened = true
        if (service) service.onPanelOpened()
    }

    function close() {
        opened = false
        if (service) service.onPanelClosed()
    }

    function toggle() {
        opened ? close() : open()
    }

    function closeForPopoutSwitch() {
        opened = false
        if (service) service.onPanelClosed()
    }

    function cycleTab(delta) {
        if (!service) return
        var next = service.activeTab + delta
        if (next < 0) next = 2
        if (next > 2) next = 0
        service.activeTab = next
    }

    contentWidth: root.fittedContentWidth(Style.space(720))
    contentHeight: root.fittedContentHeight(scrollView.implicitHeight)

    PanelKeyCatcher {
        id: keyCatcher
        anchors.fill: parent

        onCloseRequested: root.close()
        onTabRequested: function(direction) {
            if (root.bar && typeof root.bar.switchPanelFrom === "function")
                root.bar.switchPanelFrom(root.barIdentity, direction)
        }
        onMoveRequested: function(dx, dy) {
            if (dx < 0) root.cycleTab(-1)
            else if (dx > 0) root.cycleTab(1)
        }
        onTextKey: function(value) {
            var key = String(value).toLowerCase()
            if (key === "1" && service) service.activeTab = 0
            else if (key === "2" && service) service.activeTab = 1
            else if (key === "3" && service) service.activeTab = 2
        }

        ScrollView {
            id: scrollView
            anchors.fill: parent
            clip: true
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff
            ScrollBar.vertical.policy: ScrollBar.AsNeeded

            Column {
                id: contentColumn
                width: scrollView.width - Style.space(8)
                spacing: Style.space(14)

                // ----- Header: tabs + tracker status -----
                Row {
                    width: parent.width
                    spacing: Style.space(8)

                    TabBar {
                        currentIndex: service ? service.activeTab : 0
                        onTabChanged: function(index) {
                            if (service) service.activeTab = index
                        }
                    }

                    Item { width: Style.space(4); height: 1 }

                    Text {
                        textFormat: Text.PlainText
                        anchors.verticalCenter: parent.verticalCenter
                        visible: service ? (service.lastError !== "" && service.trackerOnline) : false
                        text: "\u26a0 " + (service ? service.lastError : "")
                        color: Color.urgent
                        font.family: root.fontFamily
                        font.pixelSize: Style.font.caption
                        elide: Text.ElideRight
                        width: parent.width - Style.space(180)
                    }
                }

                // ----- Tracker offline banner -----
                Rectangle {
                    visible: service ? !service.trackerOnline : false
                    width: parent.width
                    height: offlineText.implicitHeight + Style.space(20)
                    radius: Style.cornerRadius
                    color: Util.alpha(Color.urgent, 0.1)

                    Column {
                        id: offlineText
                        anchors.centerIn: parent
                        width: parent.width - Style.space(24)
                        spacing: Style.space(4)

                        Text {
                            textFormat: Text.PlainText
                            width: parent.width
                            text: "ActivityWatch not detected"
                            color: root.fg
                            font.family: root.fontFamily
                            font.pixelSize: Style.font.subtitle
                            font.bold: true
                        }

                        Text {
                            textFormat: Text.PlainText
                            width: parent.width
                            wrapMode: Text.WordWrap
                            text: "Omalog reads ActivityWatch's local database. Run omalog/setup/setup-tracking.sh (inside the plugin folder) to install the tracker (activitywatch-bin from the AUR + awatcher), then reopen this panel. Add the ActivityWatch Web Extension in your browser for domain tracking."
                            color: Util.alpha(root.fg, 0.6)
                            font.family: root.fontFamily
                            font.pixelSize: Style.font.bodySmall
                        }
                    }
                }

                // ----- Watcher degraded banner -----
                Rectangle {
                    visible: service
                        ? (service.trackerOnline && service.watcherDegraded)
                        : false
                    width: parent.width
                    height: degradedColumn.implicitHeight + Style.space(20)
                    radius: Style.cornerRadius
                    color: Util.alpha(Color.urgent, 0.1)

                    Column {
                        id: degradedColumn
                        anchors.centerIn: parent
                        width: parent.width - Style.space(24)
                        spacing: Style.space(6)

                        Text {
                            textFormat: Text.PlainText
                            width: parent.width
                            text: "Tracking is degraded"
                            color: root.fg
                            font.family: root.fontFamily
                            font.pixelSize: Style.font.subtitle
                            font.bold: true
                        }

                        Text {
                            textFormat: Text.PlainText
                            width: parent.width
                            wrapMode: Text.WordWrap
                            text: service && service.degradedReason !== ""
                                ? service.degradedReason
                                : "The window watcher stopped reporting properly."
                            color: Util.alpha(root.fg, 0.6)
                            font.family: root.fontFamily
                            font.pixelSize: Style.font.bodySmall
                        }

                        Row {
                            spacing: Style.space(10)

                            Rectangle {
                                width: restartLabel.implicitWidth + Style.space(16)
                                height: restartLabel.implicitHeight + Style.space(8)
                                radius: Style.cornerRadius
                                color: Util.alpha(Color.urgent, 0.25)

                                Text {
                                    id: restartLabel
                                    anchors.centerIn: parent
                                    textFormat: Text.PlainText
                                    text: "Restart watcher"
                                    color: root.fg
                                    font.family: root.fontFamily
                                    font.pixelSize: Style.font.bodySmall
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: if (service) service.restartWatcher()
                                }
                            }

                            Text {
                                textFormat: Text.PlainText
                                anchors.verticalCenter: parent.verticalCenter
                                text: "systemctl --user restart aw-awatcher"
                                color: Util.alpha(root.fg, 0.4)
                                font.family: root.fontFamily
                                font.pixelSize: Style.font.caption
                            }
                        }
                    }
                }

                // ----- Loading state -----
                Text {
                    textFormat: Text.PlainText
                    visible: !service || (!service.hasData && service.busy)
                    text: "Loading\u2026"
                    color: Util.alpha(root.fg, 0.4)
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.body
                }

                // ===================== TODAY =====================
                Column {
                    visible: service ? (service.activeTab === 0 && service.hasData) : false
                    width: parent.width
                    spacing: Style.space(12)

                    SectionLabel {
                        bar: root.bar
                        width: parent.width
                        label: "Today \u00b7 " + Qt.formatDateTime(new Date(), "ddd, d MMM")
                    }

                    KpiStrip {
                        width: parent.width
                        bar: root.bar
                        kpiData: service ? service.todayData : ({})
                    }

                    SectionLabel {
                        bar: root.bar
                        width: parent.width
                        label: "Timeline \u00b7 so far"
                    }

                    TimelineBarcode {
                        width: parent.width
                        bar: root.bar
                        timeline: service && service.todayData.timeline ? service.todayData.timeline : []
                    }

                    Row {
                        width: parent.width
                        spacing: Style.space(12)

                        TopList {
                            width: (parent.width - Style.space(24)) / 3
                            bar: root.bar
                            title: "Top Apps"
                            items: service && service.todayData.top_apps ? service.todayData.top_apps : []
                            barColorKey: "app"
                        }

                        TopList {
                            width: (parent.width - Style.space(24)) / 3
                            bar: root.bar
                            title: "Top Categories"
                            items: service && service.todayData.top_categories ? service.todayData.top_categories : []
                            barColorKey: "category"
                        }

                        TopList {
                            width: (parent.width - Style.space(24)) / 3
                            bar: root.bar
                            title: "Top Domains"
                            items: service && service.todayData.top_domains ? service.todayData.top_domains : []
                            barColorKey: "domain"
                            isDomainList: true
                        }
                    }

                    SectionLabel {
                        bar: root.bar
                        width: parent.width
                        label: "Active Minutes per Hour"
                    }

                    HourlyChart {
                        width: parent.width
                        bar: root.bar
                        hourly: service && service.todayData.hourly ? service.todayData.hourly : []
                    }
                }

                // ----- Week loading placeholder -----
                Text {
                    textFormat: Text.PlainText
                    visible: service
                        && service.activeTab === 1
                        && service.trackerOnline
                        && service.weekData.tracker_online !== true
                    text: "Loading week\u2026"
                    color: Util.alpha(root.fg, 0.4)
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.body
                }

                // ===================== WEEK =====================
                Column {
                    visible: service ? (service.activeTab === 1 && service.weekData.tracker_online === true) : false
                    width: parent.width
                    spacing: Style.space(12)

                    SectionLabel {
                        bar: root.bar
                        width: parent.width
                        label: "This Week \u00b7 Mon \u2192 Sun"
                    }

                    // Stats: total / daily avg / best day
                    Row {
                        width: parent.width
                        spacing: Style.space(16)

                        StatPair {
                            label: "TOTAL ACTIVE"
                            value: service ? Model.formatDuration(service.weekData.total_active_secs) : "0m"
                        }

                        StatPair {
                            label: "DAILY AVG"
                            value: service
                                ? Model.formatDuration(service.weekData.daily_avg_secs)
                                  + " \u00b7 " + (service.weekData.avg_over_days || 0) + "d"
                                : "0m"
                        }

                        StatPair {
                            label: "BEST DAY"
                            value: service && service.weekData.best_day
                                ? Model.formatDuration(service.weekData.best_day.secs)
                                  + " \u00b7 " + service.weekData.best_day.date
                                : "\u2014"
                        }
                    }

                    StackedWeekBars {
                        width: parent.width
                        bar: root.bar
                        days: service && service.weekData.days ? service.weekData.days : []
                    }

                    Row {
                        width: parent.width
                        spacing: Style.space(12)

                        TopList {
                            width: (parent.width - Style.space(24)) / 3
                            bar: root.bar
                            title: "Top Apps \u00b7 7d"
                            items: service && service.weekData.top_apps ? service.weekData.top_apps : []
                            barColorKey: "app"
                        }

                        TopList {
                            width: (parent.width - Style.space(24)) / 3
                            bar: root.bar
                            title: "Top Categories \u00b7 7d"
                            items: service && service.weekData.top_categories ? service.weekData.top_categories : []
                            barColorKey: "category"
                        }

                        TopList {
                            width: (parent.width - Style.space(24)) / 3
                            bar: root.bar
                            title: "Top Domains \u00b7 7d"
                            items: service && service.weekData.top_domains ? service.weekData.top_domains : []
                            barColorKey: "domain"
                            isDomainList: true
                        }
                    }
                }

                // ----- Month loading placeholder -----
                Text {
                    textFormat: Text.PlainText
                    visible: service
                        && service.activeTab === 2
                        && service.trackerOnline
                        && service.monthData.tracker_online !== true
                    text: "Loading month\u2026"
                    color: Util.alpha(root.fg, 0.4)
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.body
                }

                // ===================== MONTH =====================
                Column {
                    visible: service ? (service.activeTab === 2 && service.monthData.tracker_online === true) : false
                    width: parent.width
                    spacing: Style.space(12)

                    SectionLabel {
                        bar: root.bar
                        width: parent.width
                        label: "This Month \u00b7 Year Heatmap"
                    }

                    Row {
                        width: parent.width
                        spacing: Style.space(16)

                        StatPair {
                            label: "TOTAL ACTIVE"
                            value: service ? Model.formatDuration(service.monthData.total_active_secs) : "0m"
                        }

                        StatPair {
                            label: "DAILY AVG"
                            value: service
                                ? Model.formatDuration(service.monthData.daily_avg_secs)
                                  + " \u00b7 " + (service.monthData.active_days || 0) + " active days"
                                : "0m"
                        }

                        StatPair {
                            label: "BEST DAY"
                            value: service && service.monthData.best_day
                                ? Model.formatDuration(service.monthData.best_day.secs)
                                  + " \u00b7 " + service.monthData.best_day.date
                                : "\u2014"
                        }
                    }

                    YearHeatmap {
                        width: parent.width
                        bar: root.bar
                        heatmap: service && service.monthData.heatmap ? service.monthData.heatmap : []
                        monthLabels: service && service.monthData.month_labels ? service.monthData.month_labels : []
                    }

                    Row {
                        width: parent.width
                        spacing: Style.space(12)

                        TopList {
                            width: (parent.width - Style.space(24)) / 3
                            bar: root.bar
                            title: "Top Apps \u00b7 30d"
                            items: service && service.monthData.top_apps ? service.monthData.top_apps : []
                            barColorKey: "app"
                        }

                        TopList {
                            width: (parent.width - Style.space(24)) / 3
                            bar: root.bar
                            title: "Top Categories \u00b7 30d"
                            items: service && service.monthData.top_categories ? service.monthData.top_categories : []
                            barColorKey: "category"
                        }

                        TopList {
                            width: (parent.width - Style.space(24)) / 3
                            bar: root.bar
                            title: "Top Domains \u00b7 30d"
                            items: service && service.monthData.top_domains ? service.monthData.top_domains : []
                            barColorKey: "domain"
                            isDomainList: true
                        }
                    }
                }
            }
        }
    }

    // Inline component: small label-over-value stat pair
    component StatPair: Column {
        id: pair
        property string label: ""
        property string value: ""
        spacing: 1

        Text {
            textFormat: Text.PlainText
            text: pair.label
            color: Util.alpha(root.fg, 0.4)
            font.family: root.fontFamily
            font.pixelSize: Style.font.bodySmall
        }

        Text {
            textFormat: Text.PlainText
            text: pair.value
            color: root.fg
            font.family: root.fontFamily
            font.pixelSize: Style.font.subtitle
            font.bold: true
        }
    }
}

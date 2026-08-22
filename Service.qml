import QtQuick
import Quickshell
import Quickshell.Io
import "Model.js" as Model

Item {
    id: root
    visible: false

    property var shell: null
    property var manifest: null
    property var pluginRegistry: null

    // --- State ---
    property bool trackerOnline: false
    property string lastError: ""
    property bool panelOpened: false
    property int activeTab: 0

    // --- Data objects (raw JSON payloads from omalog_data.py) ---
    property var todayData: ({})
    property var weekData: ({})
    property var monthData: ({})

    // --- Helper path ---
    readonly property string helperPath: {
        var url = String(Qt.resolvedUrl("omalog_data.py"))
        return decodeURIComponent(url.indexOf("file://") === 0 ? url.substring(7) : url)
    }

    // --- Sequential fetch queue (one helper process at a time) ---
    property var fetchQueue: []
    property string pendingCommand: ""
    readonly property bool busy: queryProcess.running
    readonly property bool hasData: todayData.tracker_online === true

    Process {
        id: queryProcess
        command: ["python3", root.helperPath, root.pendingCommand]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                // Last-resort bound: the helper enforces its own ceilings, so
                // anything larger than this is treated as hostile output
                // rather than buffered and parsed.
                var result = text.length > 4000000
                    ? { error: "payload too large", online: false }
                    : Model.parseJson(text)
                if (result.error) {
                    root.lastError = String(result.error)
                    if (result.online === false) root.trackerOnline = false
                } else {
                    root.lastError = ""
                    root.applyResult(root.pendingCommand, result)
                }
                Qt.callLater(root.runNext)
            }
        }
        stderr: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                if (text) {
                    root.lastError = String(text).trim().substring(0, 200)
                }
            }
        }
    }

    Process {
        id: statusProcess
        command: ["python3", root.helperPath, "status"]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                var result = text.length > 65536
                    ? { online: false }
                    : Model.parseJson(text)
                root.trackerOnline = !!result.online
                // Prime the bar tooltip with today's active time right away.
                if (root.trackerOnline && !root.hasData && !root.busy) {
                    root.fetchQueue = ["today"]
                    root.runNext()
                }
            }
        }
        Component.onCompleted: running = true
    }

    // --- Live refresh for the Today tab while the panel is open ---
    Timer {
        interval: 5000
        repeat: true
        running: root.panelOpened
        onTriggered: {
            if (!root.busy) {
                root.fetchQueue = ["today"]
                root.runNext()
            }
        }
    }

    // --- Slower refresh for Week / Month ---
    Timer {
        interval: 30000
        repeat: true
        running: root.panelOpened
        onTriggered: {
            if (!root.busy) {
                root.fetchQueue = ["week", "month"]
                root.runNext()
            }
        }
    }

    // --- Background refresh so the bar tooltip stays current even while
    //     the panel is closed ---
    Timer {
        interval: 30000
        repeat: true
        running: root.trackerOnline
        onTriggered: {
            if (!root.busy) {
                root.fetchQueue = ["today"]
                root.runNext()
            }
        }
    }

    // --- Functions ---

    function runNext() {
        if (queryProcess.running) return
        if (fetchQueue.length === 0) return
        pendingCommand = fetchQueue.shift()
        queryProcess.running = true
    }

    function fetchAll() {
        fetchQueue = ["today", "week", "month"]
        runNext()
    }

    function fetchTab(index) {
        var cmd = index === 0 ? "today" : index === 1 ? "week" : "month"
        if (!root.busy) {
            fetchQueue = [cmd]
            runNext()
        }
    }

    function applyResult(command, result) {
        if (command === "today") {
            root.todayData = result
            if (result.tracker_online !== undefined)
                root.trackerOnline = result.tracker_online !== false
        } else if (command === "week") {
            root.weekData = result
        } else if (command === "month") {
            root.monthData = result
        }
    }

    function onPanelOpened() {
        root.panelOpened = true
        statusProcess.running = true
        fetchAll()
    }

    onActiveTabChanged: {
        if (!panelOpened || busy) return
        var data = activeTab === 0 ? todayData : activeTab === 1 ? weekData : monthData
        if (!data || data.tracker_online !== true) fetchTab(activeTab)
    }

    function onPanelClosed() {
        root.panelOpened = false
    }

    function checkStatus() {
        statusProcess.running = true
    }
}

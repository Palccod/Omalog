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
    property bool watcherDegraded: false
    property string degradedReason: ""
    property string lastError: ""
    property bool panelOpened: false
    property int activeTab: 0

    // Rolling tail of helper stderr, capped during collection.
    property string stderrTail: ""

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

    // Data sinks accumulate stdout through SplitParser so the size cap is
    // enforced WHILE data arrives, not after the stream has been buffered.
    // On overflow the helper is killed and the fetch degrades to an error.
    Process {
        id: queryProcess
        command: ["python3", root.helperPath, root.pendingCommand]

        property string collected: ""
        property bool overflowed: false

        stdout: SplitParser {
            onRead: function(chunk) {
                if (queryProcess.overflowed) return
                queryProcess.collected += chunk
                if (queryProcess.collected.length > 4000000) {
                    queryProcess.overflowed = true
                    queryProcess.collected = ""
                    queryProcess.running = false
                }
            }
        }
        stderr: SplitParser {
            onRead: function(chunk) {
                root.stderrTail = (root.stderrTail + chunk).slice(-300)
            }
        }

        onExited: {
            if (queryProcess.overflowed) {
                root.lastError = "payload too large"
            } else {
                var result = Model.parseJson(queryProcess.collected)
                if (result.error) {
                    root.lastError = String(result.error)
                    if (result.online === false) root.trackerOnline = false
                } else {
                    root.lastError = ""
                    root.applyResult(root.pendingCommand, result)
                }
            }
            queryProcess.collected = ""
            queryProcess.overflowed = false
            Qt.callLater(root.runNext)
        }
    }

    Process {
        id: statusProcess
        command: ["python3", root.helperPath, "status"]

        property string collected: ""
        property bool overflowed: false

        stdout: SplitParser {
            onRead: function(chunk) {
                if (statusProcess.overflowed) return
                statusProcess.collected += chunk
                if (statusProcess.collected.length > 65536) {
                    statusProcess.overflowed = true
                    statusProcess.collected = ""
                    statusProcess.running = false
                }
            }
        }

        onExited: {
            var result = statusProcess.overflowed
                ? {} : Model.parseJson(statusProcess.collected)
            root.trackerOnline = !!result.online
            // Watcher health comes along with the status payload.
            var health = result.watcher || {}
            root.watcherDegraded = !!health.degraded
            root.degradedReason = health.reason || ""
            // Prime the bar tooltip with today's active time right away.
            if (root.trackerOnline && !root.hasData && !root.busy) {
                root.fetchQueue = ["today"]
                root.runNext()
            }
            statusProcess.collected = ""
            statusProcess.overflowed = false
        }
        Component.onCompleted: running = true
    }

    // Re-check while offline so the widget recovers on its own when the
    // tracker starts after the shell (otherwise status is only re-checked
    // when the panel is opened).
    Timer {
        interval: 60000
        repeat: true
        running: !root.trackerOnline
        onTriggered: {
            if (!statusProcess.running) root.checkStatus()
        }
    }

    // --- Watcher restart (one-click fix for a degraded awatcher) ---
    Process {
        id: restartProcess
        command: ["systemctl", "--user", "restart", "aw-awatcher.service"]
        onExited: {
            restartCheck.restart()
            recoveryCheck.restart()
        }
    }

    // Named heartbeats start immediately after a restart, but the health
    // check needs a couple of minutes of them before the 15-minute window
    // clears — re-check twice.
    Timer {
        id: restartCheck
        interval: 8000
        onTriggered: root.checkStatus()
    }

    Timer {
        id: recoveryCheck
        interval: 180000
        onTriggered: root.checkStatus()
    }

    function restartWatcher() {
        root.watcherDegraded = false
        root.degradedReason = ""
        if (!restartProcess.running) restartProcess.running = true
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
        stderrTail = ""
        queryProcess.running = true
    }

    function fetchAll() {
        fetchQueue = ["today", "week", "month"]
        runNext()
    }

    function fetchTab(index) {
        var cmd = index === 0 ? "today" : index === 1 ? "week" : "month"
        // Queue (not drop) when a fetch is already running — a tab click
        // during a refresh must still land once the helper is free.
        fetchQueue = [cmd]
        runNext()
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

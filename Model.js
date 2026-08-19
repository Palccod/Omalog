.pragma library

// ---------------------------------------------------------------------------
// Duration formatting
// ---------------------------------------------------------------------------

function formatDuration(secs) {
    var v = Number(secs) || 0
    if (v <= 0) return "0m"
    var h = Math.floor(v / 3600)
    var m = Math.floor((v % 3600) / 60)
    if (h > 0 && m > 0) return h + "h " + m + "m"
    if (h > 0) return h + "h"
    return m + "m"
}

function formatDurationShort(secs) {
    var v = Number(secs) || 0
    if (v <= 0) return "0m"
    var h = Math.floor(v / 3600)
    var m = Math.floor((v % 3600) / 60)
    if (h > 0) return h + "h" + (m > 0 ? m + "m" : "")
    return m + "m"
}

function formatWindow(start, end) {
    var fmt = function(h) {
        if (h === 0) return "12am"
        if (h < 12) return h + "am"
        if (h === 12) return "12pm"
        return (h - 12) + "pm"
    }
    return fmt(start) + " \u2013 " + fmt(end)
}

function formatPatternShift(shift) {
    if (!shift) return ""
    var sign = shift.delta_secs >= 0 ? "+" : "\u2212"
    return sign + formatDurationShort(Math.abs(shift.delta_secs)) + " " + shift.category_root + " vs " + shift.weekday
}

// ---------------------------------------------------------------------------
// Category color mapping (matching Daylog theme tokens)
// ---------------------------------------------------------------------------

var colorWork = "#E59A6E"
var colorComms = "#DEBF6C"
var colorMedia = "#8DBD8E"
var colorBrowsing = "#73B4CA"
var colorDocuments = "#7E83C9"
var colorUncategorized = "#606060"

var WEEK_ROOT_ORDER = ["Work", "Comms", "Media", "Browsing", "Documents", "Uncategorized"]

function categoryColor(root) {
    switch (root) {
    case "Work":      return colorWork
    case "Comms":     return colorComms
    case "Media":     return colorMedia
    case "Browsing":  return colorBrowsing
    case "Documents": return colorDocuments
    default:          return colorUncategorized
    }
}

// Spectrum colors for hourly chart (5-band: hour-of-day)
function spectrumColor(hour) {
    if (hour <= 4)  return colorWork
    if (hour <= 9)  return colorComms
    if (hour <= 14) return colorMedia
    if (hour <= 19) return colorBrowsing
    return colorDocuments
}

// ---------------------------------------------------------------------------
// Heatmap intensity
// ---------------------------------------------------------------------------

function heatmapOpacity(value, maxValue) {
    if (value <= 0 || maxValue <= 0) return 0.0
    var ratio = value / maxValue
    if (ratio < 0.01) return 0.0
    if (ratio < 0.25) return 0.25
    if (ratio < 0.50) return 0.50
    if (ratio < 0.75) return 0.75
    return 1.0
}

var heatmapBaseColor = "#E59A6E"

// ---------------------------------------------------------------------------
// JSON parsing helpers
// ---------------------------------------------------------------------------

function parseJson(text) {
    try { return JSON.parse(String(text || "{}")) }
    catch (e) { return {} }
}

function safeGet(obj, path, fallback) {
    if (!obj) return fallback
    var parts = path.split(".")
    var current = obj
    for (var i = 0; i < parts.length; i++) {
        if (current === null || current === undefined) return fallback
        current = current[parts[i]]
    }
    return (current !== null && current !== undefined) ? current : fallback
}

// ---------------------------------------------------------------------------
// Top list helpers
// ---------------------------------------------------------------------------

function topListMax(list, key) {
    if (!list || list.length === 0) return 0
    var max = 0
    for (var i = 0; i < list.length; i++) {
        var v = Number(list[i][key]) || 0
        if (v > max) max = v
    }
    return max
}

// ---------------------------------------------------------------------------
// Week day helpers
// ---------------------------------------------------------------------------

function weekdayLabel(dateStr) {
    // Returns short weekday from ISO date string like "2026-08-18"
    try {
        var d = new Date(dateStr)
        return d.toLocaleDateString(Qt.locale(), { weekday: "short" })
    } catch (e) {
        return ""
    }
}

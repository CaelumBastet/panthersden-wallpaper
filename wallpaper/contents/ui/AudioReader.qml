// AudioReader — polls the audio bridge's intensity file and exposes a
// continuous `intensity` value (0..1) plus an edge-triggered `peak` bool
// that fires briefly on each rising threshold cross.
//
// Pipeline: Cava (systemd user service) writes raw bars to a fifo at
// $XDG_RUNTIME_DIR/panthersden-cava → Python bridge (panthersden-audio-
// bridge.service) reads the fifo, computes max-bar intensity, atomically
// rewrites $XDG_RUNTIME_DIR/panthersden-intensity as a "0".."255" text
// file → this AudioReader polls that file via XHR at 30 fps.
//
// Graceful fallback: missing file / dead service / no music playing
// → intensity stays 0, peak stays false; rest of scene runs unaffected.
//
// Path resolution: StandardPaths.writableLocation(RuntimeLocation) gives
// the user's $XDG_RUNTIME_DIR as a file:// URL — no UID hardcoding.
import QtQuick
import QtCore

Item {
    id: reader

    property bool enabled: true

    // 0..1, raw current intensity (last successful poll). Stays 0 when the
    // bridge isn't writing.
    property real intensity: 0

    // Length-32 array of 0..1 bar values for the visualizer. Empty array
    // (length 0) when the bridge isn't writing.
    property var bars: []

    // Edge-triggered: goes true for ~peakHoldMs whenever intensity rises
    // through the threshold from below. Wallpaper effects (e.g. star
    // sprite swap) read this to "pop" on each new peak instead of
    // sustaining on a held high value.
    property bool peak: false

    // Tunables.
    property real peakRiseThreshold: 0.50
    property real peakFallThreshold: 0.30   // hysteresis — armed again only after dropping below this
    property int  peakHoldMs: 250
    property int  pollIntervalMs: 33        // ~30 fps

    readonly property string _intensityUrl:
        StandardPaths.writableLocation(StandardPaths.RuntimeLocation) + "/panthersden-intensity"

    // Internal state for the rising-edge detector. `_armed` becomes true
    // once intensity has dipped below peakFallThreshold; only then can the
    // next rise above peakRiseThreshold fire a new peak.
    property real _prevIntensity: 0
    property bool _armed: true

    Timer {
        id: pollTimer
        interval: reader.pollIntervalMs
        repeat: true
        running: reader.enabled
        onTriggered: reader._poll()
    }

    Timer {
        id: peakHoldTimer
        interval: reader.peakHoldMs
        repeat: false
        onTriggered: reader.peak = false
    }

    function _poll() {
        const xhr = new XMLHttpRequest()
        xhr.onreadystatechange = function() {
            if (xhr.readyState !== XMLHttpRequest.DONE) return
            // Local file XHR returns status 0 on success in some Qt builds.
            if (xhr.status === 200 || xhr.status === 0) {
                reader._parse(xhr.responseText)
            } else {
                reader._apply(0)
            }
        }
        try {
            xhr.open("GET", reader._intensityUrl)
            xhr.send()
        } catch (e) {
            reader._apply(0)
        }
    }

    // Parse "intensity,bar1,bar2,...,barN\n" — first int is intensity,
    // rest are the bar values for the visualizer. Tolerates the
    // intensity-only legacy format too (no trailing bars).
    function _parse(text) {
        if (!text) { reader._apply(0); return }
        const parts = text.trim().split(",")
        const intRaw = parseInt(parts[0])
        if (isNaN(intRaw)) { reader._apply(0); return }
        if (parts.length > 1) {
            const newBars = new Array(parts.length - 1)
            for (let i = 1; i < parts.length; i++) {
                const v = parseInt(parts[i])
                newBars[i - 1] = isNaN(v) ? 0 : Math.max(0, Math.min(255, v)) / 255.0
            }
            bars = newBars
        }
        _apply(Math.max(0, Math.min(255, intRaw)) / 255.0)
    }

    function _apply(norm) {
        if (_armed && norm >= peakRiseThreshold) {
            peak = true
            _armed = false
            peakHoldTimer.restart()
        } else if (!_armed && norm < peakFallThreshold) {
            _armed = true
        }
        _prevIntensity = norm
        intensity = norm
    }
}

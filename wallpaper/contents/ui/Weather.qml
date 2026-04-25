// Weather controller — state machine + scheduler + renderer Loader.
//
// State machine:
//   idle ──[Timer fires]──> active(<event>) ──[duration elapsed]──> idle ─...
//
// Active event renders via Loader; only one weather effect at a time.
//
// Scheduling: when state==idle, _idleTimer fires after a random gap drawn
// from the (min, max) range mapped from `weatherFrequency`. On fire, pick a
// random event from the valid list (aurora only at night) and transition.
//
// Forcing: if `forceWeather` is non-empty, the scheduler is disabled and
// state is pinned to that event. Used by both the kcfg `debugForceWeather`
// and the `_devForceWeather` override in main.qml.
//
// Night-only events: aurora is gated by cyclePhase (only night/deep-night
// phases). If the random pick lands on aurora during day, fall back to
// re-rolling without it.
//
// Same Qt 6 ComponentBehavior gotcha as CloudLayer.qml: the inline
// `Component { ... AuroraLayer { cyclePhase: weather.cyclePhase } }` bindings
// reach into the document-scope `weather` id. Without `pragma
// ComponentBehavior: Bound`, those references silently resolve to undefined.
pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: weather

    required property real cyclePhase
    required property string weatherFrequency  // "off" | "rare" | "normal" | "frequent"
    required property string forceWeather      // "" | "rain" | "snow" | "fog" | "lightning" | "aurora"

    // Current state. "idle" or one of the 5 event names.
    property string state: "idle"

    // Phase-derived gate: aurora & a few others want night.
    readonly property bool isNight: cyclePhase < 0.18 || cyclePhase > 0.82

    // (minMs, maxMs) gap between events for each frequency setting.
    function _gapRange() {
        switch (weatherFrequency) {
            case "off":      return [0, 0]
            case "rare":     return [60 * 60 * 1000, 90 * 60 * 1000]
            case "frequent": return [10 * 60 * 1000, 20 * 60 * 1000]
            case "normal":
            default:         return [30 * 60 * 1000, 40 * 60 * 1000]
        }
    }

    // Per-event duration range (ms).
    function _durationRange(ev) {
        switch (ev) {
            case "lightning": return [8000, 25000]
            case "aurora":    return [120000, 180000]
            default:          return [60000, 180000]   // rain/snow/fog
        }
    }

    function _randIntInclusive(lo, hi) {
        return lo + Math.floor(Math.random() * (hi - lo + 1))
    }

    function _pickEvent() {
        // Build candidate list, gating night-only effects.
        const pool = ["rain", "snow", "fog", "lightning"]
        if (isNight) pool.push("aurora")
        return pool[Math.floor(Math.random() * pool.length)]
    }

    function _scheduleNextIdleGap() {
        if (weatherFrequency === "off" || forceWeather !== "") return
        const r = _gapRange()
        _idleTimer.interval = _randIntInclusive(r[0], r[1])
        _idleTimer.restart()
    }

    function _startEvent(ev) {
        state = ev
        const r = _durationRange(ev)
        _activeTimer.interval = _randIntInclusive(r[0], r[1])
        _activeTimer.restart()
    }

    function _endEvent() {
        state = "idle"
        _activeTimer.stop()
        _scheduleNextIdleGap()
    }

    Timer {
        id: _idleTimer
        repeat: false
        onTriggered: {
            if (weather.forceWeather !== "") return
            if (weather.state !== "idle") return
            weather._startEvent(weather._pickEvent())
        }
    }

    Timer {
        id: _activeTimer
        repeat: false
        onTriggered: weather._endEvent()
    }

    // Force-mode handling: when forceWeather is set, pin state to it and
    // halt the scheduler. When cleared, return to idle and reschedule.
    onForceWeatherChanged: _applyForce()
    Component.onCompleted: _applyForce()

    function _applyForce() {
        if (forceWeather !== "") {
            _idleTimer.stop()
            _activeTimer.stop()
            state = forceWeather
        } else {
            state = "idle"
            _scheduleNextIdleGap()
        }
    }

    // Active renderer. Loader's sourceComponent flips to the matching
    // component for the current state. `idle` loads nothing.
    Loader {
        id: rendererLoader
        anchors.fill: parent
        sourceComponent: {
            switch (weather.state) {
                case "rain":      return rainComp
                case "snow":      return snowComp
                case "fog":       return fogComp
                case "lightning": return lightningComp
                case "aurora":    return auroraComp
                default:          return null
            }
        }
    }

    Component { id: rainComp;      RainLayer      { anchors.fill: parent } }
    Component { id: snowComp;      SnowLayer      { anchors.fill: parent } }
    Component { id: fogComp;       FogLayer       { anchors.fill: parent } }
    Component { id: lightningComp; LightningLayer { anchors.fill: parent } }
    Component { id: auroraComp;    AuroraLayer    { anchors.fill: parent; cyclePhase: weather.cyclePhase } }
}

// Spawner: every spawnIntervalMin..spawnIntervalMax milliseconds while it's
// night, fires the inner ShootingStar with a randomized vector and color.
//
// Color is randomly picked from the 4 *visible* palette anchors per fire
// (electric blue, silver white, jade green, royal purple — skip AMOLED black).
// This is Caelum's spec override for "pizzazz" — see project memory.
//
// Only spawns during night phases (cyclePhase < 0.20 || > 0.80) so streaks
// don't fire over a daylight sky.
import QtQuick

Item {
    id: spawner

    required property real cyclePhase

    // Tuning. Spec calls for 30s..2min in production; bump down for dev iteration.
    property int spawnIntervalMin: 30000   // 30s
    property int spawnIntervalMax: 120000  // 2 min
    property int streakDurationMin: 400
    property int streakDurationMax: 800

    readonly property var _visiblePalette: ["#00B4D8", "#E5E5E5", "#00E5A0", "#7B2FBE"]

    function _isNight(phase) {
        return phase < 0.20 || phase > 0.80
    }

    function _randInRange(lo, hi) {
        return lo + Math.random() * (hi - lo)
    }

    function _scheduleNext() {
        spawn.interval = _randInRange(spawnIntervalMin, spawnIntervalMax)
        spawn.restart()
    }

    function _fireOne() {
        const w = spawner.width
        const h = spawner.height
        if (w <= 0 || h <= 0) return

        // Pick a starting edge: 0 = top, 1 = right edge upper portion.
        // Either way the streak ends in the upper sky region, sloped downward.
        const fromTop = Math.random() < 0.7
        let sx, sy, ex, ey
        // Diagonal angle ~30-60 degrees from horizontal.
        const angleDeg = _randInRange(30, 60)
        const angleRad = angleDeg * Math.PI / 180
        const dist = _randInRange(280, 520)

        if (fromTop) {
            // Start somewhere along the top edge, go down-and-out toward right or left.
            sx = _randInRange(0, w)
            sy = _randInRange(-20, h * 0.15)
            const goRight = Math.random() < 0.5
            ex = sx + (goRight ? 1 : -1) * dist * Math.cos(angleRad)
            ey = sy + dist * Math.sin(angleRad)
        } else {
            // Start off the right edge upper portion, fall down-and-left.
            sx = w + _randInRange(0, 40)
            sy = _randInRange(0, h * 0.4)
            ex = sx - dist * Math.cos(angleRad)
            ey = sy + dist * Math.sin(angleRad)
        }

        const color = _visiblePalette[Math.floor(Math.random() * _visiblePalette.length)]
        const dur = _randInRange(streakDurationMin, streakDurationMax)
        meteor.fire(sx, sy, ex, ey, color, dur)
    }

    Timer {
        id: spawn
        repeat: false
        running: spawner._isNight(spawner.cyclePhase) && spawner.width > 0
        interval: 5000  // first spawn waits 5s after becoming night
        onTriggered: {
            spawner._fireOne()
            spawner._scheduleNext()
        }
    }

    // Re-arm when day -> night transition flips _isNight true.
    onCyclePhaseChanged: {
        if (_isNight(cyclePhase) && !spawn.running) {
            spawn.interval = 5000
            spawn.restart()
        }
    }

    ShootingStar {
        id: meteor
        anchors.fill: parent
    }
}

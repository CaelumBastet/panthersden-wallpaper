// Lightning — purple pre-tint that fades in, then 2–4 stuttered white
// flashes, then the pre-tint fades back out. Loops indefinitely while
// the layer is loaded; Weather.qml controls how long the lightning
// event runs (8–25 s default), so a single event sees 2–4 strikes
// roughly evenly spread across that window.
//
// Per spec: 80–150 ms flash, 1–2 s pre-tint prior, 2–4 repeats per
// strike. Strike-to-strike cooldown is 2–7 s of dark sky.
//
// Imperative state machine via three Timers (delay-to-next-flash,
// flash-off, strike-cooldown). Property animations via Behavior on the
// pre-tint; flashes snap instantly to mimic real lightning (no ramp
// on the white).
import QtQuick

Item {
    id: lightning

    // 0..~0.4 — purple pre-tint opacity. Behavior makes the rise/fall smooth.
    property real purplePulse: 0
    Behavior on purplePulse { NumberAnimation { duration: 900; easing.type: Easing.InOutQuad } }

    // 0..1 — current flash brightness. Snaps on/off, value baked per-flash
    // from per-strike intensity × per-flash brightness jitter.
    property real flashIntensity: 0

    property int _flashesRemaining: 0
    property real _strikeIntensity: 1.0   // 0.55..1.0 per strike — distance/severity

    Component.onCompleted: _startStrike()

    function _startStrike() {
        // Strike shape varies wildly — short blips (3 flashes) to long
        // rumbling bursts (15+). Per-strike intensity controls overall
        // brightness (distant strikes feel weaker). Pre-tint depth jitters
        // independently so build-up tension also varies.
        _flashesRemaining = 3 + Math.floor(Math.random() * 13)   // 3..15
        _strikeIntensity = 0.55 + Math.random() * 0.45            // 0.55..1.0
        purplePulse = 0.18 + Math.random() * 0.22                 // 0.18..0.40
        _delayTimer.interval = 1000 + Math.floor(Math.random() * 1000)
        _delayTimer.start()
    }

    function _doFlash() {
        // Per-flash brightness jitter — some flashes nearly full, some dim.
        const brightness = 0.45 + Math.random() * 0.55           // 0.45..1.0
        flashIntensity = brightness * _strikeIntensity
        _flashOffTimer.interval = 25 + Math.floor(Math.random() * 45)   // 25..70 ms
        _flashOffTimer.start()
    }

    Timer {
        id: _delayTimer
        repeat: false
        onTriggered: lightning._doFlash()
    }

    Timer {
        id: _flashOffTimer
        repeat: false
        onTriggered: {
            lightning.flashIntensity = 0
            lightning._flashesRemaining -= 1
            if (lightning._flashesRemaining > 0) {
                _delayTimer.interval = 25 + Math.floor(Math.random() * 110)   // 25..135 ms
                _delayTimer.start()
            } else if (Math.random() < 0.35) {
                // ~35% chance of a sub-burst — a short trailing flurry after
                // the main strike, with a slightly longer pause before it.
                lightning._flashesRemaining = 2 + Math.floor(Math.random() * 5)   // 2..6
                _delayTimer.interval = 150 + Math.floor(Math.random() * 350)
                _delayTimer.start()
            } else {
                lightning.purplePulse = 0
                _strikeCooldownTimer.interval = 2000 + Math.floor(Math.random() * 5000)
                _strikeCooldownTimer.start()
            }
        }
    }

    Timer {
        id: _strikeCooldownTimer
        repeat: false
        onTriggered: lightning._startStrike()
    }

    // Purple pre-tint — a wash that builds tension before each flash burst.
    Rectangle {
        anchors.fill: parent
        color: "#7B2FBE"
        opacity: lightning.purplePulse
    }

    // Bluish-white flash — electric-blue base + silver-white softener,
    // both snapping in/out together. The blue underlay tints the flash
    // toward the palette's electric-blue without overwhelming it.
    Rectangle {
        anchors.fill: parent
        color: "#00B4D8"
        opacity: lightning.flashIntensity
    }
    Rectangle {
        anchors.fill: parent
        color: "#E5E5E5"
        opacity: lightning.flashIntensity * 0.7
    }
}

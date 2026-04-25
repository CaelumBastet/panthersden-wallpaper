// Rain — diagonal blue pixel streaks falling top-left → bottom-right.
//
// Each drop is the 3×6 rain_streak.png sprite, scaled, falling at a fixed
// vector. On reaching screen bottom (or off-right), it teleports back to a
// new random x at y = -drop.height and continues. Per-drop randomized speed
// and start position so the field doesn't pulse together.
import QtQuick

Item {
    id: rain

    // Density and per-drop speed range. Tuned for a 2560-wide screen — feel
    // free to bump density via cloudCount-style overrides if it reads thin.
    property int dropCount: 220
    property int spriteScale: 2

    // Wang hash for deterministic per-drop seeds (mirrors Stars/CloudLayer).
    function _hash(n) {
        n = (n ^ 61) ^ (n >>> 16)
        n = (n + (n << 3)) | 0
        n = n ^ (n >>> 4)
        n = Math.imul(n, 0x27d4eb2d)
        n = n ^ (n >>> 15)
        return n >>> 0
    }
    function _rand01(n) { return (_hash(n) % 100000) / 100000.0 }

    // Master scroll — drops use scrollNorm + per-drop offset to compute y.
    property real scrollNorm: 0
    NumberAnimation on scrollNorm {
        from: 0; to: 1.0
        duration: 1500   // one full top→bottom traverse for a baseline drop
        loops: Animation.Infinite
        running: rain.height > 0
    }

    // Smoothly fade in/out at lifecycle edges (Loader create/destroy).
    opacity: 0
    Component.onCompleted: opacity = 1
    Behavior on opacity { NumberAnimation { duration: 800 } }

    Repeater {
        model: rain.dropCount
        delegate: Image {
            id: drop
            required property int index

            source: Qt.resolvedUrl("../images/weather/rain_streak.png")
            scale: rain.spriteScale
            transformOrigin: Item.TopLeft
            smooth: false
            mipmap: false

            // Per-drop randomization.
            readonly property real speedJitter: 0.7 + 0.6 * rain._rand01(index * 17 + 3)  // 0.7..1.3
            readonly property real xBase: rain._rand01(index * 31 + 5) * rain.width
            readonly property real yOffsetNorm: rain._rand01(index * 53 + 11)
            readonly property real combinedNorm: ((yOffsetNorm + rain.scrollNorm * speedJitter) % 1.0 + 1.0) % 1.0

            // Diagonal streaks — slight x drift as drops fall.
            x: Math.floor(xBase + combinedNorm * 80)
            y: Math.floor(combinedNorm * (rain.height + 60) - 30)
            z: 1
        }
    }
}

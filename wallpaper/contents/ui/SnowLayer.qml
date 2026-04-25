// Snow — silver-white dots drifting down with a slight horizontal sway.
//
// Two sprite sizes (snow_1x1 and snow_2x2) randomly assigned per flake.
// Each flake falls slowly straight down, with a per-flake sine-wave x
// drift on top. Flakes recycle when they reach the bottom (combinedNorm
// wraps via modulo, same trick as RainLayer / clouds).
import QtQuick

Item {
    id: snow

    property int flakeCount: 140
    property int spriteScale: 2

    function _hash(n) {
        n = (n ^ 61) ^ (n >>> 16)
        n = (n + (n << 3)) | 0
        n = n ^ (n >>> 4)
        n = Math.imul(n, 0x27d4eb2d)
        n = n ^ (n >>> 15)
        return n >>> 0
    }
    function _rand01(n) { return (_hash(n) % 100000) / 100000.0 }

    // Master scroll — flakes derive y from this + per-flake offset.
    property real scrollNorm: 0
    NumberAnimation on scrollNorm {
        from: 0; to: 1.0
        duration: 18000   // baseline flake takes ~18 s top→bottom
        loops: Animation.Infinite
        running: snow.height > 0
    }

    // Sway clock — drives per-flake horizontal drift via sin(t + phase).
    property real swayT: 0
    NumberAnimation on swayT {
        from: 0; to: 2 * Math.PI
        duration: 4000
        loops: Animation.Infinite
        running: true
    }

    opacity: 0
    Component.onCompleted: opacity = 1
    Behavior on opacity { NumberAnimation { duration: 1000 } }

    Repeater {
        model: snow.flakeCount
        delegate: Image {
            id: flake
            required property int index

            // Mix of 1x1 and 2x2 sprites — bigger ones look closer.
            readonly property bool big: snow._rand01(index * 7 + 1) > 0.55
            source: Qt.resolvedUrl(big ? "../images/weather/snow_2x2.png"
                                        : "../images/weather/snow_1x1.png")
            scale: snow.spriteScale * (big ? 1.0 : 0.85)
            transformOrigin: Item.TopLeft
            smooth: false
            mipmap: false

            readonly property real speedJitter: 0.7 + 0.6 * snow._rand01(index * 17 + 3)
            readonly property real xBase: snow._rand01(index * 31 + 5) * snow.width
            readonly property real yOffsetNorm: snow._rand01(index * 53 + 11)
            readonly property real combinedNorm: ((yOffsetNorm + snow.scrollNorm * speedJitter) % 1.0 + 1.0) % 1.0

            // Per-flake sway: phase offset + amplitude both jittered.
            readonly property real swayPhase: snow._rand01(index * 71 + 13) * 2 * Math.PI
            readonly property real swayAmp: 6 + snow._rand01(index * 89 + 17) * 14   // 6..20 px

            x: Math.floor(xBase + Math.sin(snow.swayT + swayPhase) * swayAmp)
            y: Math.floor(combinedNorm * (snow.height + 40) - 20)
            z: 1
        }
    }
}

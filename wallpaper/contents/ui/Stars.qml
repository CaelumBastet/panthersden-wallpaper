// Star field with phase-driven master opacity (full at night, off in day),
// per-star ambient flicker, and audio-reactive sprite swap. Layout is
// deterministic via Wang hash so the same screen size always renders the
// same star positions across reloads.
//
// Audio reactivity (Phase 6): when `audioPeak` flips true, every star
// briefly swaps to the 4x4 "twinkle plus" sprite — more visual pop than
// brightening, no extra CPU. The peak is edge-triggered + held for ~250ms
// by AudioReader.qml, so this lights up like a beat-synced flash and
// returns to normal between hits.
import QtQuick

Item {
    id: starField

    required property real cyclePhase
    property bool audioPeak: false

    property real horizonFraction: 0.7
    property int count: 90
    property int seed: 1337

    function _hash(n) {
        n = (n ^ 61) ^ (n >>> 16)
        n = (n + (n << 3)) | 0
        n = n ^ (n >>> 4)
        n = Math.imul(n, 0x27d4eb2d)
        n = n ^ (n >>> 15)
        return n >>> 0
    }
    function _rand01(n) { return (_hash(n) % 100000) / 100000.0 }
    function _intInRange(n, lo, hi) { return lo + Math.floor(_rand01(n) * (hi - lo + 1)) }

    function _starOpacity(phase) {
        if (phase < 0.15) return 1.0
        if (phase < 0.25) return 1.0 - (phase - 0.15) / 0.10
        if (phase < 0.75) return 0.0
        if (phase < 0.85) return (phase - 0.75) / 0.10
        return 1.0
    }

    opacity: _starOpacity(cyclePhase)
    visible: opacity > 0.001

    Repeater {
        model: starField.count
        delegate: Image {
            id: star

            property int sizeRoll: starField._intInRange(starField.seed + index * 31 + 1, 0, 99)
            source: starField.audioPeak ? "../images/stars/star_4x4_plus.png"
                  : sizeRoll < 70       ? "../images/stars/star_1x1.png"
                  : sizeRoll < 90       ? "../images/stars/star_2x2.png"
                                        : "../images/stars/star_3x3.png"

            x: starField._intInRange(starField.seed + index * 53 + 7,  0, Math.max(1, starField.width - 4))
            y: starField._intInRange(starField.seed + index * 71 + 13, 0, Math.max(1, Math.floor(starField.height * starField.horizonFraction * 0.95) - 4))

            smooth: false
            mipmap: false

            // Per-star ambient flicker. Multiplies with starField.opacity (phase-driven)
            // automatically because QML opacity is multiplicative down the tree.
            //   - flickerMin: dim point of the swing, randomized 0.30..0.65 (more aggressive)
            //   - flickerPeriod: 0.8s..2.6s full cycle, randomized (shorter = more visible)
            //   - InOutSine easing for natural breathing
            readonly property real flickerMin: 0.30 + starField._rand01(starField.seed + index * 89 + 23) * 0.35
            readonly property int  flickerPeriod: 800 + starField._intInRange(starField.seed + index * 91 + 17, 0, 1800)

            SequentialAnimation on opacity {
                loops: Animation.Infinite
                NumberAnimation { to: star.flickerMin; duration: star.flickerPeriod / 2; easing.type: Easing.InOutSine }
                NumberAnimation { to: 1.0;             duration: star.flickerPeriod / 2; easing.type: Easing.InOutSine }
            }
        }
    }
}

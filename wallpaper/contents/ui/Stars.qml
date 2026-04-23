// Static star field with phase-driven opacity (full at night, fade at dawn,
// off during day, fade in at dusk). Layout is deterministic via Wang hash so
// the same screen size always renders the same star positions across reloads.
//
// Phase 4 will add ambient flicker; Phase 6 audio twinkle.
import QtQuick

Item {
    id: starField

    required property real cyclePhase

    // How far down the screen stars are allowed (matches main.qml horizonFraction).
    property real horizonFraction: 0.7
    // Total star count.
    property int count: 90
    // Deterministic seed so the same screen size always renders the same layout.
    property int seed: 1337

    // Pseudo-random integer hash — Wang-style mix. Stable across reloads.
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
        if (phase < 0.15) return 1.0                                  // deep night
        if (phase < 0.25) return 1.0 - (phase - 0.15) / 0.10          // dawn — fade out
        if (phase < 0.75) return 0.0                                  // day
        if (phase < 0.85) return (phase - 0.75) / 0.10                // dusk — fade in
        return 1.0                                                    // night
    }

    opacity: _starOpacity(cyclePhase)
    // Skip rendering entirely when stars are invisible — saves GPU time during day.
    visible: opacity > 0.001

    Repeater {
        model: starField.count
        delegate: Image {
            // Bias size distribution: many tiny, some medium, few large.
            // 0..69 = 1x1, 70..89 = 2x2, 90..99 = 3x3
            property int sizeRoll: starField._intInRange(starField.seed + index * 31 + 1, 0, 99)
            source: sizeRoll < 70  ? "../images/stars/star_1x1.png"
                  : sizeRoll < 90  ? "../images/stars/star_2x2.png"
                                   : "../images/stars/star_3x3.png"

            // Integer pixel coords. Avoid the very bottom of the sky band so stars
            // don't crowd the horizon.
            x: starField._intInRange(starField.seed + index * 53 + 7,  0, Math.max(1, starField.width - 4))
            y: starField._intInRange(starField.seed + index * 71 + 13, 0, Math.max(1, Math.floor(starField.height * starField.horizonFraction * 0.95) - 4))

            smooth: false
            mipmap: false
        }
    }
}

// Static star field for Phase 2 — scatters star sprites across the sky region
// using a deterministic hash so the layout is stable across reloads but feels random.
// Phase 3 adds fade-by-phase, Phase 4 adds ambient flicker, Phase 6 adds audio twinkle.
import QtQuick

Item {
    id: starField

    required property var pal
    // How far down the screen stars are allowed (matches Sky.horizonFraction).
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

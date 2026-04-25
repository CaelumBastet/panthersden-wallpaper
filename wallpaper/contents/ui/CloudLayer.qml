// One parallax cloud layer: N cloud sprites scrolling horizontally at a
// fixed speed, wrapping seamlessly from off-left back to off-right.
//
// Pattern: a normalized `scrollNorm` (0..1) advances continuously via
// NumberAnimation. Each cloud derives its x from a base offset (also 0..1)
// plus scrollNorm, modulo 1.0, scaled by the *current* cycleDistance. This
// avoids the trap of NumberAnimation baking in `to: cycleDistance` at
// startup when layer.width might still be 0 (and therefore cycleDistance
// would be a useless 400). With normalized scroll, cycleDistance is read
// fresh from each cloud's x binding every frame.
//
// Animation only starts once layer.width > 0, so duration reflects the real
// per-loop distance from the very first loop.
//
// Qt 6 gotcha: Component-instantiated delegates (Repeater, ListView, etc.)
// do NOT bind to the enclosing document's id scope by default. Without
// `pragma ComponentBehavior: Bound`, references like `layer.tier` from
// inside a Repeater delegate silently resolve to undefined — the delegate
// builds, but every property bound through `layer.X` collapses to the else
// branch / NaN. The pragma below makes ids in this file (e.g. `layer`)
// available to delegate bindings.
pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: layer

    required property string tier         // "far" / "mid" / "near"
    required property string baseColor    // "silver" / "purple"
    required property int cloudCount
    required property int scrollPxPerSec
    required property int spriteScale
    required property real yMin           // fraction of layer.height
    required property real yMax

    // Seed for deterministic placement. Set per layer in Clouds.qml.
    property int seed: 7919

    // Wrap distance — slightly more than screen width so clouds enter and
    // exit cleanly off-screen instead of popping at the edges.
    readonly property int cycleDistance: layer.width + 400

    // Wang hash (mirrors Stars.qml).
    function _hash(n) {
        n = (n ^ 61) ^ (n >>> 16)
        n = (n + (n << 3)) | 0
        n = n ^ (n >>> 4)
        n = Math.imul(n, 0x27d4eb2d)
        n = n ^ (n >>> 15)
        return n >>> 0
    }
    function _rand01(n) { return (_hash(n) % 100000) / 100000.0 }

    // Normalized scroll — 0..1, looped. Each cloud reads the *current*
    // cycleDistance when computing x, so wrap stays correct as width changes.
    property real scrollNorm: 0
    NumberAnimation on scrollNorm {
        from: 0
        to: 1.0
        duration: layer.scrollPxPerSec > 0 && layer.cycleDistance > 0
            ? layer.cycleDistance * 1000 / layer.scrollPxPerSec
            : 60000
        loops: Animation.Infinite
        // Don't start until layer has real geometry — otherwise duration is
        // computed from a tiny cycleDistance and clouds zip across at warp speed.
        running: layer.width > 0
    }

    Repeater {
        model: layer.cloudCount
        delegate: Image {
            id: cloud

            required property int index

            property int variant: index % 3
            source: Qt.resolvedUrl("../images/clouds/cloud_" + layer.tier + "_" + layer.baseColor + "_" + variant + ".png")

            scale: layer.spriteScale
            transformOrigin: Item.TopLeft
            smooth: false
            mipmap: false

            readonly property real baseOffsetNorm: layer._rand01(layer.seed + index * 31 + 1)
            readonly property real combinedNorm: ((baseOffsetNorm + layer.scrollNorm) % 1.0 + 1.0) % 1.0
            x: layer.width - combinedNorm * layer.cycleDistance
            y: Math.floor(layer.height * (layer.yMin + (layer.yMax - layer.yMin) * layer._rand01(layer.seed + index * 53 + 7)))
        }
    }
}

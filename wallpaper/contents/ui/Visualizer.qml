// Mirrored EQ visualizer for the lower black band.
//
// Doubly mirrored: each bar reflects across the horizontal center axis
// (classic stereo-EQ look) AND the bar layout reflects across the
// vertical center (butterfly layout — bass in the middle, treble at
// the edges, right half mirrors left). With 32 raw bars from cava we
// render 64 visual columns.
//
// Bar colors cycle smoothly through the four visible palette anchors
// (electric blue → jade green → royal purple → silver white → loop),
// keyed off the *data* bar index so mirrored columns share their color
// — preserves the visual symmetry. The cycle drift provides the motion.
//
// Visibility is gated on a smoothed "activity" signal — fades in when
// audio actually has content, fades out when silence holds. Avoids the
// visualizer flashing on every transient when no music is playing.
//
// Same Qt 6 ComponentBehavior gotcha as CloudLayer / Weather: the
// Repeater delegate reads outer-scope ids (viz.bars, viz.barWidth, etc.).
pragma ComponentBehavior: Bound
import QtQuick

Item {
    id: viz

    // Length-32 array of 0..1 values from AudioReader.
    required property var bars

    // Color cycle period — one full sweep through all 4 palette anchors.
    property int colorCycleMs: 14000

    // The four visible palette anchors, in cycle order.
    readonly property var paletteCycle: [
        "#00B4D8",   // electric blue
        "#00E5A0",   // jade green
        "#7B2FBE",   // royal purple
        "#E5E5E5",   // silver white
    ]

    // Bar geometry. `dataCount` is the raw bar count from cava; `visualCount`
    // is doubled because we mirror left↔right.
    readonly property int dataCount:       bars && bars.length > 0 ? bars.length : 32
    readonly property int visualCount:     dataCount * 2
    readonly property real barSpacing:     width / visualCount
    readonly property real barWidth:       Math.floor(barSpacing * 0.55)
    readonly property real maxHalfHeight:  height * 0.42
    readonly property real centerY:        height / 2

    // Map a visual column 0..visualCount-1 to its source data index.
    // Left half (visualIndex < dataCount): mirrored — high freq at edge,
    // bass at center. Right half: same in original orientation.
    function _dataIndexFor(visualIndex) {
        if (visualIndex < dataCount) return dataCount - 1 - visualIndex
        return visualIndex - dataCount
    }

    // Time clock — drives color cycle.
    property real _t: 0
    NumberAnimation on _t {
        from: 0; to: 1
        duration: viz.colorCycleMs
        loops: Animation.Infinite
        running: true
    }

    // Activity smoothing — mean of bar values, low-passed. Fade-in trigger.
    property real _activity: 0
    Timer {
        interval: 80
        repeat: true
        running: true
        onTriggered: {
            const b = viz.bars
            if (!b || b.length === 0) {
                viz._activity = viz._activity * 0.85
                return
            }
            let sum = 0
            for (let i = 0; i < b.length; i++) sum += b[i]
            const mean = sum / b.length
            viz._activity = viz._activity * 0.82 + mean * 0.18
        }
    }

    // Map activity (~0..0.5 typical) to opacity (0..1) with a soft knee.
    opacity: Math.max(0, Math.min(1, (_activity - 0.05) * 5))
    Behavior on opacity { NumberAnimation { duration: 600; easing.type: Easing.InOutQuad } }
    visible: opacity > 0.01

    // Hex-string → [r,g,b] (0..255) helper. QML doesn't expose color
    // channels directly off a string, so parse manually.
    function _parseHex(c) {
        const h = c.charAt(0) === "#" ? c.substr(1) : c
        return [
            parseInt(h.substr(0, 2), 16),
            parseInt(h.substr(2, 2), 16),
            parseInt(h.substr(4, 2), 16),
        ]
    }
    function _lerpColor(c1, c2, t) {
        const a = _parseHex(c1), b = _parseHex(c2)
        return Qt.rgba(
            (a[0] + (b[0] - a[0]) * t) / 255,
            (a[1] + (b[1] - a[1]) * t) / 255,
            (a[2] + (b[2] - a[2]) * t) / 255,
            1.0
        )
    }
    function _colorAt(pos) {
        // pos: 0..1, wraps. Pick palette pair by quartile, lerp inside.
        const total = paletteCycle.length
        const scaled = pos * total
        const idx = Math.floor(scaled) % total
        const t = scaled - Math.floor(scaled)
        return _lerpColor(paletteCycle[idx], paletteCycle[(idx + 1) % total], t)
    }

    Repeater {
        model: viz.visualCount
        delegate: Rectangle {
            required property int index

            readonly property int dataIndex: viz._dataIndexFor(index)
            readonly property real barValue: viz.bars && dataIndex < viz.bars.length ? viz.bars[dataIndex] : 0
            readonly property real halfHeight: barValue * viz.maxHalfHeight

            // Color phase keyed off dataIndex so mirrored columns share
            // their color and the symmetry is preserved.
            readonly property real colorPos: (viz._t + dataIndex / viz.dataCount * 0.8) % 1.0
            color: viz._colorAt(colorPos)

            x: Math.floor(index * viz.barSpacing + (viz.barSpacing - viz.barWidth) / 2)
            y: Math.floor(viz.centerY - halfHeight)
            width: viz.barWidth
            height: Math.max(2, Math.floor(halfHeight * 2))   // min 2px so silence shows a thin baseline
        }
    }
}

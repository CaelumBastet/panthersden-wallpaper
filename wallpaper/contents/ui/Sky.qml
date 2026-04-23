// Panther's Den sky — vertical gradient that interpolates across day/night
// keyframes based on the cycle phase from main.qml.
//
// 3-stop gradient: top (zenith), mid (the purple/blue bleed band), bot (horizon).
// Keyframes are anchored close to the palette; small intermediates are allowed
// for dawn/dusk per the spec ("brief golden-jade horizon").
//
// Color interpolation runs as a JS binding that re-evaluates whenever
// cyclePhase changes (every frame during a cycle). Lightweight — full-screen
// Rectangle, 3 stop colors recomputed per frame.
import QtQuick

Rectangle {
    id: sky

    required property real cyclePhase

    // Phase keyframes. Each entry: { phase, top, mid, bot } as hex strings.
    // Order MUST be ascending in `phase`. The 0.0 and 1.0 entries match so the
    // loop seam is invisible. Tweak these to retune the look — they're the
    // single source of truth for the day/night palette.
    readonly property var _keyframes: [
        { phase: 0.00, top: "#000000", mid: "#0A0418", bot: "#190A2E" },  // deep night
        { phase: 0.15, top: "#000000", mid: "#0A0418", bot: "#190A2E" },  // night ending
        { phase: 0.20, top: "#3A1B5E", mid: "#7B2FBE", bot: "#00E5A0" },  // dawn peak — jade horizon
        { phase: 0.25, top: "#00B4D8", mid: "#40C8E0", bot: "#80DCEA" },  // day starting
        { phase: 0.75, top: "#00B4D8", mid: "#40C8E0", bot: "#80DCEA" },  // day ending
        { phase: 0.80, top: "#3A1B5E", mid: "#7B2FBE", bot: "#00E5A0" },  // dusk peak — jade horizon
        { phase: 0.85, top: "#000000", mid: "#0A0418", bot: "#190A2E" },  // night begins
        { phase: 1.00, top: "#000000", mid: "#0A0418", bot: "#190A2E" },  // night
    ]

    function _lerpColor(aHex, bHex, t) {
        const a = Qt.color(aHex)
        const b = Qt.color(bHex)
        return Qt.rgba(
            a.r + (b.r - a.r) * t,
            a.g + (b.g - a.g) * t,
            a.b + (b.b - a.b) * t,
            1.0
        )
    }

    function _colorsAtPhase(phase) {
        for (let i = 0; i < _keyframes.length - 1; i++) {
            const k1 = _keyframes[i]
            const k2 = _keyframes[i + 1]
            if (phase >= k1.phase && phase <= k2.phase) {
                const span = k2.phase - k1.phase
                const t = span > 0 ? (phase - k1.phase) / span : 0.0
                return {
                    top: _lerpColor(k1.top, k2.top, t),
                    mid: _lerpColor(k1.mid, k2.mid, t),
                    bot: _lerpColor(k1.bot, k2.bot, t),
                }
            }
        }
        const last = _keyframes[_keyframes.length - 1]
        return { top: Qt.color(last.top), mid: Qt.color(last.mid), bot: Qt.color(last.bot) }
    }

    // Recomputes whenever cyclePhase changes (binding tracks the read).
    readonly property var _colors: _colorsAtPhase(cyclePhase)

    gradient: Gradient {
        GradientStop { position: 0.0;  color: sky._colors.top }
        GradientStop { position: 0.85; color: sky._colors.mid }
        GradientStop { position: 1.0;  color: sky._colors.bot }
    }
}

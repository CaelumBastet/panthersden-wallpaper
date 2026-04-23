// Panther's Den wallpaper — root WallpaperItem.
//
// Phase 3 scope: day/night cycle.
//   - cyclePhase advances 0.0 -> 1.0 over cycleDurationSeconds (looped).
//   - Sky.qml interpolates gradient stops across 5 phase keyframes.
//   - Stars.qml fades opacity by phase (visible at night, off in day).
//   - Sample cloud also rides the phase opacity (Phase 4 will replace it).
//
// Phase ranges (proportional, per spec):
//   0.00..0.15  Deep night    — stars max, dark sky
//   0.15..0.25  Dawn          — sky warms purple → blue, jade horizon kiss
//   0.25..0.75  Day           — electric blue sky, no stars
//   0.75..0.85  Dusk          — sky cools purple → black, jade horizon kiss
//   0.85..1.00  Night         — back to full dark
//
// Layout: anchors throughout (sky.bottom drives floor.top + horizon position).
// Colors hardcoded as hex literals on visible Rectangles. The 5 palette anchors
// are kept on root for Phase 3+ subcomponents to reference *via passed properties*
// (NOT via id-scope `root.X` from inside child Rectangles — that pattern broke
// silently in Phase 2 and we don't trust it).
import QtQuick
import org.kde.plasma.plasmoid

WallpaperItem {
    id: root

    // Palette anchors — mirror of tools/palette.py. Reference these from
    // bindings inside main.qml only; pass values via typed properties to subs.
    readonly property color amoledBlack:  "#000000"
    readonly property color electricBlue: "#00B4D8"
    readonly property color silverWhite:  "#E5E5E5"
    readonly property color jadeGreen:    "#00E5A0"
    readonly property color royalPurple:  "#7B2FBE"

    readonly property real horizonFraction: 0.7

    // ------------------------------------------------------------------
    // Day/night cycle
    // ------------------------------------------------------------------

    property real cyclePhase: 0.0  // 0.0..1.0, advances over cycleDurationSeconds

    // Dev override — non-zero forces a fast cycle regardless of kcfg setting.
    // Set to 60 for a 1-minute cycle when iterating on Phase 3 visuals; reset
    // to 0 to use the user's kcfg setting (30 min default).
    readonly property int _devCycleDurationOverride: 0

    readonly property int cycleDurationSeconds: {
        if (_devCycleDurationOverride > 0) return _devCycleDurationOverride
        const c = configuration.cycleDurationSeconds
        return (c && c > 0) ? c : 1800
    }

    readonly property string debugForcePhase: {
        const v = configuration.debugForcePhase
        return v ? v : ""
    }

    // The cycle animation. Stopped when debugForcePhase is set.
    NumberAnimation on cyclePhase {
        from: 0.0
        to: 1.0
        duration: root.cycleDurationSeconds * 1000
        loops: Animation.Infinite
        running: root.debugForcePhase === ""
    }

    // Phase override — when debugForcePhase is set, snap cyclePhase to the
    // center of that phase. Stays put because the animation isn't running.
    onDebugForcePhaseChanged: {
        switch (debugForcePhase) {
            case "night": cyclePhase = 0.05; break
            case "dawn":  cyclePhase = 0.20; break
            case "day":   cyclePhase = 0.50; break
            case "dusk":  cyclePhase = 0.80; break
            default: break
        }
    }
    Component.onCompleted: {
        if (debugForcePhase !== "") debugForcePhaseChanged()
    }

    // ------------------------------------------------------------------
    // Scene
    // ------------------------------------------------------------------

    Sky {
        id: sky
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: Math.floor(parent.height * root.horizonFraction)
        cyclePhase: root.cyclePhase
    }

    Stars {
        id: stars
        anchors.fill: parent
        horizonFraction: root.horizonFraction
        count: 90
        cyclePhase: root.cyclePhase
    }

    // Sample cloud — Phase 4 replaces this with a 3-layer parallax field.
    // Phase 3 just rides its opacity on the cycle (visible by day, dim at night).
    Image {
        id: sampleCloud
        source: "../images/clouds/cloud_near_purple_1.png"
        x: Math.floor(root.width * 0.55)
        y: Math.floor(root.height * 0.18)
        scale: 4
        transformOrigin: Item.TopLeft
        smooth: false
        mipmap: false

        opacity: {
            const p = root.cyclePhase
            if (p < 0.15) return 0.35                                      // night dim
            if (p < 0.25) return 0.35 + 0.65 * (p - 0.15) / 0.10           // dawn brighten
            if (p < 0.75) return 1.0                                       // day full
            if (p < 0.85) return 1.0 - 0.65 * (p - 0.75) / 0.10            // dusk dim
            return 0.35                                                    // night
        }
    }

    Rectangle {
        id: floor
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: sky.bottom
        anchors.bottom: parent.bottom
        color: "#000000"
    }

    Rectangle {
        id: horizon
        anchors.left: parent.left
        anchors.right: parent.right
        y: sky.height
        height: 2
        color: "#00E5A0"
    }
}

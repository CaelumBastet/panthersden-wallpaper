// Aurora — soft atmospheric wash (the signature effect, take 2).
//
// Design: three overlapping translucent bands across the upper sky, each
// with its own gradient between royal purple (top) and jade green (bottom).
// Each band breathes independently with a slow ~8–12 s sine cycle, so the
// visual "weight" of the aurora shifts between bands — gives the
// impression of slow drifting motion without any actual translation.
//
// We allow soft Gradient blends here even though the rest of the wallpaper
// is strict pixel-art: the wash is atmospheric, not a sprite, and a hard
// pixel-banded gradient would read as "color stripes" rather than aurora.
// Same justification used for the fog overlay.
//
// Aurora is gated to night phases by the Weather scheduler; this layer
// reads cyclePhase only so it can soften its peak opacity if a forced
// debug trigger fires it during day.
import QtQuick

Item {
    id: aurora

    required property real cyclePhase

    // Three independent breathing oscillators, phase-staggered.
    property real breath1: 0.5
    property real breath2: 0.5
    property real breath3: 0.5

    SequentialAnimation on breath1 {
        loops: Animation.Infinite
        NumberAnimation { from: 0.5; to: 1.0; duration: 4500; easing.type: Easing.InOutSine }
        NumberAnimation { from: 1.0; to: 0.5; duration: 4500; easing.type: Easing.InOutSine }
    }
    SequentialAnimation on breath2 {
        loops: Animation.Infinite
        NumberAnimation { from: 1.0; to: 0.5; duration: 5500; easing.type: Easing.InOutSine }
        NumberAnimation { from: 0.5; to: 1.0; duration: 5500; easing.type: Easing.InOutSine }
    }
    SequentialAnimation on breath3 {
        loops: Animation.Infinite
        NumberAnimation { from: 0.7; to: 0.3; duration: 6500; easing.type: Easing.InOutSine }
        NumberAnimation { from: 0.3; to: 0.7; duration: 6500; easing.type: Easing.InOutSine }
    }

    // Daylight softener — full opacity at deep night, fades to zero by day.
    // Production scheduling never lights aurora during day, but the dev
    // forceWeather override can; this keeps it from being garish.
    readonly property real _phaseGate: {
        const p = aurora.cyclePhase
        if (p < 0.15 || p > 0.85) return 1.0
        if (p < 0.25) return 1.0 - (p - 0.15) / 0.10
        if (p > 0.75) return (p - 0.75) / 0.10
        return 0.0
    }

    opacity: 0
    Component.onCompleted: opacity = 1.0
    Behavior on opacity { NumberAnimation { duration: 3000 } }

    // Top band — most purple, sits highest.
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        y: parent.height * 0.04
        height: parent.height * 0.40
        opacity: aurora.breath1 * Math.max(aurora._phaseGate, 0.55)
        gradient: Gradient {
            GradientStop { position: 0.00; color: "#667B2FBE" }   // purple, ~40% alpha
            GradientStop { position: 0.65; color: "#2200E5A0" }   // jade, faint
            GradientStop { position: 1.00; color: "#0000E5A0" }   // transparent
        }
    }

    // Middle band — even mix, broadest reach.
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        y: parent.height * 0.18
        height: parent.height * 0.36
        opacity: aurora.breath2 * Math.max(aurora._phaseGate, 0.55)
        gradient: Gradient {
            GradientStop { position: 0.00; color: "#337B2FBE" }
            GradientStop { position: 0.55; color: "#5500E5A0" }
            GradientStop { position: 1.00; color: "#0000E5A0" }
        }
    }

    // Bottom band — jade dominant, kisses the upper-cloud region.
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        y: parent.height * 0.30
        height: parent.height * 0.28
        opacity: aurora.breath3 * Math.max(aurora._phaseGate, 0.55)
        gradient: Gradient {
            GradientStop { position: 0.00; color: "#1100E5A0" }
            GradientStop { position: 0.45; color: "#7700E5A0" }   // jade, ~47% alpha
            GradientStop { position: 1.00; color: "#0000E5A0" }
        }
    }
}

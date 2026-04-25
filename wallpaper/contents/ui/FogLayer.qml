// Fog — full-screen gray haze that breathes (pulsing opacity).
//
// Silver-white desaturates by lifting everything toward white, but a pure
// silver wash brightens the scene noticeably. To get a true colorless
// "fog" feel without the brightness lift, we layer silver and black at
// roughly matched opacities — the silver pulls highlights down, the black
// keeps the average brightness roughly where it was, and the net effect
// reads as gray haze.
//
// Reducing star visibility falls out automatically — the fog sits above
// stars in the z-stack (Weather z=5; Stars z=default).
import QtQuick

Item {
    id: fog

    // Base opacities — pulse multiplies these by 0.7..1.3.
    property real baseSilver: 0.20
    property real baseBlack:  0.22   // slightly heavier than silver so net brightness drops a hair

    // 0..1 breathing oscillator.
    property real breath: 0.5
    SequentialAnimation on breath {
        loops: Animation.Infinite
        NumberAnimation { from: 0.5; to: 1.0; duration: 3500; easing.type: Easing.InOutSine }
        NumberAnimation { from: 1.0; to: 0.5; duration: 3500; easing.type: Easing.InOutSine }
    }
    readonly property real _pulseMul: 0.7 + 0.6 * breath  // 0.7..1.3

    // Smooth fade in/out at lifecycle edges.
    opacity: 0
    Component.onCompleted: opacity = 1
    Behavior on opacity { NumberAnimation { duration: 1500 } }

    Rectangle {
        anchors.fill: parent
        color: "#000000"   // amoled black — drops brightness, neutral hue
        opacity: fog.baseBlack * fog._pulseMul
    }
    Rectangle {
        anchors.fill: parent
        color: "#E5E5E5"   // silver white — desaturates / softens
        opacity: fog.baseSilver * fog._pulseMul
    }
}

// 3-layer parallax cloud field. Far layer scrolls slowest with smallest
// (silver, intentionally flat) sprites; near layer scrolls fastest with the
// large purple chunky sprites. Mid layer sits in between with silver mid-tier
// sprites.
//
// Whole-field opacity rides the day/night cycle: dim at night, full at day.
//
// This Item has NO internal anchors — main.qml positions it (typically the
// upper sky region). All three CloudLayers fill this container, and yMin/yMax
// in each layer are fractions of THIS item's height.
import QtQuick

Item {
    id: clouds

    required property real cyclePhase

    function _cloudOpacity(phase) {
        if (phase < 0.15) return 0.35
        if (phase < 0.25) return 0.35 + 0.65 * (phase - 0.15) / 0.10
        if (phase < 0.75) return 1.0
        if (phase < 0.85) return 1.0 - 0.65 * (phase - 0.75) / 0.10
        return 0.35
    }

    opacity: _cloudOpacity(cyclePhase)
    visible: opacity > 0.01

    Component.onCompleted: {
        console.log("Clouds onCompleted: width=" + width + " height=" + height +
                    " opacity=" + opacity + " cyclePhase=" + cyclePhase)
    }

    // DIAGNOSTIC: a hardcoded test cloud at fixed position. If the Repeater-driven
    // CloudLayers fail but THIS shows, the issue is inside CloudLayer. If THIS
    // also fails to show, the issue is at Clouds container level (geometry, opacity,
    // z-order, etc.). Remove once the parallax field renders correctly.
    Image {
        id: diagnosticCloud
        source: Qt.resolvedUrl("../images/clouds/cloud_near_purple_1.png")
        x: 100
        y: Math.floor(parent.height * 0.10)
        scale: 5
        transformOrigin: Item.TopLeft
        smooth: false
        mipmap: false
        z: 99
        onStatusChanged: console.log("diagnosticCloud status=" + status + " source=" + source +
                                     " sourceSize=" + sourceSize.width + "x" + sourceSize.height)
    }

    // Far — silver, slowest, smallest, highest in the sky.
    CloudLayer {
        anchors.fill: parent
        tier: "far"
        baseColor: "silver"
        cloudCount: 8
        scrollPxPerSec: 6
        spriteScale: 3
        yMin: 0.05
        yMax: 0.40
        seed: 1009
    }

    // Mid — silver, medium speed and size.
    CloudLayer {
        anchors.fill: parent
        tier: "mid"
        baseColor: "silver"
        cloudCount: 6
        scrollPxPerSec: 14
        spriteScale: 4
        yMin: 0.25
        yMax: 0.60
        seed: 2017
    }

    // Near — purple chunky 3D, fastest, lowest.
    CloudLayer {
        anchors.fill: parent
        tier: "near"
        baseColor: "purple"
        cloudCount: 4
        scrollPxPerSec: 28
        spriteScale: 5
        yMin: 0.45
        yMax: 0.78
        seed: 3023
    }
}

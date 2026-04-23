// A single shooting-star streak: head + trail of small Rectangles riding a
// shared `progress` 0..1 along a fixed start->end vector. Each trail segment
// lags the head by a fixed delta in `progress`, so the whole streak slides
// across the screen as one unit, then fades.
//
// Reusable: call .fire(startX, startY, endX, endY, color, durationMs) to
// reset and play a new streak. Hidden between fires.
import QtQuick

Item {
    id: meteor

    visible: false

    property real progress: 0
    property real startX: 0
    property real startY: 0
    property real endX: 0
    property real endY: 0
    property color streakColor: "#E5E5E5"
    property int trailLength: 6

    NumberAnimation {
        id: anim
        target: meteor
        property: "progress"
        from: 0
        to: 1
        duration: 600
        onFinished: meteor.visible = false
    }

    function fire(sx, sy, ex, ey, color, durationMs) {
        startX = sx
        startY = sy
        endX = ex
        endY = ey
        streakColor = color
        progress = 0
        visible = true
        anim.duration = durationMs
        anim.restart()
    }

    Repeater {
        model: meteor.trailLength + 1   // index 0 = head, 1..N = trail
        delegate: Rectangle {
            // Each segment lags the head by `index * lagPerSegment` in progress.
            // 0.04 lag at 600ms duration ≈ 24ms per segment — feels like motion blur.
            readonly property real lagPerSegment: 0.045
            readonly property real myProgress: meteor.progress - index * lagPerSegment

            // Position along the start->end vector. Round to integer pixels.
            x: Math.floor(meteor.startX + (meteor.endX - meteor.startX) * myProgress) - Math.floor(width / 2)
            y: Math.floor(meteor.startY + (meteor.endY - meteor.startY) * myProgress) - Math.floor(height / 2)

            // Head is 3x3, trail tapers to 2x2.
            width: index === 0 ? 3 : 2
            height: index === 0 ? 3 : 2
            color: meteor.streakColor

            // Trail fades back to nothing; segments outside [0,1] progress are hidden.
            opacity: (myProgress > 0 && myProgress < 1.0)
                ? Math.max(0, 1.0 - index / (meteor.trailLength + 1))
                : 0
            visible: opacity > 0.01
        }
    }
}

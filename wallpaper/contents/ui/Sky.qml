// Static night sky gradient: deep AMOLED black at top, faint cool tint near horizon.
// Phase 3 will animate the gradient stops across day/night phases.
import QtQuick

Rectangle {
    id: sky

    // Required: a Palette instance (passed in from main.qml).
    required property var pal

    // Where the horizon sits, fraction of total height (0 = top, 1 = bottom).
    property real horizonFraction: 0.7

    gradient: Gradient {
        // pure black for the top ~half
        GradientStop { position: 0.0;                          color: sky.pal.amoledBlack }
        GradientStop { position: sky.horizonFraction * 0.55;   color: sky.pal.amoledBlack }
        // faint purple bleed into the lower sky
        GradientStop { position: sky.horizonFraction * 0.85;   color: Qt.rgba(0.10, 0.04, 0.18, 1.0) }
        // a thin cool-blue band right at the horizon (where it'll meet the grid)
        GradientStop { position: sky.horizonFraction;          color: Qt.rgba(0.0, 0.18, 0.28, 1.0) }
    }
}

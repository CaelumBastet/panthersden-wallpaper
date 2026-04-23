// Static night sky gradient: deep AMOLED black at top, faint cool tint near
// the bottom edge (which is the horizon when this is positioned by main.qml).
// Phase 3 will animate the gradient stops across day/night phases.
//
// `scene` is the root WallpaperItem and exposes the palette as readonly
// `color` properties (amoledBlack, royalPurple, etc.).
import QtQuick

Rectangle {
    id: sky

    required property var scene

    gradient: Gradient {
        GradientStop { position: 0.0;  color: sky.scene.amoledBlack }
        GradientStop { position: 0.55; color: sky.scene.amoledBlack }
        // faint purple bleed in the lower sky
        GradientStop { position: 0.85; color: Qt.rgba(0.10, 0.04, 0.18, 1.0) }
        // a cool-blue band right at the bottom edge (= horizon)
        GradientStop { position: 1.0;  color: Qt.rgba(0.0, 0.18, 0.28, 1.0) }
    }
}

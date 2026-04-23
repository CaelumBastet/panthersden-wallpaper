// Static night sky gradient. Caller positions and sizes this Rectangle;
// the gradient stops are fractions of the Rectangle's own height, so as long
// as the height is positive the gradient lays out correctly within it.
//
// Phase 3 will animate the stop colors across day/night phases. For Phase 2
// the colors are hardcoded literals — no `scene.X` indirection (that pattern
// silently broke before; see DEVLOG 2026-04-22 fix-up #2).
import QtQuick

Rectangle {
    id: sky

    gradient: Gradient {
        // top half: pure AMOLED black
        GradientStop { position: 0.0;  color: "#000000" }
        GradientStop { position: 0.55; color: "#000000" }
        // faint purple bleed into the lower sky
        GradientStop { position: 0.85; color: "#190A2E" }
        // cool-blue band at the bottom edge (= horizon)
        GradientStop { position: 1.0;  color: "#002E47" }
    }
}

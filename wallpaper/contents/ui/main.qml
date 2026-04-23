// Panther's Den wallpaper — root WallpaperItem.
//
// Phase 2 scope: STATIC night scene (no animation yet).
//   sky gradient -> stars -> sample cloud -> jade horizon band -> AMOLED-black floor
// Phase 3 wires day/night cycle into Sky and Stars.
// Phase 4 adds parallax cloud layers, ambient flicker, shooting stars.
// Phase 5 layers weather. Phase 6 wires audio reactivity.
//
// Note: palette is declared inline as `readonly property color` on this root.
// Avoids the QtObject-id-scope quirk where a `Palette { id: pal }` child of
// WallpaperItem doesn't register `pal` in sibling id scope (QML treats it as
// non-data, ids stay invisible to siblings).
import QtQuick
import org.kde.plasma.plasmoid

WallpaperItem {
    id: root

    // Palette anchors — mirror of tools/palette.py.
    readonly property color amoledBlack:  "#000000"
    readonly property color electricBlue: "#00B4D8"
    readonly property color silverWhite:  "#E5E5E5"
    readonly property color jadeGreen:    "#00E5A0"
    readonly property color royalPurple:  "#7B2FBE"

    // Where sky meets floor. Stars stay above this line.
    readonly property real horizonFraction: 0.7
    readonly property int  horizonY: Math.floor(height * horizonFraction)

    // Sky — only fills the area above the horizon.
    Sky {
        id: sky
        x: 0
        y: 0
        width: parent.width
        height: root.horizonY
        scene: root
    }

    // Stars sit above the horizon, in front of the sky gradient.
    Stars {
        id: stars
        anchors.fill: parent
        horizonFraction: root.horizonFraction
        count: 90
    }

    // Sample cloud — Phase 2 ships one as a "look, the assets work" sanity check.
    // Phase 4 replaces this with a proper 3-layer parallax field.
    Image {
        id: sampleCloud
        source: "../images/clouds/cloud_near_purple_1.png"
        x: Math.floor(root.width * 0.55)
        y: Math.floor(root.height * 0.18)
        scale: 4
        transformOrigin: Item.TopLeft
        smooth: false
        mipmap: false
    }

    // Solid AMOLED-black floor (no grid for now — Caelum prefers it without).
    // Phase 4/8 may revisit; if a floor element comes back, it slots in here.
    Rectangle {
        id: floor
        x: 0
        y: root.horizonY
        width: root.width
        height: root.height - root.horizonY
        color: root.amoledBlack
    }

    // Jade horizon band — drawn last so it sits on top of any sky bleed.
    Rectangle {
        id: horizon
        x: 0
        y: root.horizonY
        width: root.width
        height: 2
        color: root.jadeGreen
    }
}

// Panther's Den wallpaper — root WallpaperItem.
//
// Phase 2 scope: STATIC night scene (no animation).
//   sky gradient (upper 70%) -> stars -> sample cloud -> jade horizon -> AMOLED floor
//
// Layout uses anchors throughout (sky.bottom drives the floor + horizon position)
// rather than computed `root.horizonY` properties — that pattern silently broke
// last attempt (see DEVLOG 2026-04-22 fix-up #2). Sky's bottom edge is the single
// source of truth for "where the horizon is".
//
// Colors are hardcoded hex literals on the Rectangles that need them. The five
// palette anchors still live as readonly properties on root for Phase 3+ to
// reference, but no Phase 2 binding goes through them — so even if WallpaperItem
// silently strips custom property reads (the working theory for the prior bug),
// the visible scene survives.
import QtQuick
import org.kde.plasma.plasmoid

WallpaperItem {
    id: root

    // Palette anchors — mirror of tools/palette.py. Kept for Phase 3+;
    // not relied on for any Phase 2 visible binding.
    readonly property color amoledBlack:  "#000000"
    readonly property color electricBlue: "#00B4D8"
    readonly property color silverWhite:  "#E5E5E5"
    readonly property color jadeGreen:    "#00E5A0"
    readonly property color royalPurple:  "#7B2FBE"

    readonly property real horizonFraction: 0.7

    // Sky — upper 70%, anchored to the top.
    Sky {
        id: sky
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: Math.floor(parent.height * root.horizonFraction)
    }

    // Stars overlay the sky region (constrained internally above the horizon).
    Stars {
        id: stars
        anchors.fill: parent
        horizonFraction: root.horizonFraction
        count: 90
    }

    // Sample cloud — Phase 4 replaces with proper 3-layer parallax.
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

    // Floor — solid AMOLED black, fills everything below the sky.
    // Anchored to sky.bottom so it stays exactly aligned with the sky's edge.
    Rectangle {
        id: floor
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: sky.bottom
        anchors.bottom: parent.bottom
        color: "#000000"
    }

    // Jade horizon band — drawn last so it sits on top of any sky bleed
    // and the floor's top edge.
    Rectangle {
        id: horizon
        anchors.left: parent.left
        anchors.right: parent.right
        y: sky.height
        height: 2
        color: "#00E5A0"
    }
}

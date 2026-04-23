// Panther's Den wallpaper — root WallpaperItem.
//
// Phase 2 scope: STATIC night scene (no animation yet).
//   sky gradient -> stars -> sample cloud -> grid floor -> jade horizon band
// Phase 3 wires day/night cycle into Sky and Stars.
// Phase 4 adds parallax cloud layers, grid scrolling, ambient flicker, shooting stars.
// Phase 5 layers weather. Phase 6 wires audio reactivity.
import QtQuick
import org.kde.plasma.plasmoid

WallpaperItem {
    id: root

    Palette { id: pal }

    // Where sky meets floor. Stars stay above this line; grid stays below.
    readonly property real horizonFraction: 0.7
    readonly property int  horizonY: Math.floor(height * horizonFraction)

    Sky {
        id: sky
        anchors.fill: parent
        pal: root.pal
        horizonFraction: root.horizonFraction
    }

    Stars {
        id: stars
        anchors.fill: parent
        pal: root.pal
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

    GridFloor {
        id: floor
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: root.height - root.horizonY
        pal: root.pal
    }

    // Jade horizon band — drawn last so it sits on top of the grid's top edge
    // and any sky bleed.
    Rectangle {
        id: horizon
        x: 0
        y: root.horizonY
        width: root.width
        height: 2
        color: pal.jadeGreen
    }
}

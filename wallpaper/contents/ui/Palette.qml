// Panther's Den palette anchors. Mirror of tools/palette.py.
// Instantiate once in the root WallpaperItem as `Palette { id: pal }`,
// then reference via pal.amoledBlack etc. from sibling components.
import QtQuick

QtObject {
    readonly property color amoledBlack: "#000000"
    readonly property color electricBlue: "#00B4D8"
    readonly property color silverWhite:  "#E5E5E5"
    readonly property color jadeGreen:    "#00E5A0"
    readonly property color royalPurple:  "#7B2FBE"
}

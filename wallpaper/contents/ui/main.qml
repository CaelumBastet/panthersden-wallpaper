// Panther's Den wallpaper — root WallpaperItem.
//
// Phase 4 scope: passive motion.
//   - Clouds: 3-layer parallax field (Clouds.qml + CloudLayer.qml)
//   - Stars: ambient per-star flicker (in Stars.qml)
//   - Shooting stars: random-color spawner active during night (ShootingStars.qml)
//   - (No grid scroll — grid was removed in Phase 2.)
//
// Phase ranges (proportional, per spec):
//   0.00..0.15  Deep night    — stars max, dark sky
//   0.15..0.25  Dawn          — sky warms purple → blue, jade horizon kiss
//   0.25..0.75  Day           — electric blue sky, no stars
//   0.75..0.85  Dusk          — sky cools purple → black, jade horizon kiss
//   0.85..1.00  Night         — back to full dark
//
// Layout: anchors throughout (sky.bottom drives floor.top + horizon position).
// Visible Rectangle colors are hardcoded hex literals — id-scope `root.X` reads
// from inside child Rectangles broke silently in Phase 2 and we don't trust it.
import QtQuick
import org.kde.plasma.plasmoid

WallpaperItem {
    id: root

    // Palette anchors — mirror of tools/palette.py. Reference these from
    // bindings inside main.qml only; pass values to subs via typed properties.
    readonly property color amoledBlack:  "#000000"
    readonly property color electricBlue: "#00B4D8"
    readonly property color silverWhite:  "#E5E5E5"
    readonly property color jadeGreen:    "#00E5A0"
    readonly property color royalPurple:  "#7B2FBE"

    readonly property real horizonFraction: 0.7

    // ------------------------------------------------------------------
    // Day/night cycle
    // ------------------------------------------------------------------

    property real cyclePhase: 0.0

    // Dev override — non-zero forces a fast cycle regardless of kcfg setting.
    // Set to a small value (e.g. 60 = 1-minute) for fast iteration; leave at
    // 0 in committed code so production uses the kcfg default of 1800 s (30 min).
    readonly property int _devCycleDurationOverride: 0

    readonly property int cycleDurationSeconds: {
        if (_devCycleDurationOverride > 0) return _devCycleDurationOverride
        const c = configuration.cycleDurationSeconds
        return (c && c > 0) ? c : 1800
    }

    readonly property string debugForcePhase: {
        const v = configuration.debugForcePhase
        return v ? v : ""
    }

    NumberAnimation on cyclePhase {
        from: 0.0
        to: 1.0
        duration: root.cycleDurationSeconds * 1000
        loops: Animation.Infinite
        running: root.debugForcePhase === ""
    }

    onDebugForcePhaseChanged: {
        switch (debugForcePhase) {
            case "night": cyclePhase = 0.05; break
            case "dawn":  cyclePhase = 0.20; break
            case "day":   cyclePhase = 0.50; break
            case "dusk":  cyclePhase = 0.80; break
            default: break
        }
    }
    Component.onCompleted: {
        if (debugForcePhase !== "") debugForcePhaseChanged()
    }

    // ------------------------------------------------------------------
    // Weather config (Phase 5)
    // ------------------------------------------------------------------

    // Dev override — non-empty pins the named weather event continuously,
    // bypassing both the kcfg `debugForceWeather` and the random scheduler.
    // Set during dev to test individual renderers; leave "" in committed code.
    readonly property string _devForceWeather: ""

    readonly property string forceWeather: {
        if (_devForceWeather !== "") return _devForceWeather
        const v = configuration.debugForceWeather
        return v ? v : ""
    }
    readonly property string weatherFrequency: {
        const v = configuration.weatherFrequency
        return v ? v : "normal"
    }

    // ------------------------------------------------------------------
    // Scene
    // ------------------------------------------------------------------

    Sky {
        id: sky
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: Math.floor(parent.height * root.horizonFraction)
        cyclePhase: root.cyclePhase
    }

    // 3-layer parallax cloud field. Replaces the Phase 2/3 sample cloud.
    // Sized to the upper sky region only (matching Sky's geometry), so cloud
    // y placement bounds are fractions of the sky-only area.
    Clouds {
        id: cloudField
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: Math.floor(parent.height * root.horizonFraction)
        cyclePhase: root.cyclePhase
    }

    // Audio bridge — Cava → Python sidecar → file → AudioReader. When
    // disabled, intensity stays 0 and peak stays false (graceful no-op).
    AudioReader {
        id: audio
        enabled: {
            const v = configuration.enableAudio
            return v === undefined ? true : v
        }
    }

    Stars {
        id: stars
        anchors.fill: parent
        horizonFraction: root.horizonFraction
        count: 90
        cyclePhase: root.cyclePhase
        // Gate audio reactivity to night phases — twinkle on a daytime sky
        // would just look like sprite glitches since stars are invisible.
        audioPeak: audio.peak && (root.cyclePhase < 0.20 || root.cyclePhase > 0.80)
    }

    // Random-color shooting star spawner. Night-only. Spec cadence (30 s – 2 min)
    // is the default in ShootingStars.qml; override spawnIntervalMin/Max here
    // for faster dev iteration when needed.
    ShootingStars {
        id: shooters
        anchors.fill: parent
        cyclePhase: root.cyclePhase
    }

    // Weather system — sits ABOVE stars/clouds so rain/snow/fog/lightning
    // overlay the scene; aurora renders into the same layer.
    Weather {
        id: weather
        anchors.fill: parent
        cyclePhase: root.cyclePhase
        weatherFrequency: root.weatherFrequency
        forceWeather: root.forceWeather
        z: 5
    }

    Rectangle {
        id: floor
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: sky.bottom
        anchors.bottom: parent.bottom
        color: "#000000"
    }

    // Mirrored EQ visualizer in the floor band — only visible when audio
    // is actually playing (smoothed activity threshold inside Visualizer).
    Visualizer {
        id: visualizer
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: floor.top
        anchors.bottom: parent.bottom
        anchors.topMargin: 20
        anchors.bottomMargin: 20
        bars: audio.bars
        z: 6
    }

    Rectangle {
        id: horizon
        anchors.left: parent.left
        anchors.right: parent.right
        y: sky.height
        height: 2
        color: "#00E5A0"
    }
}

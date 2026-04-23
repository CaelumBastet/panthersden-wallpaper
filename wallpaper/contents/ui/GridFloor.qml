// Pixel-art perspective grid floor. Vanishing point at top-center
// (the horizon). Horizontal lines compress toward the horizon for depth;
// "spokes" fan from the vanishing point out to the bottom edge.
//
// Pure QML Canvas. All lines are rasterized 1px ELECTRIC_BLUE rectangles
// via Bresenham — no anti-aliasing, integer pixel coordinates only.
//
// Phase 4 will animate the grid scrolling toward the viewer.
import QtQuick

Canvas {
    id: floor

    required property var pal

    // Number of horizontal grid lines (between horizon and bottom edge).
    property int rows: 14
    // Number of vanishing-point spokes across the bottom edge.
    property int cols: 28
    // How aggressively horizontal lines compress toward the horizon.
    // >1 = denser at top. 1.6 reads like a classic Tron grid.
    property real perspectiveCurve: 1.6

    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d")
        ctx.imageSmoothingEnabled = false
        ctx.clearRect(0, 0, width, height)

        const w = Math.floor(width)
        const h = Math.floor(height)
        if (w <= 1 || h <= 1) return

        const lineColor = pal.electricBlue
        ctx.fillStyle = lineColor

        // Horizontal lines — exponentially spaced, denser near horizon (top).
        for (let i = 1; i <= rows; i++) {
            const t = i / rows
            const y = Math.min(h - 1, Math.floor(Math.pow(t, perspectiveCurve) * h))
            ctx.fillRect(0, y, w, 1)
        }

        // Vanishing-point spokes — line from (vpX, vpY) to evenly spaced points
        // along the bottom edge. We extend the spread beyond the visible width
        // so spokes also exit through the left/right edges, not just the bottom.
        const vpX = Math.floor(w / 2)
        const vpY = 0
        const spreadFactor = 2.2  // 1.0 = exactly screen width; >1 spills off-screen
        const spread = Math.floor(w * spreadFactor)
        const startX = vpX - Math.floor(spread / 2)
        for (let c = 0; c <= cols; c++) {
            const t = c / cols
            const endX = Math.floor(startX + t * spread)
            const endY = h - 1
            _drawPixelLine(ctx, vpX, vpY, endX, endY, w, h)
        }
    }

    // Bresenham — clipped to canvas bounds. fillRect-per-pixel guarantees
    // no anti-aliasing regardless of GPU smoothing settings.
    function _drawPixelLine(ctx, x0, y0, x1, y1, w, h) {
        x0 = Math.round(x0); y0 = Math.round(y0)
        x1 = Math.round(x1); y1 = Math.round(y1)
        const dx = Math.abs(x1 - x0)
        const dy = Math.abs(y1 - y0)
        const sx = x0 < x1 ? 1 : -1
        const sy = y0 < y1 ? 1 : -1
        let err = dx - dy
        // safety cap to avoid runaway loops on degenerate inputs
        let steps = (dx + dy + 2)
        while (steps-- > 0) {
            if (x0 >= 0 && x0 < w && y0 >= 0 && y0 < h) {
                ctx.fillRect(x0, y0, 1, 1)
            }
            if (x0 === x1 && y0 === y1) break
            const e2 = err * 2
            if (e2 > -dy) { err -= dy; x0 += sx }
            if (e2 < dx)  { err += dx; y0 += sy }
        }
    }
}

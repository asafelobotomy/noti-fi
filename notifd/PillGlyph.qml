import QtQuick

// A mark drawn with lines, so it looks the same whatever fonts are installed: "close" (a cross), "down" or "up" (a chevron).
Canvas {
    id: glyph
    property string kind: "close"
    property color color: "#f2f3f7"
    implicitWidth: 10
    implicitHeight: 10
    onKindChanged: requestPaint()
    onColorChanged: requestPaint()
    onPaint: {
        const g = getContext("2d"), w = width, h = height
        g.reset()
        g.strokeStyle = glyph.color
        g.lineWidth = 1.6
        g.lineCap = "round"
        g.lineJoin = "round"
        g.beginPath()
        if (kind === "close") {
            g.moveTo(1.5, 1.5); g.lineTo(w - 1.5, h - 1.5)
            g.moveTo(w - 1.5, 1.5); g.lineTo(1.5, h - 1.5)
        } else {
            const tip = kind === "up" ? h * 0.3 : h * 0.7, ends = kind === "up" ? h * 0.7 : h * 0.3
            g.moveTo(1, ends); g.lineTo(w / 2, tip); g.lineTo(w - 1, ends)
        }
        g.stroke()
    }
}

import QtQuick

// The Tidal mark: three diamonds in a row with a fourth beneath the middle one.
Canvas {
  id: logo
  property color color: "white"
  implicitWidth: 16
  implicitHeight: 11
  onColorChanged: requestPaint()
  onWidthChanged: requestPaint()
  onHeightChanged: requestPaint()

  onPaint: {
    var ctx = getContext("2d")
    ctx.reset()
    ctx.fillStyle = logo.color
    var r = Math.min(width / 6, height / 4)      // diamond half-size
    var cy = r, cx = width / 2
    function diamond(x, y) {
      ctx.beginPath()
      ctx.moveTo(x, y - r); ctx.lineTo(x + r, y); ctx.lineTo(x, y + r); ctx.lineTo(x - r, y)
      ctx.closePath(); ctx.fill()
    }
    diamond(cx - 2 * r, cy)
    diamond(cx, cy)
    diamond(cx + 2 * r, cy)
    diamond(cx, cy + 2 * r)
  }
}

import QtQuick

// Aurora: tres resplandores suaves y un filo de luz arriba. El del centro toma el color del
// programa activo (Prisma) y cambia despacio cuando cambias de ventana. Nada se mueve solo.
Item {
  id: todo
  // Dentro de una isla: sus esquinas, y qué trozo de la barra le toca.
  property real radio: 0
  property real desde: 0
  property real total: 0
  readonly property real largo: total > 0 ? total : width
  readonly property var c: barra.tema.colores
  readonly property bool clara: !!barra.tema.clara
  property color tono1: c.medidor1 || c.acento
  property color tono2: barra.tonoActivo !== "" ? barra.tonoActivo : (c.medidor3 || c.acento2)
  property color tono3: c.medidor2 || c.acento2
  Behavior on tono2 { ColorAnimation { duration: 700 } }
  onTono1Changed: luz.requestPaint()
  onTono2Changed: luz.requestPaint()
  onTono3Changed: luz.requestPaint()
  onClaraChanged: luz.requestPaint()

  Canvas {
    id: luz
    anchors.fill: parent
    renderStrategy: Canvas.Cooperative
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
      var x = getContext("2d"), w = width, h = height
      x.reset()
      if (w < 4 || h < 4) return
      if (todo.radio > 0) {          // sin asomar por las esquinas redondeadas
        var r = Math.min(todo.radio, h / 2, w / 2)
        x.beginPath()
        x.moveTo(r, 0); x.arcTo(w, 0, w, h, r); x.arcTo(w, h, 0, h, r); x.arcTo(0, h, 0, 0, r); x.arcTo(0, 0, w, 0, r)
        x.closePath(); x.clip()
      }
      var fuerza = todo.clara ? 0.2 : 0.34
      var puntos = [[0.16, todo.tono1, 1.0], [0.5, todo.tono2, 1.25], [0.84, todo.tono3, 1.0]]
      for (var i = 0; i < puntos.length; i++) {
        var cx = puntos[i][0] * todo.largo - todo.desde, col = puntos[i][1]
        var rad = Math.max(160, todo.largo * 0.16) * puntos[i][2]
        var g = x.createRadialGradient(cx, h * 1.4, 0, cx, h * 1.4, rad)
        g.addColorStop(0, Qt.rgba(col.r, col.g, col.b, fuerza))
        g.addColorStop(0.55, Qt.rgba(col.r, col.g, col.b, fuerza * 0.35))
        g.addColorStop(1, Qt.rgba(col.r, col.g, col.b, 0))
        x.fillStyle = g
        x.fillRect(0, 0, w, h)
      }
    }
  }

  // El filo de luz: más intenso en el centro, se apaga hacia los lados.
  Rectangle {
    visible: !barra.tema.vertical
    x: todo.radio * 0.6
    width: parent.width - 2 * x
    y: barra.tema.lado === "arriba" ? parent.height - 1 : 0
    height: 1
    gradient: Gradient {
      orientation: Gradient.Horizontal
      GradientStop { position: 0; color: "transparent" }
      GradientStop { position: 0.3; color: Qt.rgba(todo.tono1.r, todo.tono1.g, todo.tono1.b, todo.clara ? 0.35 : 0.55) }
      GradientStop { position: 0.5; color: Qt.rgba(todo.tono2.r, todo.tono2.g, todo.tono2.b, todo.clara ? 0.45 : 0.75) }
      GradientStop { position: 0.7; color: Qt.rgba(todo.tono3.r, todo.tono3.g, todo.tono3.b, todo.clara ? 0.35 : 0.55) }
      GradientStop { position: 1; color: "transparent" }
    }
  }
}

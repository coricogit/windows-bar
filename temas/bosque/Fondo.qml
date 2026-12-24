import QtQuick
import "../../qml/Paisaje.js" as P

// Bosque: pinos en tres planos, luna (o sol) y, de noche, luciérnagas. Nieve en invierno.
// El dibujo está en qml/Paisaje.js («bosque»): en los extremos del dock y, detrás de los iconos, apartado.
Item {
  id: f
  // Dentro del dock: sus esquinas (las pone Barra.qml). `desde` y `total` quedan por compatibilidad.
  property real radio: 0
  property real desde: 0
  property real total: 0
  property bool pie: false           // al pie de la barra: solo se redondean las esquinas de abajo
  property bool menu: false          // al pie de un menú (PaisajeMenu): la luna, más abajo
  property bool sinAstro: false      // en las islas del dock, el sol o la luna solo en una
  readonly property var b: (typeof barra !== "undefined" && barra) ? barra : null
  readonly property var t: b ? b.tema : null
  readonly property real escala: height / P.ALTO
  readonly property real largo: escala > 0 ? width / escala : 0
  Canvas {
    id: lienzo
    anchors.fill: parent
    renderStrategy: Canvas.Cooperative
    // Se vuelve a pintar cuando cambia algo de lo que lo decide (tamaño, hora del día, colores...).
    readonly property var datos: f.b && f.t ? [width, height, f.radio, f.b.momento, f.b.mes, f.b.tonoActivo,
                                  String(f.t.colores.isla), String(f.t.colores.acento), f.t.mica, !!f.t.clara, f.menu, f.sinAstro, f.pie] : []
    onDatosChanged: if (f.b && f.t) requestPaint()
    onPaint: {
      if (!f.b || !f.t) return
      P.pintar(getContext("2d"), width, height, f.radio, "bosque",
               { fondo: String(f.t.colores.isla), acento: String(f.t.colores.acento), prisma: f.b.tonoActivo,
                 mica: f.t.mica || [], momento: f.b.momento, mes: f.b.mes, clara: !!f.t.clara, menu: f.menu, sinAstro: f.sinAstro, pie: f.pie })
    }
  }
  // De noche, las luciérnagas parpadean despacio, cada una a su ritmo.
  Repeater {
    model: f.b && f.b.momento === "noche" ? P.luciernagas(f.largo) : []
    Item {
      x: modelData[0] * f.escala - width / 2
      y: modelData[1] * f.escala - height / 2
      visible: !f.pie || y > f.height * 0.6      // en la barra, solo entre la hierba: no sobre el texto
      width: 7 * f.escala; height: width
      Rectangle { anchors.fill: parent; radius: width / 2; color: "#E6EE7A"; opacity: 0.18 }
      Rectangle { anchors.centerIn: parent; width: 2.4 * f.escala; height: width; radius: width / 2; color: "#E6EE7A" }
      SequentialAnimation on opacity {
        running: !!f.b && f.b.mover && f.visible
        loops: Animation.Infinite
        onRunningChanged: if (!running) parent.opacity = 1
        PauseAnimation { duration: 300 + index * 190 }
        NumberAnimation { to: 0.15; duration: 1500; easing.type: Easing.InOutSine }
        NumberAnimation { to: 1; duration: 1500; easing.type: Easing.InOutSine }
      }
    }
  }
}

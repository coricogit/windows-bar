import QtQuick
import "../../qml/Paisaje.js" as P

// Sakura: una rama en flor en cada extremo y pétalos que caen con el viento.
// El dibujo está en qml/Paisaje.js («sakura»): en los extremos del dock y, detrás de los iconos, apartado.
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
  function rand() { return f.b ? f.b.azar() : Math.random() }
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
      P.pintar(getContext("2d"), width, height, f.radio, "sakura",
               { fondo: String(f.t.colores.isla), acento: String(f.t.colores.acento), prisma: f.b.tonoActivo,
                 mica: f.t.mica || [], momento: f.b.momento, mes: f.b.mes, clara: !!f.t.clara, menu: f.menu, sinAstro: f.sinAstro, pie: f.pie })
    }
  }
  // Unos pétalos caen con el viento, sin asomar por las esquinas.
  Item {
    id: marco
    anchors { fill: parent; leftMargin: f.radio * 0.6; rightMargin: f.radio * 0.6; topMargin: 1; bottomMargin: 1 }
    clip: true
    Repeater {
      id: petalos
      model: 5
      Rectangle {
        property real vx: 0.4 + f.rand() * 0.7
        property real vy: 0.25 + f.rand() * 0.4
        width: 7; height: 5; radius: 2.5
        opacity: f.menu ? 0.65 : 0.25      // en la barra pasan por detrás del texto: tenues
        color: index % 3 ? "#F48FB1" : "#F8BBD0"
        Component.onCompleted: { x = f.rand() * marco.width; y = f.rand() * marco.height; rotation = f.rand() * 360 }
        function caer() {
          rotation += 3 * vx
          x += vx + Math.sin(y / 6) * 0.8
          y += vy
          if (y > marco.height + 6 || x > marco.width + 8) { y = -8; x = f.rand() * marco.width }
        }
      }
    }
    Timer {
      interval: f.b ? f.b.ritmo : 200; repeat: true
      running: f.visible && !!f.b && f.b.mover
      onTriggered: { for (var i = 0; i < petalos.count; i++) petalos.itemAt(i).caer() }
    }
  }
}

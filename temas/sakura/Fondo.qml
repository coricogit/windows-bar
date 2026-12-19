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
  property bool menu: false          // al pie de un menú (PaisajeMenu): la luna, más abajo
  property bool sinAstro: false      // en las islas del dock, el sol o la luna solo en una
  readonly property var t: barra.tema
  readonly property real escala: height / P.ALTO
  readonly property real largo: escala > 0 ? width / escala : 0
  Canvas {
    id: lienzo
    anchors.fill: parent
    renderStrategy: Canvas.Cooperative
    // Se vuelve a pintar cuando cambia algo de lo que lo decide (tamaño, hora del día, colores...).
    readonly property var datos: [width, height, f.radio, barra.momento, barra.mes, barra.tonoActivo,
                                  String(f.t.colores.isla), String(f.t.colores.acento), f.t.mica, !!f.t.clara, f.menu, f.sinAstro]
    onDatosChanged: requestPaint()
    onPaint: P.pintar(getContext("2d"), width, height, f.radio, "sakura",
                      { fondo: String(f.t.colores.isla), acento: String(f.t.colores.acento), prisma: barra.tonoActivo,
                        mica: f.t.mica || [], momento: barra.momento, mes: barra.mes, clara: !!f.t.clara, menu: f.menu, sinAstro: f.sinAstro })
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
        property real vx: 0.4 + barra.azar() * 0.7
        property real vy: 0.25 + barra.azar() * 0.4
        width: 7; height: 5; radius: 2.5
        opacity: 0.65
        color: index % 3 ? "#F48FB1" : "#F8BBD0"
        Component.onCompleted: { x = barra.azar() * marco.width; y = barra.azar() * marco.height; rotation = barra.azar() * 360 }
        function caer() {
          rotation += 3 * vx
          x += vx + Math.sin(y / 6) * 0.8
          y += vy
          if (y > marco.height + 6 || x > marco.width + 8) { y = -8; x = barra.azar() * marco.width }
        }
      }
    }
    Timer {
      interval: barra.ritmo; repeat: true
      running: f.visible && barra.mover
      onTriggered: { for (var i = 0; i < petalos.count; i++) petalos.itemAt(i).caer() }
    }
  }
}

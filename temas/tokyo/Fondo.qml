import QtQuick
import "../../qml/Paisaje.js" as P

// Tokyo Night: la ciudad a lo ancho, con ventanas encendidas, luna, lluvia fina y una línea de neón.
// El dibujo está en qml/Paisaje.js («tokyo»): en los extremos del dock y, detrás de los iconos, apartado.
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
    onPaint: P.pintar(getContext("2d"), width, height, f.radio, "tokyo",
                      { fondo: String(f.t.colores.isla), acento: String(f.t.colores.acento), prisma: barra.tonoActivo,
                        mica: f.t.mica || [], momento: barra.momento, mes: barra.mes, clara: !!f.t.clara, menu: f.menu, sinAstro: f.sinAstro })
  }
  // Lluvia fina: un dibujo que se repite cada alto del dock y baja sin cortes.
  Item {
    anchors { fill: parent; leftMargin: f.radio * 0.6; rightMargin: f.radio * 0.6 }
    clip: true
    Canvas {
      id: lluvia
      width: parent.width
      height: f.height * 2
      y: -f.height
      renderStrategy: Canvas.Cooperative
      onWidthChanged: requestPaint()
      onHeightChanged: requestPaint()
      onPaint: {
        var x = getContext("2d"), s = 23, mitad = height / 2
        function azar() { s = (s * 16807) % 2147483647; return s / 2147483647 }
        x.reset()
        x.strokeStyle = "rgba(192,202,245,0.13)"
        x.lineWidth = 1
        x.beginPath()
        for (var i = 0; i < width / 9; i++) {
          var a = azar() * width, b = azar() * mitad
          for (var k = 0; k < 2; k++) { x.moveTo(a, b + k * mitad); x.lineTo(a - 3, b + k * mitad + 9) }
        }
        x.stroke()
      }
      NumberAnimation on y {
        from: -f.height; to: 0
        duration: 1100
        loops: Animation.Infinite
        running: barra.mover && f.visible && f.height > 0
      }
    }
  }
}

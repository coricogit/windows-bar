import QtQuick
import "../../qml/Paisaje.js" as P

// Aurora: tres cintas de aurora y estrellas. La del centro toma el color del programa activo (Prisma).
// El dibujo está en qml/Paisaje.js («aurora»): en los extremos del dock y, detrás de los iconos, apartado.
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
      P.pintar(getContext("2d"), width, height, f.radio, "aurora",
               { fondo: String(f.t.colores.isla), acento: String(f.t.colores.acento), prisma: f.b.tonoActivo,
                 mica: f.t.mica || [], momento: f.b.momento, mes: f.b.mes, clara: !!f.t.clara, menu: f.menu, sinAstro: f.sinAstro, pie: f.pie })
    }
  }
}

import QtQuick

// Los avisos de la barra que ya pasaron (barra/avisos.py), al pulsar el número junto a la hora.
FocusScope {
  id: raiz
  readonly property var t: barra.tema
  readonly property var c: t.colores
  readonly property real radio: t.pixelado ? 0 : 12          // 2.3, Fluent: las esquinas de Windows 11
  function velo(a) { var k = Qt.lighter(c.texto, 1.0); return Qt.rgba(k.r, k.g, k.b, a) }
  readonly property color fondo: { var k = Qt.lighter(c.fondo, 1.0); return Qt.rgba(k.r, k.g, k.b, Math.max(t.translucida ? 0.86 : 0.96, k.a)) }
  readonly property color acento: c.acento_grafico || c.acento
  width: 380
  height: Math.min(520, cabeza.height + desliza.contentHeight + 40)
  focus: true
  Keys.onEscapePressed: ventana.cerrar()
  Accessible.role: Accessible.Dialog
  Accessible.name: "Avisos de la barra"
  Rectangle {
    anchors.fill: parent
    radius: raiz.radio
    color: "transparent"          // lo pinta VidrioMenu: el escritorio difuminado y el color encima
    border.width: 1
    border.color: raiz.c.borde && Qt.lighter(raiz.c.borde, 1.0).a > 0.05 ? raiz.c.borde : raiz.velo(0.14)
    VidrioMenu { fondo: raiz.fondo; radio: raiz.radio }
  }
  Item {
    id: cabeza
    x: 16; y: 12; width: parent.width - 32; height: 28
    Text { anchors.verticalCenter: parent.verticalCenter; text: "Avisos"; color: raiz.c.texto; font.family: raiz.t.fuente; font.pixelSize: 14; font.variableAxes: ({ "opsz": 10.5 }); font.bold: true }
    Rectangle {          // 2.3: un botón discreto, como «Borrar todo» de Windows 11
      visible: barra.historial.todos.length > 0
      anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
      width: tq.implicitWidth + 20; height: 28; radius: raiz.t.pixelado ? 0 : 4
      color: zq.pressed ? raiz.velo(0.04) : zq.containsMouse ? raiz.velo(0.1) : raiz.velo(0.06)
      border.width: 1; border.color: raiz.velo(0.06)
      Accessible.role: Accessible.Button; Accessible.name: "Quitar todos los avisos"
      Text { id: tq; anchors.centerIn: parent; text: "Quitar todos"; color: raiz.c.texto; font.family: raiz.t.fuente; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }) }
      MouseArea { id: zq; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: barra.historial.vaciar("") }
    }
  }
  Flickable {
    id: desliza
    x: 12; y: cabeza.y + cabeza.height + 6
    width: parent.width - 24; height: parent.height - y - 12
    contentHeight: lista.height
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    ListaAvisos { id: lista; width: desliza.width; avisos: barra.historial.todos; c: raiz.c; letra: raiz.t.fuente; acento: raiz.acento
                  r2: raiz.t.pixelado ? 0 : 8 }
  }
}

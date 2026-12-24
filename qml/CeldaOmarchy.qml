import QtQuick

// Una pieza de la barra Omarchy (qml/BarraOmarchy.qml): un glifo, un texto o los dos, sin fondo hasta pasar el
// ratón. `abierta`: su menú está abierto, con la raya del acento como los programas.
Item {
  id: celda
  property var tema
  property string glifo: ""
  property string texto: ""
  property string ayuda: ""
  property string nombre: ayuda
  property bool abierta: false
  property color tinta: tema.colores.texto
  property real relleno: 9
  signal pulsado(int boton)
  signal rueda(int paso)
  width: visible ? fila.implicitWidth + 2 * relleno : 0
  height: tema.alto
  Accessible.role: Accessible.Button
  Accessible.name: nombre
  Accessible.onPressAction: celda.pulsado(Qt.LeftButton)
  Rectangle { anchors.fill: parent; color: zona.containsMouse ? celda.tema.colores.encima : "transparent" }
  Rectangle {
    visible: celda.abierta
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
    height: 2; color: celda.tema.colores.acento
  }
  Row {
    id: fila
    anchors.centerIn: parent
    spacing: 7
    Texto {
      visible: celda.glifo !== ""
      anchors.verticalCenter: parent.verticalCenter
      tema: celda.tema; text: celda.glifo; color: celda.tinta
      font.family: "Segoe Fluent Icons"; font.pixelSize: 15; font.bold: false
    }
    Texto {
      visible: celda.texto !== ""
      anchors.verticalCenter: parent.verticalCenter
      tema: celda.tema; text: celda.texto; color: celda.tinta
    }
  }
  Aviso { texto: celda.ayuda; fuente: zona; ladoForzado: "arriba" }
  MouseArea {
    id: zona
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    onClicked: function(e) { celda.pulsado(e.button) }
    onWheel: function(w) { if (w.angleDelta.y !== 0) celda.rueda(w.angleDelta.y > 0 ? 1 : -1) }
  }
}

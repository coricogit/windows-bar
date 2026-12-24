import QtQuick

// Una pieza de la barra Omarchy (qml/BarraOmarchy.qml): un símbolo, un texto o los dos, sin fondo hasta pasar el
// ratón. `abierta`: su menú está abierto, con la misma raya que el programa activo.
Item {
  id: celda
  property var tema
  property string glifo: ""
  property string texto: ""
  property string ayuda: ""
  property string nombre: ayuda
  property bool abierta: false
  property color tinta: tema.colores.texto
  signal pulsado(int boton)
  signal rueda(int paso)
  width: !visible ? 0 : texto === "" ? 27 : fila.implicitWidth + 16
  height: tema.alto
  Accessible.role: Accessible.Button
  Accessible.name: nombre
  Accessible.onPressAction: celda.pulsado(Qt.LeftButton)
  Rectangle { anchors.fill: parent; color: zona.containsMouse ? celda.tema.colores.encima : "transparent" }
  Rectangle {
    visible: celda.abierta
    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 1 }
    width: Math.max(11, parent.width - 16); height: 2; color: celda.tema.colores.texto
  }
  Row {
    id: fila
    anchors.centerIn: parent
    spacing: 6
    Simbolo {
      visible: celda.glifo !== ""
      anchors.verticalCenter: parent.verticalCenter
      tema: celda.tema; glifo: celda.glifo; color: celda.tinta; font.pixelSize: 14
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

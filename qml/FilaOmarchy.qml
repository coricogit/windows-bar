import QtQuick

// Una fila de los menús de Omarchy: elegida (con el teclado, el ratón o el foco), fondo suave y texto del acento.
// `casilla`: -1 sin ella, 0 vacía, 1 marcada (un cuadrado, no solo un color).
Item {
  id: fila
  property string glifo: ""
  property string imagen: ""
  property string texto: ""
  property string derecha: ""
  property int casilla: -1
  property bool elegida: zona.containsMouse || activeFocus
  property bool conFoco: true
  property real letra: 14
  readonly property var c: barra.tema.colores
  readonly property color tinta: elegida ? c.acento : c.texto
  signal pulsar()
  signal encima()
  width: parent ? parent.width : 300
  height: 40
  activeFocusOnTab: conFoco
  Accessible.role: casilla >= 0 ? Accessible.CheckBox : Accessible.Button
  Accessible.name: texto + (derecha ? ", " + derecha : "")
  Accessible.checked: casilla === 1
  Accessible.onPressAction: fila.pulsar()
  Keys.onReturnPressed: fila.pulsar()
  Keys.onEnterPressed: fila.pulsar()
  Keys.onSpacePressed: fila.pulsar()
  Rectangle { anchors.fill: parent; color: fila.elegida ? fila.c.encima : "transparent"; border.width: fila.activeFocus ? 1 : 0; border.color: fila.c.acento }
  Rectangle {
    id: cuadro
    visible: fila.casilla >= 0
    x: 10; anchors.verticalCenter: parent.verticalCenter
    width: 12; height: 12
    color: fila.casilla === 1 ? fila.c.borde : "transparent"; border.width: 2; border.color: fila.c.borde
  }
  Texto {
    visible: fila.glifo !== "" && fila.imagen === "" && !cuadro.visible
    x: 12; anchors.verticalCenter: parent.verticalCenter
    text: fila.glifo; color: fila.tinta; font.family: "Segoe Fluent Icons"; font.pixelSize: 16; font.bold: false
  }
  Image {
    visible: fila.imagen !== ""
    x: 10; anchors.verticalCenter: parent.verticalCenter
    width: 20; height: 20; source: fila.imagen
    sourceSize: Qt.size(Math.round(20 * Screen.devicePixelRatio), Math.round(20 * Screen.devicePixelRatio))
  }
  Texto {
    id: principal
    x: cuadro.visible ? 34 : fila.glifo !== "" || fila.imagen !== "" ? 42 : 10
    width: Math.min(implicitWidth, parent.width - x - 10 - (lado.visible ? lado.width + 10 : 0))
    anchors.verticalCenter: parent.verticalCenter
    text: fila.texto; color: fila.tinta; font.pixelSize: fila.letra; elide: Text.ElideRight
  }
  Texto {
    id: lado
    visible: text !== ""
    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
    width: Math.min(implicitWidth, fila.width * 0.45); horizontalAlignment: Text.AlignRight
    text: fila.derecha; color: fila.c.tenue; font.pixelSize: 13; elide: Text.ElideRight
  }
  MouseArea {
    id: zona
    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
    onPositionChanged: fila.encima()
    onClicked: fila.pulsar()
  }
}

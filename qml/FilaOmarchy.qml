import QtQuick

// Una fila de los menús de Omarchy: elegida (con el teclado, el ratón o el foco), fondo suave y texto del acento.
// `casilla`: -1 sin ella, 0 vacía, 1 marcada (un cuadrado, no solo un color). `mosaico`: un interruptor con su
// símbolo, relleno si está puesto y con borde si no; cómo está lo dice también el texto de la derecha.
Item {
  id: fila
  property string glifo: ""
  property string imagen: ""
  property string texto: ""
  property string derecha: ""
  property int casilla: -1
  property bool mosaico: false
  property bool flecha: false               // lleva a otro menú
  property real icono: 16
  property real hueco: 28                   // la columna del símbolo
  property bool elegida: zona.containsMouse || activeFocus
  property bool conFoco: true
  property real letra: 13
  readonly property bool puesto: mosaico && casilla === 1
  function velo(a) { var k = Qt.lighter(c.texto, 1.0); return Qt.rgba(k.r, k.g, k.b, a) }
  readonly property var c: barra.tema.colores
  readonly property color tinta: elegida ? c.acento : c.texto
  signal pulsar()
  signal encima()
  width: parent ? parent.width : 300
  height: 36
  activeFocusOnTab: conFoco
  Accessible.role: casilla >= 0 ? Accessible.CheckBox : Accessible.Button
  Accessible.name: texto + (derecha ? ", " + derecha : "")
  Accessible.checked: casilla === 1
  Accessible.onPressAction: fila.pulsar()
  Keys.onReturnPressed: fila.pulsar()
  Keys.onEnterPressed: fila.pulsar()
  Keys.onSpacePressed: fila.pulsar()
  Rectangle { anchors.fill: parent; color: fila.puesto ? fila.velo(0.18) : fila.elegida ? fila.c.encima : "transparent"
              border.width: fila.activeFocus || (fila.mosaico && !fila.puesto) ? 1 : 0; border.color: fila.activeFocus ? fila.c.acento : fila.velo(0.45) }
  Rectangle {
    id: cuadro
    visible: fila.casilla >= 0 && !fila.mosaico
    x: 10; anchors.verticalCenter: parent.verticalCenter
    width: 12; height: 12
    color: fila.casilla === 1 ? fila.c.borde : "transparent"; border.width: 2; border.color: fila.c.borde
  }
  Simbolo {
    visible: fila.glifo !== "" && fila.imagen === "" && !cuadro.visible
    x: 8; width: fila.hueco; anchors.verticalCenter: parent.verticalCenter
    glifo: fila.glifo; color: fila.tinta; font.pixelSize: fila.icono
  }
  Image {
    visible: fila.imagen !== ""
    x: 8 + (fila.hueco - width) / 2; anchors.verticalCenter: parent.verticalCenter
    width: fila.icono + 2; height: width; source: fila.imagen === "" ? "" : fila.imagen + (barra.tema.estiloIconos || "")
    sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(width * Screen.devicePixelRatio))
  }
  Texto {
    id: principal
    x: cuadro.visible ? 34 : fila.glifo !== "" || fila.imagen !== "" ? 14 + fila.hueco : 10
    width: Math.min(implicitWidth, parent.width - x - 10 - (lado.visible ? lado.width + 10 : 0))
    anchors.verticalCenter: parent.verticalCenter
    text: fila.texto; color: fila.tinta; font.pixelSize: fila.letra; elide: Text.ElideRight
  }
  Texto {
    id: lado
    visible: text !== ""
    anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
    width: Math.min(implicitWidth, fila.width * 0.45); horizontalAlignment: Text.AlignRight
    text: fila.derecha; color: fila.puesto ? fila.c.texto : fila.c.tenue; font.pixelSize: 12; elide: Text.ElideRight
  }
  Simbolo {
    visible: fila.flecha
    anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
    nombre: "derecha"; color: fila.c.tenue; font.pixelSize: 16
  }
  MouseArea {
    id: zona
    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
    onPositionChanged: fila.encima()
    onClicked: fila.pulsar()
  }
}

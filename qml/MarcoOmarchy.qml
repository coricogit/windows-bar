import QtQuick

// El marco de los menús de Omarchy: plano, recto y con 2 px del acento. Lo de dentro va en una columna.
FocusScope {
  id: raiz
  default property alias contenido: cuerpo.data
  property string titulo: ""
  property string alLado: ""
  property bool abierta: false              // lo pone barra/emergente.py
  property real aire: 20
  property alias espacio: cuerpo.spacing
  readonly property var t: barra.tema
  readonly property var c: t.colores
  width: 360
  height: cuerpo.y + cuerpo.implicitHeight + aire
  focus: true
  Keys.onEscapePressed: ventana.cerrar()
  Accessible.role: Accessible.Dialog
  Accessible.name: titulo
  Rectangle { anchors.fill: parent; color: raiz.c.fondo; border.width: 2; border.color: raiz.c.borde }
  Texto { visible: raiz.titulo !== ""; x: raiz.aire; y: raiz.aire; text: raiz.titulo; font.pixelSize: 16; font.bold: true }
  Texto {
    anchors { right: parent.right; rightMargin: raiz.aire }
    y: raiz.aire; height: 22; text: raiz.alLado; color: raiz.c.tenue; font.pixelSize: 14
  }
  Column {
    id: cuerpo
    x: raiz.aire; y: raiz.aire + (raiz.titulo !== "" ? 34 : 0)
    width: parent.width - 2 * raiz.aire
  }
}

import QtQuick

// El marco de los menús de Omarchy: plano, recto y con 2 px del acento. Lo de dentro va en una columna.
FocusScope {
  id: raiz
  default property alias contenido: cuerpo.data
  property string titulo: ""
  property string alLado: ""
  property bool abierta: false              // lo pone barra/emergente.py
  property real aire: 14
  property alias espacio: cuerpo.spacing
  readonly property var t: barra.tema
  readonly property var c: t.colores
  width: 300
  height: cuerpo.y + cuerpo.implicitHeight + aire
  focus: true
  Keys.onEscapePressed: ventana.cerrar()
  Accessible.role: Accessible.Dialog
  Accessible.name: titulo
  Rectangle { anchors.fill: parent; color: raiz.c.fondo; border.width: 2; border.color: raiz.c.borde }
  Texto { visible: raiz.titulo !== ""; x: raiz.aire; y: raiz.aire; text: raiz.titulo; height: 20; font.pixelSize: 14; font.bold: true }
  Texto {
    anchors { right: parent.right; rightMargin: raiz.aire }
    y: raiz.aire; height: 20; text: raiz.alLado; color: raiz.c.tenue; font.pixelSize: 12
  }
  Column {
    id: cuerpo
    x: raiz.aire; y: raiz.aire + (raiz.titulo !== "" ? 32 : 0)
    width: parent.width - 2 * raiz.aire
  }
}

import QtQuick
import "Simbolos.js" as S

// La búsqueda de Alt+Espacio (barra/busqueda.py): escribir y elegir. Los colores, los del tema; la forma, la de
// la disposición (temas.colores_buscador): plana y recta en Omarchy, redondeada en las demás. Flechas e Intro;
// Esc borra lo escrito y, vacía, la cierra.
FocusScope {
  id: raiz
  readonly property var a: busqueda.aspecto
  readonly property var filas: busqueda.filas
  property bool abierta: false
  property int elegido: 0
  property alias texto: campo.text
  onAbiertaChanged: if (abierta) { campo.text = ""; elegido = 0; campo.forceActiveFocus() }
  onFilasChanged: if (elegido >= filas.length) elegido = Math.max(0, filas.length - 1)
  width: 560
  height: columna.y + columna.implicitHeight + 18
  focus: true
  Accessible.role: Accessible.Dialog
  Accessible.name: "Buscar"
  function mover(p) { if (filas.length) elegido = (elegido + p + filas.length) % filas.length }

  Rectangle {
    anchors.fill: parent
    color: raiz.a.fondo; radius: raiz.a.radio; border.width: raiz.a.grosor; border.color: raiz.a.borde
  }
  TextInput {
    id: campo
    x: 24; y: 18; width: parent.width - 48; height: 36
    verticalAlignment: TextInput.AlignVCenter
    focus: true; clip: true; selectByMouse: true; maximumLength: 200
    color: raiz.a.texto; selectionColor: raiz.a.acento; selectedTextColor: raiz.a.fondo
    font.family: barra.tema.fuente; font.pixelSize: 16
    onTextChanged: { raiz.elegido = 0; busqueda.buscar(text) }
    Accessible.role: Accessible.EditableText; Accessible.name: "Buscar programas, archivos, ajustes y cuentas"
    Texto { visible: campo.text === ""; height: parent.height; text: "Buscar…"; color: raiz.a.tenue; font.pixelSize: 16; font.bold: false }
    Keys.onPressed: function(e) {
      if (e.key === Qt.Key_Down || (e.key === Qt.Key_Tab && !(e.modifiers & Qt.ShiftModifier))) raiz.mover(1)
      else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab || e.key === Qt.Key_Tab) raiz.mover(-1)
      else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { if (!e.isAutoRepeat) busqueda.usar(raiz.elegido) }
      else if (e.key === Qt.Key_Escape) { if (text !== "") text = ""; else ventana.cerrar() }
      else return
      e.accepted = true
    }
  }
  Column {
    id: columna
    x: 18; y: 60; width: parent.width - 36
    spacing: 3
    Repeater {
      model: raiz.filas.length
      Item {
        id: fila
        readonly property var f: raiz.filas[index] || ({ nombre: "", detalle: "", tipo: "", simbolo: "", icono: "" })
        readonly property bool sel: index === raiz.elegido
        width: columna.width; height: f.detalle ? 58 : 50
        Accessible.role: Accessible.ListItem
        Accessible.name: f.nombre + (f.detalle ? ", " + f.detalle : "") + ", " + f.tipo
        Accessible.selected: sel
        Accessible.onPressAction: busqueda.usar(index)
        Rectangle { anchors.fill: parent; radius: raiz.a.radioFila; color: fila.sel ? raiz.a.encima : "transparent" }
        Simbolo {
          visible: fila.f.icono === ""
          x: 8; width: 36; anchors.verticalCenter: parent.verticalCenter
          nombre: fila.f.simbolo; color: fila.sel ? raiz.a.acento : raiz.a.texto; font.pixelSize: 18
        }
        Image {
          visible: fila.f.icono !== ""
          x: 8 + (36 - width) / 2; anchors.verticalCenter: parent.verticalCenter
          width: barra.tema.omarchy ? 20 : 24; height: width
          source: fila.f.icono === "" ? "" : fila.f.icono + (barra.tema.estiloIconos || "")
          sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(width * Screen.devicePixelRatio))
        }
        Column {
          x: 52; width: parent.width - x - tipo.implicitWidth - 26
          anchors.verticalCenter: parent.verticalCenter
          spacing: 2
          Texto { width: parent.width; text: fila.f.nombre; color: fila.sel ? raiz.a.acento : raiz.a.texto; font.pixelSize: barra.tema.omarchy ? 16 : 15; font.bold: false; elide: Text.ElideRight }
          Texto { visible: text !== ""; width: parent.width; text: fila.f.detalle; color: raiz.a.tenue; font.pixelSize: 11; font.bold: false; elide: Text.ElideRight }
        }
        Texto {
          id: tipo
          anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
          text: fila.f.tipo; color: raiz.a.tenue; font.pixelSize: 11; font.bold: false
        }
        MouseArea {
          anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
          onPositionChanged: raiz.elegido = index
          onClicked: busqueda.usar(index)
        }
      }
    }
    Texto { visible: raiz.filas.length === 0; x: 10; height: 50; text: "Leyendo tus programas…"; color: raiz.a.tenue; font.pixelSize: 14; font.bold: false }
  }
}

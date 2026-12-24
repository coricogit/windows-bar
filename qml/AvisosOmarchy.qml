import QtQuick

// Los avisos de Omarchy: una lista plana. Clic: lo que haga el aviso; Supr o la equis, quitarlo.
MarcoOmarchy {
  id: raiz
  readonly property var avisos: barra.historial.todos
  width: 340
  titulo: "Avisos"
  alLado: avisos.length ? "" + avisos.length : ""

  Texto { visible: raiz.avisos.length === 0; height: 48; text: "Nada por ahora"; color: raiz.c.tenue }
  ListView {
    id: lista
    width: parent.width; height: Math.min(contentHeight, 420)
    clip: true; boundsBehavior: Flickable.StopAtBounds
    model: raiz.avisos
    delegate: Item {
      id: av
      readonly property var a: modelData
      readonly property bool encima: za.containsMouse || zx.containsMouse || activeFocus
      width: lista.width; height: textos.implicitHeight + 24
      activeFocusOnTab: true
      Accessible.role: Accessible.ListItem
      Accessible.name: a.titulo + (a.detalle ? ". " + a.detalle : "") + ", a las " + a.hora_texto
      Keys.onReturnPressed: if (a.pulsable) barra.historial.pulsar(a.id, -1)
      Keys.onDeletePressed: barra.historial.quitar(a.id)
      Rectangle { anchors.fill: parent; color: av.encima ? raiz.c.encima : "transparent"; border.width: av.activeFocus ? 1 : 0; border.color: raiz.c.acento }
      Rectangle { width: parent.width; height: 1; color: raiz.c.encima }
      Rectangle { visible: av.a.tipo === "error" || av.a.tipo === "aviso"; y: 12; width: 2; height: parent.height - 24; color: raiz.c.alerta }
      MouseArea { id: za; anchors.fill: parent; hoverEnabled: true; cursorShape: av.a.pulsable ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: if (av.a.pulsable) barra.historial.pulsar(av.a.id, -1) }
      Column {
        id: textos
        x: 10; y: 12; width: parent.width - 20; spacing: 2
        Texto { width: parent.width - 60; text: av.a.titulo; font.bold: true; font.pixelSize: 13; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight }
        Texto { visible: text !== ""; width: parent.width; text: av.a.detalle || ""; color: raiz.c.tenue; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight }
        Row {
          visible: av.a.acciones.length > 0; spacing: 8; topPadding: 6
          Repeater {
            model: av.a.acciones
            FilaOmarchy { width: Math.min(160, 24 + modelData.length * 9); height: 32; texto: modelData; onPulsar: barra.historial.pulsar(av.a.id, index)
                          Rectangle { anchors.fill: parent; color: "transparent"; border.width: 2; border.color: raiz.c.encima } }
          }
        }
      }
      Texto {
        anchors { right: parent.right; rightMargin: 10 } y: 12
        text: av.encima ? "\uE8BB" : av.a.hora_texto; color: zx.containsMouse ? raiz.c.alerta : raiz.c.tenue
        font.family: av.encima ? "Segoe Fluent Icons" : barra.tema.fuente; font.pixelSize: av.encima ? 11 : 12
        MouseArea { id: zx; anchors.fill: parent; anchors.margins: -8; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: barra.historial.quitar(av.a.id) }
      }
    }
  }
  Item { width: 1; height: 10 }
  FilaOmarchy { texto: "No molestar"; casilla: barra.concentrado ? 1 : 0; onPulsar: barra.concentrarse(!barra.concentrado) }
  FilaOmarchy { visible: raiz.avisos.length > 0; texto: "Borrar todos"; glifo: "\uE74D"; onPulsar: barra.historial.vaciar("") }
}

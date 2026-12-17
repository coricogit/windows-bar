import QtQuick

// Los avisos que ya pasaron (barra/avisos.py), lo más nuevo arriba: icono, texto, hora, sus botones
// (mientras la barra siga abierta) y una X para quitarlo. La usan el calendario («Hoy») y la lista de
// avisos que sale del número junto a la hora.
Column {
  id: lista
  property var avisos: []
  property var c: barra.tema.colores
  property string letra: barra.tema.fuente
  property real r2: 8
  property color acento: c.acento
  spacing: 4
  function velo(a) { var k = Qt.lighter(c.texto, 1.0); return Qt.rgba(k.r, k.g, k.b, a) }
  function glifo(a) {
    if (a.icono) return a.icono
    return ({ ok: "", error: "", aviso: "", info: "" })[a.tipo] || ""
  }
  Text {
    visible: lista.avisos.length === 0
    width: lista.width
    text: "Nada por aquí."
    color: lista.c.tenue
    font.family: lista.letra; font.pixelSize: 12; font.variableAxes: ({ "opsz": font.pixelSize >= 20 ? 36 : font.pixelSize > 12 ? 10.5 : 8 })
    padding: 8
  }
  Repeater {
    model: lista.avisos
    Rectangle {
      id: fila
      readonly property var a: modelData
      width: lista.width
      height: Math.max(50, texto.height + (botones.visible ? botones.height + 8 : 0) + 18)
      radius: lista.r2
      color: za.containsMouse || activeFocus ? lista.velo(0.11) : lista.velo(0.06)
      border.width: activeFocus ? 2 : !a.visto ? 1 : 0
      border.color: activeFocus ? lista.c.texto : lista.acento
      activeFocusOnTab: true
      Accessible.role: Accessible.ListItem
      Accessible.name: a.titulo + (a.detalle ? ". " + a.detalle : "") + ", a las " + a.hora_texto + (a.visto ? "" : ", sin ver")
      Keys.onReturnPressed: if (a.pulsable) barra.historial.pulsar(a.id, -1)
      Keys.onDeletePressed: barra.historial.quitar(a.id)
      MouseArea { id: za; anchors.fill: parent; hoverEnabled: true; cursorShape: fila.a.pulsable ? Qt.PointingHandCursor : Qt.ArrowCursor
                  onClicked: if (fila.a.pulsable) barra.historial.pulsar(fila.a.id, -1) }
      Image {
        id: img
        visible: (fila.a.imagen || "") !== ""
        x: 10; y: 13
        width: 22; height: 22
        sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
        source: fila.a.imagen || ""
      }
      Text {
        visible: !img.visible
        x: 12; y: 15
        text: lista.glifo(fila.a)
        font.family: "Segoe Fluent Icons"; font.pixelSize: 16; font.variableAxes: ({ "opsz": font.pixelSize >= 20 ? 36 : font.pixelSize > 12 ? 10.5 : 8 })
        color: fila.a.tipo === "error" ? (lista.c.alerta || "#E5484D") : lista.acento
      }
      Column {
        id: texto
        x: 42; y: 9
        width: parent.width - x - 44
        Text {
          width: parent.width
          text: fila.a.titulo
          color: lista.c.texto
          font.family: lista.letra; font.pixelSize: 12; font.variableAxes: ({ "opsz": font.pixelSize >= 20 ? 36 : font.pixelSize > 12 ? 10.5 : 8 }); font.bold: true
          elide: Text.ElideRight
        }
        Text {
          visible: text !== ""
          width: parent.width
          text: fila.a.detalle || ""
          color: lista.c.tenue
          font.family: lista.letra; font.pixelSize: 11; font.variableAxes: ({ "opsz": font.pixelSize >= 20 ? 36 : font.pixelSize > 12 ? 10.5 : 8 })
          wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
        }
      }
      Text {
        anchors.right: parent.right; anchors.rightMargin: 30; y: 10
        text: fila.a.hora_texto
        color: lista.c.tenue
        font.family: lista.letra; font.pixelSize: 10; font.variableAxes: ({ "opsz": font.pixelSize >= 20 ? 36 : font.pixelSize > 12 ? 10.5 : 8 })
      }
      Rectangle {          // quitarlo
        anchors.right: parent.right; anchors.rightMargin: 6; y: 6
        width: 20; height: 20; radius: 10
        color: zx.containsMouse ? lista.velo(0.16) : "transparent"
        Accessible.role: Accessible.Button; Accessible.name: "Quitar este aviso"
        Text { anchors.centerIn: parent; text: ""; font.family: "Segoe Fluent Icons"; font.pixelSize: 9; font.variableAxes: ({ "opsz": font.pixelSize >= 20 ? 36 : font.pixelSize > 12 ? 10.5 : 8 }); color: lista.c.tenue }
        MouseArea { id: zx; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: barra.historial.quitar(fila.a.id) }
      }
      Row {
        id: botones
        visible: (fila.a.acciones || []).length > 0
        x: 42; anchors.bottom: parent.bottom; anchors.bottomMargin: 8
        spacing: 6
        Repeater {
          model: fila.a.acciones || []
          Rectangle {
            width: tb.implicitWidth + 18; height: 22; radius: 11
            color: index === 0 ? lista.acento : zb.containsMouse ? lista.velo(0.16) : lista.velo(0.09)
            Accessible.role: Accessible.Button; Accessible.name: modelData
            Text { id: tb; anchors.centerIn: parent; text: modelData; font.family: lista.letra; font.pixelSize: 11; font.variableAxes: ({ "opsz": font.pixelSize >= 20 ? 36 : font.pixelSize > 12 ? 10.5 : 8 }); font.bold: true
                   color: index === 0 ? (Qt.lighter(lista.acento, 1.0).hslLightness > 0.6 ? "#000000" : "#FFFFFF") : lista.c.texto }
            MouseArea { id: zb; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: barra.historial.pulsar(fila.a.id, index) }
          }
        }
      }
    }
  }
}

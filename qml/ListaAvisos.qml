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
    font.family: lista.letra; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 })
    padding: 8
  }
  Repeater {
    model: lista.avisos
    // 2.3, como en la maqueta (y los avisos de Windows 11): el icono, «programa · hora» en pequeño, el
    // título en negrita y el detalle; sin ver, un punto del acento. La X para quitarlo, al pasar el ratón.
    Rectangle {
      id: fila
      readonly property var a: modelData
      readonly property bool encima: za.containsMouse || zx.containsMouse || activeFocus
      width: lista.width
      height: texto.height + (botones.visible ? botones.height + 8 : 0) + 20
      radius: lista.r2
      color: za.containsMouse || activeFocus ? lista.velo(0.1) : lista.velo(0.06)
      border.width: activeFocus ? 2 : 0
      border.color: lista.c.texto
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
        x: 10; y: 11
        width: 20; height: 20
        sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
        source: fila.a.imagen || ""
      }
      Text {
        visible: !img.visible
        x: 10; y: 12; width: 20
        horizontalAlignment: Text.AlignHCenter
        text: lista.glifo(fila.a)
        font.family: "Segoe Fluent Icons"; font.pixelSize: 16; font.variableAxes: ({ "opsz": 10.5 })
        color: fila.a.tipo === "error" ? (lista.c.alerta || "#E5484D") : lista.acento
      }
      Column {
        id: texto
        x: 40; y: 10
        width: parent.width - x - 34
        spacing: 2
        Row {
          spacing: 6
          Text {
            text: (fila.a.app ? fila.a.app + " · " : "") + fila.a.hora_texto
            color: lista.c.tenue
            font.family: lista.letra; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 })
          }
          Rectangle { visible: !fila.a.visto; anchors.verticalCenter: parent.verticalCenter; width: 6; height: 6; radius: 3; color: lista.acento }
        }
        Text {
          width: parent.width
          text: fila.a.titulo
          color: lista.c.texto
          font.family: lista.letra; font.pixelSize: 13; font.variableAxes: ({ "opsz": 10.5 }); font.bold: true
          elide: Text.ElideRight
        }
        Text {
          visible: text !== ""
          width: parent.width
          text: fila.a.detalle || ""
          color: lista.c.tenue
          font.family: lista.letra; font.pixelSize: 13; font.variableAxes: ({ "opsz": 10.5 })
          wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
        }
      }
      Rectangle {          // quitarlo
        visible: fila.encima
        anchors.right: parent.right; anchors.rightMargin: 6; y: 6
        width: 24; height: 24; radius: 4
        color: zx.containsMouse ? lista.velo(0.14) : "transparent"
        Accessible.role: Accessible.Button; Accessible.name: "Quitar este aviso"
        Text { anchors.centerIn: parent; text: "\uE711"; font.family: "Segoe Fluent Icons"; font.pixelSize: 10; font.variableAxes: ({ "opsz": 8 }); color: lista.c.tenue }
        MouseArea { id: zx; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: barra.historial.quitar(fila.a.id) }
      }
      Row {
        id: botones
        visible: (fila.a.acciones || []).length > 0
        x: 40; anchors.bottom: parent.bottom; anchors.bottomMargin: 10
        spacing: 6
        Repeater {
          model: fila.a.acciones || []
          Rectangle {
            width: tb.implicitWidth + 20; height: 26; radius: 4
            color: index === 0 ? lista.acento : zb.containsMouse ? lista.velo(0.16) : lista.velo(0.09)
            Accessible.role: Accessible.Button; Accessible.name: modelData
            Text { id: tb; anchors.centerIn: parent; text: modelData; font.family: lista.letra; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 })
                   color: index === 0 ? (Qt.lighter(lista.acento, 1.0).hslLightness > 0.6 ? "#000000" : "#FFFFFF") : lista.c.texto }
            MouseArea { id: zb; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: barra.historial.pulsar(fila.a.id, index) }
          }
        }
      }
    }
  }
}

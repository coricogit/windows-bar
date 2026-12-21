import QtQuick

// Tarjetas de alertas v5.0 — Dank Material Edition (barra/avisos.py):
// Usadas en Centro de Alertas y DankDash (pestaña Alertas).
// Tarjetas tonales M3 (18 px) con baldosa squircle de 36×36, meta+hora, indicador de no leída,
// botones de acción en píldora y cierre circular al pasar el ratón.
Column {
  id: lista
  property var avisos: []
  property var c: barra.tema.colores
  property var m3: (typeof barra !== "undefined" && barra && barra.tema && barra.tema.m3) ? barra.tema.m3 : ({})
  property string letra: barra.tema.fuente
  property real r2: 18
  property color acento: m3.primary || c.acento
  spacing: 8
  function velo(a) { var k = Qt.lighter(c.texto, 1.0); return Qt.rgba(k.r, k.g, k.b, a) }
  function sobre(col) { return Qt.lighter(col, 1.0).hslLightness > 0.6 ? "#000000" : "#FFFFFF" }
  function glifo(a) {
    if (a.icono) return a.icono
    return ({ ok: "\uE73E", error: "\uE783", aviso: "\uE7BA", info: "\uE946" })[a.tipo] || "\uE946"
  }
  function colorTipo(a) {
    if (a.tipo === "ok") return "#3DD68C"
    if (a.tipo === "aviso") return "#FFB020"
    if (a.tipo === "error") return m3.error || c.alerta || "#FF5A5F"
    return acento
  }
  function etiquetaTipo(a) {
    if (a.app) return a.app
    return ({ ok: "Completado", aviso: "Atención", error: "Alerta", info: "Sistema" })[a.tipo] || "Sistema"
  }

  // Estado vacío tonal M3
  Item {
    visible: lista.avisos.length === 0
    width: lista.width; height: 112
    Column {
      anchors.centerIn: parent
      spacing: 6
      Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        width: 40; height: 40; radius: lista.r2 === 0 ? 0 : 16
        color: lista.m3.secondaryCont || lista.velo(0.08)
        Text {
          anchors.centerIn: parent; text: "\uE73E"
          font.family: "Segoe Fluent Icons"; font.pixelSize: 16; font.variableAxes: ({ "opsz": 10.5 })
          color: lista.m3.onSecondaryCont || lista.c.tenue
        }
      }
      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: "Todo al día"
        color: lista.c.texto
        font.family: lista.letra; font.pixelSize: 13; font.variableAxes: ({ "opsz": 10.5 }); font.bold: true
      }
      Text {
        anchors.horizontalCenter: parent.horizontalCenter
        text: "No tienes alertas pendientes en esta vista."
        color: lista.c.tenue
        font.family: lista.letra; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 })
      }
    }
  }

  Repeater {
    model: lista.avisos
    Rectangle {
      id: fila
      readonly property var a: modelData
      readonly property color marca: lista.colorTipo(a)
      readonly property bool encima: za.containsMouse || zx.containsMouse || activeFocus
      width: lista.width
      height: Math.max(70, texto.height + (botones.visible ? botones.height + 12 : 0) + 24)
      radius: lista.r2
      color: za.containsMouse || activeFocus
             ? (lista.m3.surfaceHigh || lista.velo(0.11))
             : (a.visto ? (lista.m3.surfaceLow || lista.velo(0.05)) : (lista.m3.surfaceHigh || lista.velo(0.085)))
      border.width: activeFocus ? 2 : (lista.r2 === 0 ? 1 : (!a.visto ? 1 : 0))
      border.color: activeFocus ? lista.c.texto : (!a.visto ? Qt.rgba(marca.r, marca.g, marca.b, 0.28) : (lista.m3.outlineSubtle || lista.velo(0.06)))
      Behavior on color { ColorAnimation { duration: 140 } }
      activeFocusOnTab: true
      Accessible.role: Accessible.ListItem
      Accessible.name: a.titulo + (a.detalle ? ". " + a.detalle : "") + ", a las " + a.hora_texto + (a.visto ? "" : ", sin ver")
      Keys.onReturnPressed: if (a.pulsable) barra.historial.pulsar(a.id, -1)
      Keys.onDeletePressed: barra.historial.quitar(a.id)

      MouseArea {
        id: za; anchors.fill: parent; hoverEnabled: true
        cursorShape: fila.a.pulsable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (fila.a.pulsable) barra.historial.pulsar(fila.a.id, -1)
      }

      // Baldosa squircle tonal (36×36)
      Rectangle {
        x: 14; y: 14
        width: 36; height: 36
        radius: lista.r2 === 0 ? 0 : 12
        color: fila.a.tipo === "error" && lista.m3.errorCont ? lista.m3.errorCont
               : fila.a.tipo === "info" && lista.m3.primaryCont ? lista.m3.primaryCont
               : Qt.rgba(fila.marca.r, fila.marca.g, fila.marca.b, 0.18)
        Image {
          id: img
          visible: (fila.a.imagen || "") !== ""
          anchors.centerIn: parent
          width: 24; height: 24
          sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
          source: fila.a.imagen || ""
        }
        Text {
          visible: !img.visible
          anchors.centerIn: parent
          text: lista.glifo(fila.a)
          font.family: "Segoe Fluent Icons"; font.pixelSize: 16; font.variableAxes: ({ "opsz": 10.5 })
          color: fila.a.tipo === "error" && lista.m3.onErrorCont ? lista.m3.onErrorCont
                 : fila.a.tipo === "info" && lista.m3.onPrimaryCont ? lista.m3.onPrimaryCont
                 : fila.marca
        }
      }

      Column {
        id: texto
        x: 62; y: 12
        width: parent.width - x - 36
        spacing: 2
        Row {
          spacing: 6
          Text {
            text: lista.etiquetaTipo(fila.a) + " · " + fila.a.hora_texto
            color: lista.c.tenue
            font.family: lista.letra; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 })
          }
          Rectangle {
            visible: !fila.a.visto
            anchors.verticalCenter: parent.verticalCenter
            width: 7; height: 7; radius: 3.5; color: fila.marca
          }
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
          font.family: lista.letra; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 })
          wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
        }
      }

      // Quitar alerta (circular)
      Rectangle {
        visible: fila.encima
        anchors.right: parent.right; anchors.rightMargin: 10; y: 10
        width: 24; height: 24; radius: lista.r2 === 0 ? 0 : 12
        color: zx.containsMouse ? lista.velo(0.16) : "transparent"
        Accessible.role: Accessible.Button; Accessible.name: "Quitar este aviso"
        Text { anchors.centerIn: parent; text: "\uE711"; font.family: "Segoe Fluent Icons"; font.pixelSize: 9; font.variableAxes: ({ "opsz": 8 }); color: lista.c.tenue }
        MouseArea { id: zx; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: barra.historial.quitar(fila.a.id) }
      }

      // Botones de acción en píldora
      Row {
        id: botones
        visible: (fila.a.acciones || []).length > 0
        x: 62; anchors.bottom: parent.bottom; anchors.bottomMargin: 12
        spacing: 6
        Repeater {
          model: fila.a.acciones || []
          Rectangle {
            width: tb.implicitWidth + 20; height: 26; radius: lista.r2 === 0 ? 0 : 13
            color: index === 0 ? (zb.containsMouse ? Qt.lighter(fila.marca, 1.1) : fila.marca)
                   : (zb.containsMouse ? (lista.m3.secondaryCont || lista.velo(0.18)) : (lista.m3.surface || lista.velo(0.10)))
            Behavior on color { ColorAnimation { duration: 130 } }
            Accessible.role: Accessible.Button; Accessible.name: modelData
            Text {
              id: tb; anchors.centerIn: parent; text: modelData
              font.family: lista.letra; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); font.bold: true
              color: index === 0 ? lista.sobre(fila.marca) : lista.c.texto
            }
            MouseArea {
              id: zb; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
              onClicked: barra.historial.pulsar(fila.a.id, index)
            }
          }
        }
      }
    }
  }
}

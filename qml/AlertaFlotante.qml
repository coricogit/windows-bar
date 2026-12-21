import QtQuick

// Tarjeta de alerta flotante v5.0 — Dank Material Edition:
// Píldora tonal Material 3 Expressive (24 px) bajo la Isla Dinámica sin quitar foco.
// Baldosa squircle tonal de 42×42, etiqueta de categoría, detalle de hasta 2 líneas,
// botones en píldora y barra de progreso que se pausa al pasar el ratón (WCAG 2.2.1).
Item {
  id: raiz
  property bool abierta: false
  readonly property var b: (typeof barra !== "undefined" && barra) ? barra : null
  readonly property var t: b ? b.tema : ({})
  readonly property var c: (t && t.colores) ? t.colores : ({ fondo: "#202020", texto: "#FFFFFF", tenue: "#A0A0A0",
                                                             borde: "#40FFFFFF", acento: "#4CC2FF", alerta: "#FF5A5F" })
  readonly property var m3: (t && t.m3) ? t.m3 : ({})
  readonly property var a: b ? (b.avisoReloj || ({})) : ({})
  readonly property bool pixelado: !!(t && t.pixelado)
  readonly property bool altoContraste: !!(t && t.altoContraste)
  readonly property real radio: pixelado ? 0 : 24
  readonly property string tipo: (a && a.tipo) ? a.tipo : "info"
  readonly property color marca: {
    if (altoContraste) return c.acento
    if (a && a.color) return a.color
    if (tipo === "ok") return "#3DD68C"
    if (tipo === "aviso") return "#FFB020"
    if (tipo === "error") return m3.error || c.alerta || "#FF5A5F"
    return m3.primary || c.acento_grafico || c.acento || "#4CC2FF"
  }
  readonly property string etiqueta: {
    if (a && a.app) return String(a.app).toUpperCase()
    return ({ ok: "COMPLETADO", aviso: "ATENCIÓN", error: "ALERTA", musica: "SONANDO", info: "AVISO" })[tipo] || "AVISO"
  }
  readonly property color fondo: {
    var base = m3.surface || c.fondo || "#202020"
    var k = Qt.lighter(base, 1.0)
    return Qt.rgba(k.r, k.g, k.b, altoContraste ? 1.0 : Math.max(t && t.translucida ? 0.92 : 0.98, k.a))
  }
  function velo(al) { var k = Qt.lighter(c.texto, 1.0); return Qt.rgba(k.r, k.g, k.b, al) }
  function sobre(col) { return Qt.lighter(col, 1.0).hslLightness > 0.6 ? "#000000" : "#FFFFFF" }

  width: 388
  height: Math.max(82, cuerpoCol.implicitHeight + 32)

  Accessible.role: Accessible.AlertMessage
  Accessible.name: (a.titulo || "") + (a.detalle ? ". " + a.detalle : "")

  HoverHandler {
    id: sobreCard
    onHoveredChanged: {
      if (raiz.b) raiz.b.aviso_reloj_encima(hovered)
      if (hovered) gasta.pause(); else gasta.resume()
    }
  }

  // Sombra dura 4 px en tema Píxel Studio
  Rectangle {
    visible: raiz.pixelado && !raiz.altoContraste
    x: 4; y: 4; width: parent.width - 4; height: parent.height - 4
    color: raiz.c.borde || raiz.marca
  }

  // Contenedor principal M3 Expressive
  Rectangle {
    id: caja
    anchors.fill: parent
    anchors.rightMargin: raiz.pixelado ? 4 : 0
    anchors.bottomMargin: raiz.pixelado ? 4 : 0
    radius: raiz.radio
    color: "transparent"
    border.width: raiz.pixelado ? 2 : 1
    border.color: sobreCard.hovered || raiz.tipo === "error" || raiz.tipo === "aviso"
                  ? Qt.rgba(raiz.marca.r, raiz.marca.g, raiz.marca.b, raiz.altoContraste ? 1.0 : 0.45)
                  : (raiz.m3.outline || raiz.velo(0.12))
    clip: true

    VidrioMenu { fondo: raiz.fondo; radio: raiz.radio }

    // Brillo superior tonal
    Rectangle {
      visible: !raiz.pixelado && !raiz.altoContraste
      anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: raiz.radio * 0.7; rightMargin: raiz.radio * 0.7; topMargin: 1 }
      height: 1
      color: Qt.rgba(raiz.marca.r, raiz.marca.g, raiz.marca.b, 0.5)
    }

    // Baldosa squircle tonal de icono / carátula (42×42)
    Rectangle {
      id: baldosa
      x: 16; y: 16
      width: 42; height: 42
      radius: raiz.pixelado ? 0 : 14
      color: raiz.tipo === "error" && raiz.m3.errorCont ? raiz.m3.errorCont
             : raiz.tipo === "info" && raiz.m3.primaryCont ? raiz.m3.primaryCont
             : Qt.rgba(raiz.marca.r, raiz.marca.g, raiz.marca.b, 0.20)
      border.width: raiz.pixelado ? 1 : 0
      border.color: Qt.rgba(raiz.marca.r, raiz.marca.g, raiz.marca.b, 0.22)
      Image {
        id: imgAlerta
        visible: (raiz.a.imagen || "") !== "" && status === Image.Ready
        anchors.centerIn: parent
        width: 28; height: 28
        sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
        source: raiz.a.imagen || ""
        fillMode: Image.PreserveAspectCrop
        smooth: !raiz.pixelado
      }
      Text {
        visible: !imgAlerta.visible
        anchors.centerIn: parent
        text: raiz.a.icono || "\uEA8F"
        font.family: "Segoe Fluent Icons"
        font.pixelSize: 18; font.variableAxes: ({ "opsz": 10.5 })
        color: raiz.tipo === "error" && raiz.m3.onErrorCont ? raiz.m3.onErrorCont
               : raiz.tipo === "info" && raiz.m3.onPrimaryCont ? raiz.m3.onPrimaryCont
               : raiz.marca
      }
    }

    // Columna de textos + botones de acción en píldora
    Column {
      id: cuerpoCol
      objectName: "escalon"
      x: 70; y: 14
      width: caja.width - x - 38
      spacing: 4

      // Meta: píldora semántica + "Ahora"
      Row {
        spacing: 6
        Rectangle {
          anchors.verticalCenter: parent.verticalCenter
          width: tCat.implicitWidth + 12; height: 18
          radius: raiz.pixelado ? 0 : 9
          color: Qt.rgba(raiz.marca.r, raiz.marca.g, raiz.marca.b, 0.20)
          Text {
            id: tCat
            anchors.centerIn: parent
            text: raiz.etiqueta
            color: (raiz.t && raiz.t.clara) ? Qt.darker(raiz.marca, 1.65) : raiz.marca
            font.family: raiz.t.fuente || "Segoe UI Variable"
            font.pixelSize: 9; font.variableAxes: ({ "opsz": 8 }); font.bold: true
            font.letterSpacing: 0.5
          }
        }
        Text {
          anchors.verticalCenter: parent.verticalCenter
          text: "Ahora"
          color: raiz.c.tenue
          font.family: raiz.t.fuente || "Segoe UI Variable"
          font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 })
        }
      }

      // Título
      Text {
        width: parent.width
        text: raiz.a.titulo || ""
        color: raiz.c.texto
        font.family: raiz.t.fuente || "Segoe UI Variable"
        font.pixelSize: 13; font.variableAxes: ({ "opsz": 10.5 }); font.bold: true
        elide: Text.ElideRight
      }

      // Detalle (hasta 2 líneas legibles)
      Text {
        visible: text !== ""
        width: parent.width
        text: raiz.a.detalle || ""
        color: raiz.c.tenue
        font.family: raiz.t.fuente || "Segoe UI Variable"
        font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 })
        wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
      }

      // Acciones interactivas en píldora
      Row {
        visible: (raiz.a.acciones || []).length > 0
        topPadding: 6
        spacing: 6
        Repeater {
          model: raiz.a.acciones || []
          Rectangle {
            width: tBtn.implicitWidth + 22; height: 28
            radius: raiz.pixelado ? 0 : 14
            color: index === 0 ? (zAct.containsMouse ? Qt.lighter(raiz.marca, 1.1) : raiz.marca)
                   : (zAct.containsMouse ? (raiz.m3.secondaryCont || raiz.velo(0.18)) : (raiz.m3.surfaceHigh || raiz.velo(0.10)))
            Behavior on color { ColorAnimation { duration: 140 } }
            Accessible.role: Accessible.Button; Accessible.name: modelData
            Accessible.onPressAction: if (raiz.b) raiz.b.pulsar_aviso_reloj(index)
            Text {
              id: tBtn
              anchors.centerIn: parent
              text: modelData
              color: index === 0 ? raiz.sobre(raiz.marca) : raiz.c.texto
              font.family: raiz.t.fuente || "Segoe UI Variable"
              font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); font.bold: true
            }
            MouseArea {
              id: zAct; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
              onClicked: if (raiz.b) raiz.b.pulsar_aviso_reloj(index)
            }
          }
        }
      }
    }

    // Botón circular cerrar (X)
    Rectangle {
      anchors { right: parent.right; top: parent.top; rightMargin: 10; topMargin: 10 }
      width: 26; height: 26
      radius: raiz.pixelado ? 0 : 13
      color: zCerrar.containsMouse ? (raiz.m3.surfaceHigh || raiz.velo(0.16)) : "transparent"
      Accessible.role: Accessible.Button; Accessible.name: "Cerrar alerta"
      Accessible.onPressAction: if (raiz.b) raiz.b.cerrar_aviso_reloj()
      Text {
        anchors.centerIn: parent
        text: "\uE711"
        font.family: "Segoe Fluent Icons"
        font.pixelSize: 10; font.variableAxes: ({ "opsz": 8 })
        color: zCerrar.containsMouse ? raiz.c.texto : raiz.c.tenue
      }
      MouseArea {
        id: zCerrar; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        onClicked: if (raiz.b) raiz.b.cerrar_aviso_reloj()
      }
    }

    // Barra de duración animada en el borde inferior
    Rectangle {
      id: barraProgreso
      visible: (raiz.a.dura || 0) > 0
      anchors { left: parent.left; bottom: parent.bottom; leftMargin: raiz.pixelado ? 2 : raiz.radio * 0.8; bottomMargin: 2 }
      property real parte: 1
      width: Math.max(0, (parent.width - 2 * anchors.leftMargin) * parte)
      height: 3; radius: raiz.pixelado ? 0 : 1.5
      color: raiz.marca; opacity: 0.9
      NumberAnimation on parte {
        id: gasta
        running: false
        from: 1; to: 0
        duration: Math.max(1, raiz.a.dura || 1)
      }
    }
    readonly property int avisoN: (raiz.a && raiz.a.n) ? raiz.a.n : 0
    onAvisoNChanged: {
      if ((raiz.a.dura || 0) > 0) gasta.restart()
      else gasta.stop()
    }

    // Clic en la tarjeta (abre la acción principal si es pulsable; clic central la cierra)
    MouseArea {
      z: -1
      anchors.fill: parent
      acceptedButtons: Qt.LeftButton | Qt.MiddleButton
      cursorShape: raiz.a.pulsable ? Qt.PointingHandCursor : Qt.ArrowCursor
      onClicked: function(e) {
        if (!raiz.b) return
        if (e.button === Qt.MiddleButton) raiz.b.cerrar_aviso_reloj()
        else if (raiz.a.pulsable) raiz.b.pulsar_aviso_reloj(-1)
      }
    }
  }
}

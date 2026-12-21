import QtQuick

// Centro de Alertas v5.0 — Dank Material Edition (barra/avisos.py):
// Superficie Material 3 Expressive (26 px), insignia tonal de campana, contador en píldora,
// chips de filtro expresivos (Todas / Sin ver / Importantes), botón «Leídas» y «Limpiar».
FocusScope {
  id: raiz
  readonly property var b: (typeof barra !== "undefined" && barra) ? barra : null
  readonly property var t: b ? b.tema : ({})
  readonly property var c: (t && t.colores) ? t.colores : ({ fondo: "#202020", texto: "#FFFFFF", tenue: "#A0A0A0",
                                                             borde: "#40FFFFFF", acento: "#4CC2FF", alerta: "#FF5A5F" })
  readonly property var m3: (t && t.m3) ? t.m3 : ({})
  readonly property bool pixelado: !!(t && t.pixelado)
  readonly property bool altoContraste: !!(t && t.altoContraste)
  readonly property real sombraPx: pixelado && !altoContraste ? 4 : 0
  readonly property real radio: pixelado ? 0 : 26
  function velo(a) { var k = Qt.lighter(c.texto, 1.0); return Qt.rgba(k.r, k.g, k.b, a) }
  function sobre(col) { return Qt.lighter(col, 1.0).hslLightness > 0.6 ? "#000000" : "#FFFFFF" }
  readonly property color fondo: {
    var base = m3.surface || c.fondo || "#202020"
    var k = Qt.lighter(base, 1.0)
    return Qt.rgba(k.r, k.g, k.b, altoContraste ? 1.0 : Math.max(t && t.translucida ? 0.90 : 0.97, k.a))
  }
  readonly property color acento: m3.primary || c.acento_grafico || c.acento || "#4CC2FF"

  property string filtro: "todas"     // "todas" | "sinver" | "importantes"
  readonly property var todos: b ? (b.historial.todos || []) : []
  readonly property int nSinVer: b ? (b.historial.sinVer || 0) : 0
  readonly property var filtrados: {
    if (filtro === "sinver") return todos.filter(function(x) { return !x.visto })
    if (filtro === "importantes") return todos.filter(function(x) { return x.tipo === "error" || x.tipo === "aviso" })
    return todos
  }

  width: 420 + sombraPx
  height: Math.max(216, Math.min(580, cabeza.height + filtrosRow.height + desliza.contentHeight + 56)) + sombraPx
  focus: true
  Keys.onEscapePressed: ventana.cerrar()
  Accessible.role: Accessible.Dialog
  Accessible.name: "Centro de alertas"

  // Sombra dura 4 px en Píxel Studio
  Rectangle {
    visible: raiz.sombraPx > 0
    x: raiz.sombraPx; y: raiz.sombraPx
    width: parent.width - raiz.sombraPx; height: parent.height - raiz.sombraPx
    color: raiz.c.borde || "#120D24"
  }

  Rectangle {
    id: marco
    x: 0; y: 0
    width: parent.width - raiz.sombraPx; height: parent.height - raiz.sombraPx
    radius: raiz.radio
    color: "transparent"
    border.width: raiz.pixelado ? 2 : 1
    border.color: raiz.pixelado ? (raiz.c.borde || raiz.acento) : (raiz.m3.outline || raiz.velo(0.16))
    clip: true
    VidrioMenu { fondo: raiz.fondo; radio: raiz.radio }
    Rectangle {
      visible: !raiz.pixelado && !raiz.altoContraste
      anchors { left: parent.left; right: parent.right; top: parent.top; leftMargin: raiz.radio * 0.7; rightMargin: raiz.radio * 0.7; topMargin: 1 }
      height: 1; color: raiz.m3.spec || Qt.rgba(1, 1, 1, raiz.t && raiz.t.clara ? 0.55 : 0.14)
    }
  }

  // ===== Encabezado Dank =====
  Item {
    id: cabeza
    x: 18; y: 16; width: marco.width - 36; height: 36
    Row {
      anchors.verticalCenter: parent.verticalCenter
      spacing: 10
      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 32; height: 32; radius: raiz.pixelado ? 0 : 12
        color: raiz.m3.primaryCont || Qt.rgba(raiz.acento.r, raiz.acento.g, raiz.acento.b, 0.2)
        Text {
          anchors.centerIn: parent; text: "\uEA8F"
          font.family: "Segoe Fluent Icons"; font.pixelSize: 14; font.variableAxes: ({ "opsz": 10.5 })
          color: raiz.m3.onPrimaryCont || raiz.acento
        }
      }
      Text {
        anchors.verticalCenter: parent.verticalCenter
        text: "Centro de alertas"
        color: raiz.c.texto
        font.family: raiz.t.fuente || "Segoe UI Variable"
        font.pixelSize: 15; font.variableAxes: ({ "opsz": 10.5 }); font.bold: true
      }
      Rectangle {
        visible: raiz.todos.length > 0
        anchors.verticalCenter: parent.verticalCenter
        width: tCount.implicitWidth + 12; height: 20
        radius: raiz.pixelado ? 0 : 10
        color: raiz.nSinVer > 0 ? raiz.acento : (raiz.m3.surfaceHigh || raiz.velo(0.12))
        Text {
          id: tCount
          anchors.centerIn: parent
          text: raiz.todos.length
          color: raiz.nSinVer > 0 ? (raiz.m3.onPrimary || raiz.sobre(raiz.acento)) : raiz.c.tenue
          font.family: raiz.t.fuente || "Segoe UI Variable"
          font.pixelSize: 10; font.variableAxes: ({ "opsz": 8 }); font.bold: true
        }
      }
    }

    Row {
      anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
      spacing: 6
      Rectangle {
        visible: raiz.nSinVer > 0
        width: tVisto.implicitWidth + 18; height: 28; radius: raiz.pixelado ? 0 : 14
        color: zVisto.containsMouse ? (raiz.m3.secondaryCont || raiz.velo(0.16)) : (raiz.m3.surfaceHigh || raiz.velo(0.08))
        Behavior on color { ColorAnimation { duration: 140 } }
        Accessible.role: Accessible.Button; Accessible.name: "Marcar todas como leídas"
        Text {
          id: tVisto; anchors.centerIn: parent; text: "Leídas"
          color: zVisto.containsMouse ? (raiz.m3.onSecondaryCont || raiz.c.texto) : raiz.c.texto
          font.family: raiz.t.fuente || "Segoe UI Variable"; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); font.bold: true
        }
        MouseArea { id: zVisto; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (raiz.b) raiz.b.historial.ver_todos() }
      }
      Rectangle {
        visible: raiz.todos.length > 0
        width: tq.implicitWidth + 18; height: 28; radius: raiz.pixelado ? 0 : 14
        color: zq.pressed ? raiz.velo(0.05) : zq.containsMouse ? (raiz.m3.errorCont || raiz.velo(0.16)) : (raiz.m3.surfaceHigh || raiz.velo(0.08))
        border.width: raiz.pixelado ? 1 : 0; border.color: raiz.m3.outlineSubtle || raiz.velo(0.08)
        Behavior on color { ColorAnimation { duration: 140 } }
        Accessible.role: Accessible.Button; Accessible.name: "Limpiar todas las alertas"
        Text {
          id: tq; anchors.centerIn: parent; text: "Limpiar"
          color: zq.containsMouse ? (raiz.m3.onErrorCont || raiz.c.texto) : raiz.c.texto
          font.family: raiz.t.fuente || "Segoe UI Variable"; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); font.bold: true
        }
        MouseArea { id: zq; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (raiz.b) raiz.b.historial.vaciar("") }
      }
    }
  }

  // ===== Chips de filtro M3 Expressive =====
  Row {
    id: filtrosRow
    x: 18; y: cabeza.y + cabeza.height + 10
    spacing: 6
    Repeater {
      model: [["todas", "Todas"], ["sinver", "Sin ver"], ["importantes", "Importantes"]]
      Rectangle {
        readonly property bool activo: raiz.filtro === modelData[0]
        width: tf.implicitWidth + 22; height: 28
        radius: raiz.pixelado ? 0 : (activo ? 10 : 14)
        color: activo ? (raiz.m3.primary || raiz.acento) : (zf.containsMouse ? (raiz.m3.secondaryCont || raiz.velo(0.14)) : (raiz.m3.surfaceHigh || raiz.velo(0.08)))
        Behavior on color { ColorAnimation { duration: 150 } }
        Behavior on radius { enabled: raiz.b ? raiz.b.animar : false; SpringAnimation { spring: 4.5; damping: 0.34 } }
        Accessible.role: Accessible.Button; Accessible.name: "Filtrar por " + modelData[1]
        Text {
          id: tf
          anchors.centerIn: parent
          text: modelData[1]
          color: parent.activo ? (raiz.m3.onPrimary || raiz.sobre(raiz.acento)) : raiz.c.texto
          font.family: raiz.t.fuente || "Segoe UI Variable"
          font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); font.bold: parent.activo
        }
        MouseArea { id: zf; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.filtro = modelData[0] }
      }
    }
  }

  // ===== Lista desplazable =====
  Flickable {
    id: desliza
    x: 14; y: filtrosRow.y + filtrosRow.height + 12
    width: marco.width - 28; height: marco.height - y - 14
    contentHeight: lista.height
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    ListaAvisos {
      id: lista
      width: desliza.width
      avisos: raiz.filtrados
      c: raiz.c
      m3: raiz.m3
      letra: raiz.t.fuente || "Segoe UI Variable"
      acento: raiz.acento
      r2: raiz.pixelado ? 0 : 18
    }
  }
}

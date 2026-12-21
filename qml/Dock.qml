import QtQuick
import BarraTemas

// Dock inferior flotante v3.0 (para Split Studio e Islas Duales).
// Dedicado únicamente a Inicio, tus programas (con Lupa recuperada, Prisma, progreso, marcas y pilas)
// y el Estante (solo visible cuando tiene elementos o arrastras archivos sobre el dock).
// Soporta ocultación suave tanto para «Esconderse sola» como para «Smart Dodge».
Item {
  id: root
  readonly property var b: (typeof barra !== "undefined" && barra) ? barra : null
  readonly property var t: b ? (b.temaDock || b.tema) : ({})
  readonly property var c: (t && t.colores) ? t.colores : ({ fondo: "#E6202020", fondo2: "#E6202020", isla: "#E6202020",
                                                             borde: "#40FFFFFF", texto: "#FFFFFF", tenue: "#A0A0A0",
                                                             acento: "#4CC2FF", acento2: "#4CC2FF", alerta: "#FF6B6B", encima: "#22FFFFFF" })
  readonly property real tenueAdorno: (t && t.adorno !== undefined) ? t.adorno : 1
  readonly property bool transparente: !!(t && t.opacidad === 0)
  readonly property real altoUtil: t ? (t.alto || 60) : 60
  readonly property real aire: 10 + (t ? (t.aire || 0) : 0)
  readonly property real margen: t ? (t.margen || 8) : 8
  readonly property bool muestraEstante: !!(b && b.estanteInfo && b.estanteInfo.visible) && (typeof esPrimaria === "undefined" || esPrimaria)
  readonly property real anchoEstante: muestraEstante ? 46 : 0
  readonly property real anchoTotal: centro.mio + (muestraEstante ? anchoEstante + 6 : 0)
  readonly property real inicioX: (width - anchoTotal) / 2

  // ---------- Vidrio de Windows (barra/cristal.py) y máscara clicable ----------
  readonly property var cristal: {
    if (!t || !t.cristal || escondida || fuera > 2) return []
    return [[isla.x, isla.y, isla.width, isla.height, isla.radius]]
  }
  onCristalChanged: if (b) b.cristal_movido()

  // ---------- Escondida / Smart Dodge elástico ----------
  readonly property bool escondida: typeof oculta !== "undefined" && oculta
  property real fuera: escondida ? height + 10 : 0
  Behavior on fuera {
    enabled: !!root.b && root.b.animar
    NumberAnimation {
      duration: root.escondida ? 200 : 320
      easing.type: Easing.BezierSpline
      easing.bezierCurve: root.escondida ? [0.4, 0, 1, 1, 1, 1] : [0.22, 1.18, 0.36, 1, 1, 1]
    }
  }
  property real escalaDock: escondida ? 0.93 : 1.0
  Behavior on escalaDock { enabled: !!root.b && root.b.animar; SpringAnimation { spring: 4.8; damping: 0.5; epsilon: 0.005 } }

  Rectangle {
    opacity: root.escondida ? 0.72 : 0
    Behavior on opacity { enabled: !!root.b && root.b.animar; NumberAnimation { duration: 180 } }
    visible: opacity > 0
    color: root.c.acento
    radius: 1.5
    width: Math.min(200, root.width * 0.14); height: 3
    x: (root.width - width) / 2; y: root.height - height
  }

  Item {
    id: contenido
    anchors.fill: parent
    visible: root.fuera < root.height + 6
    opacity: root.escondida ? 0.0 : 1.0
    Behavior on opacity { enabled: !!root.b && root.b.animar; NumberAnimation { duration: root.escondida ? 160 : 220 } }
    scale: root.escalaDock
    transformOrigin: Item.Bottom
    transform: Translate { y: root.fuera }

    HoverHandler { id: brilloDock }
    readonly property real cursorX: brilloDock.hovered ? brilloDock.point.position.x : -400

    // Sombra suave del dock (sin halo marcado) o dura de 4 px en Píxel
    Item {
      visible: !!(root.t && !root.t.altoContraste)
      x: isla.x; y: isla.y; width: isla.width; height: isla.height
      Repeater {
        model: (root.t && root.t.pixelado) ? [] : [[1, 0.16], [2, 0.08], [3, 0.04]]
        Rectangle {
          x: -modelData[0]; y: -modelData[0] + 1
          width: parent.width + 2 * modelData[0]; height: parent.height + 2 * modelData[0]
          radius: isla.radius + modelData[0]
          color: "transparent"
          border.width: 1.2
          border.color: Qt.rgba(0, 0, 0, modelData[1] * (root.t && root.t.clara ? 0.55 : 1))
        }
      }
      Rectangle { visible: !!(root.t && root.t.pixelado); x: parent.width; y: 4; width: 4; height: parent.height; color: root.c.borde }
      Rectangle { visible: !!(root.t && root.t.pixelado); x: 4; y: parent.height; width: parent.width; height: 4; color: root.c.borde }
    }

    // Cuerpo del dock (`islaDock` para alinear buscador, menús y máscara de clics)
    Rectangle {
      id: isla
      objectName: "islaDock"
      readonly property var m3: (root.t && root.t.m3) ? root.t.m3 : ({})
      x: Math.max(root.margen, root.inicioX - root.aire)
      y: root.height - height - root.margen
      width: Math.min(root.width - 2 * root.margen, root.anchoTotal + 2 * root.aire)
      height: root.altoUtil
      onXChanged: if (root.b) root.b.cristal_movido()
      onWidthChanged: if (root.b) root.b.cristal_movido()
      radius: root.t ? Math.min(root.t.radio || 0, height / 2) : 24
      color: (root.t && root.t.acrilico) ? "transparent"
             : root.transparente ? (root.t && root.t.clara ? Qt.rgba(1, 1, 1, 0.28) : Qt.rgba(0.05, 0.06, 0.09, 0.32)) : root.c.isla
      border.width: root.t ? (root.t.pixelado ? Math.max(2, root.t.borde || 2) : 1) : 1
      border.color: (root.t && (root.t.pixelado || root.t.altoContraste)) ? root.c.borde
                    : root.transparente ? Qt.rgba(1, 1, 1, root.t && root.t.clara ? 0.22 : 0.11)
                    : (isla.m3.outline || root.c.borde)
      Behavior on color { ColorAnimation { duration: 300 } }

      // Arrastrar archivos sobre el dock: van al Estante (solo dentro de la píldora)
      DropArea {
        anchors.fill: parent
        enabled: !!(root.b && root.b.estanteInfo && root.b.estanteInfo.activo)
        keys: ["text/uri-list", "text/plain"]
        onEntered: function(d) { d.acceptProposedAction(); if (root.b) root.b.arrastre_archivos(true) }
        onExited: if (root.b) root.b.arrastre_archivos(false)
        onDropped: function(d) {
          d.acceptProposedAction()
          if (root.b) root.b.soltar_en_estante(d.hasUrls ? d.urls : [], d.hasText ? d.text : "")
        }
      }

      // Clic derecho en el borde de la píldora: Ajustes
      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        onClicked: if (root.b) root.b.menu()
      }

      Acrilico {
        visible: !!(root.t && root.t.acrilico)
        anchors { fill: parent; margins: parent.border.width }
        tinte: root.c.isla
        fuerza: root.t ? (root.t.acrilicoFuerza || 0) : 0
        radios: [isla.radius, isla.radius, isla.radius, isla.radius]
      }
      Rectangle {
        visible: !!(root.t && !root.t.pixelado && !root.t.altoContraste)
        z: 2
        x: isla.radius; width: Math.max(0, isla.width - 2 * isla.radius)
        y: parent.border.width; height: 1
        color: isla.m3.spec || Qt.rgba(1, 1, 1, root.t && root.t.clara ? 0.32 : 0.08)
      }
      // Reflejo especular Liquid Glass que sigue suavemente el cursor por el dock
      Item {
        visible: !!(root.t && !root.t.pixelado && !root.t.altoContraste)
        anchors { fill: parent; margins: parent.border.width }
        clip: true
        z: 1
        Rectangle {
          y: 0; height: parent.height; width: 160
          x: Math.max(-80, Math.min(parent.width - 80, (contenido.cursorX - isla.x) - width / 2))
          opacity: brilloDock.hovered ? (root.t && root.t.clara ? 0.25 : 0.12) : 0
          Behavior on x { enabled: !!root.b && root.b.animar; NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
          Behavior on opacity { enabled: !!root.b && root.b.animar; NumberAnimation { duration: 200 } }
          gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.5; color: "#FFFFFF" }
            GradientStop { position: 1.0; color: "transparent" }
          }
        }
      }
      Rectangle {
        visible: !!(root.t && root.t.fondoUrl && root.t.fondoUrl !== "" && root.t.dentro && !root.t.acrilico && !root.transparente)
        anchors { fill: parent; margins: parent.border.width }
        radius: Math.max(0, isla.radius - parent.border.width)
        gradient: Gradient {
          GradientStop { position: 0; color: root.c.fondo2 }
          GradientStop { position: 1; color: root.c.fondo }
        }
      }
      Loader {
        anchors { fill: parent; margins: parent.border.width }
        active: !!(root.t && root.t.dentro && root.t.fondoUrl && root.t.fondoUrl !== "")
        source: active ? root.t.fondoUrl : ""
        opacity: root.tenueAdorno
        onLoaded: {
          item.radio = Qt.binding(function() { return Math.max(0, isla.radius - isla.border.width) })
          item.desde = 0
          item.total = 0
          if (item.sinAstro !== undefined) item.sinAstro = true
        }
      }
    }

    // Inicio + Programas
    Zona {
      id: centro
      tema: root.t
      alto: root.altoUtil
      limite: Math.max(120, root.width - 2 * (root.aire + root.margen) - root.anchoEstante - 60)
      hueco: 100000
      total: root.width
      grupos: root.t && root.t.modulos ? (root.t.modulos.centro || []) : []
      x: root.inicioX
      y: isla.y + (isla.height - height) / 2
    }

    // Estante (solo cuando hay elementos guardados o arrastras archivos)
    Item {
      id: estanteDock
      visible: root.muestraEstante
      x: centro.x + centro.mio + 6
      y: isla.y + (isla.height - height) / 2
      width: root.anchoEstante; height: root.altoUtil
      readonly property var e: root.b ? root.b.estanteInfo : ({})

      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: 0; width: 1; height: 22
        color: root.c.texto; opacity: 0.16
      }
      Rectangle {
        anchors.centerIn: parent; anchors.horizontalCenterOffset: 4; anchors.verticalCenterOffset: -2
        width: 38; height: 38
        radius: root.t && root.t.pixelado ? 0 : 14
        readonly property var m3: (root.t && root.t.m3) ? root.t.m3 : ({})
        color: sueltaDock.containsDrag ? (m3.primaryCont || Qt.rgba(1, 1, 1, 0.22))
               : zEst.containsMouse || estanteDock.e.abierto ? (m3.secondaryCont || root.c.encima) : "transparent"
        border.width: sueltaDock.containsDrag || ((estanteDock.e.n || 0) === 0) ? 1 : 0
        border.color: m3.primary || root.c.acento
        Behavior on color { ColorAnimation { duration: 150 } }
        Texto {
          anchors.centerIn: parent
          font.family: "Segoe Fluent Icons"
          font.pixelSize: 15; _opsz: 10.5; font.bold: false
          color: (zEst.containsMouse || estanteDock.e.abierto) && parent.m3.onSecondaryCont ? parent.m3.onSecondaryCont : root.c.texto
          text: "\uE7B8"
        }
        Rectangle {
          visible: (estanteDock.e.n || 0) > 0
          anchors { right: parent.right; top: parent.top; rightMargin: -2; topMargin: -2 }
          width: Math.max(14, nEst.implicitWidth + 6); height: 14
          radius: root.t && root.t.pixelado ? 0 : 7
          color: root.c.acento_grafico || root.c.acento
          Texto {
            id: nEst
            anchors.centerIn: parent
            text: estanteDock.e.n || 0
            font.pixelSize: 9; _opsz: 8; font.bold: true
            color: Qt.lighter(parent.color, 1.0).hslLightness > 0.6 ? "#000000" : "#FFFFFF"
          }
        }
      }
      Aviso { texto: (estanteDock.e.n ? "Estante: " + estanteDock.e.n + " cosas" : "Suelta aquí para dejarlo en el estante") + " · Clic: abrir"; fuente: zEst }
      DropArea {
        id: sueltaDock
        anchors.fill: parent
        keys: ["text/uri-list", "text/plain"]
        onEntered: function(d) { d.acceptProposedAction(); if (root.b) root.b.arrastre_archivos(true) }
        onDropped: function(d) {
          d.acceptProposedAction()
          if (root.b) root.b.soltar_en_estante(d.hasUrls ? d.urls : [], d.hasText ? d.text : "")
        }
      }
      MouseArea {
        id: zEst
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: { if (root.b) { var p = estanteDock.mapToGlobal(width / 2, height / 2); root.b.abrir_estante(p.x, p.y) } }
      }
    }
  }
}

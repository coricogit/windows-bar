import QtQuick
import BarraTemas

// Barra Superior v5.0 — Dank Material Edition:
// Soporta los 3 estilos de DankMaterialShell:
//  - `islasSuperior` («Píldoras DMS»): 3 cápsulas flotantes independientes con acrílico real y paletas M3.
//  - `frameSuperior` («Frame Conectado DMS»): una barra cápsula flotante unificada con margen de 6 px.
//  - Continua («Barra Continua»): barra superior completa de borde a borde con reflejo especular.
Item {
  id: root
  readonly property var b: (typeof barra !== "undefined" && barra) ? barra : null
  readonly property var t: b ? (b.temaSuperior || b.tema) : ({})
  readonly property var c: (t && t.colores) ? t.colores : ({ fondo: "#E6161926", fondo2: "#E61F2438", isla: "#E6161926",
                                                             borde: "#407AA2F7", texto: "#DCE4FF", tenue: "#9CA8D6",
                                                             acento: "#7AA2F7", acento2: "#BB9AF7", alerta: "#F7768E", encima: "#22FFFFFF" })
  readonly property var m3: (t && t.m3) ? t.m3 : ({ surface: "#161926", surfaceMed: "#232840", primary: "#7AA2F7",
                                                    outline: "#407AA2F7", spec: "#24FFFFFF" })
  readonly property real tenueAdorno: (t && t.adorno !== undefined) ? t.adorno : 1
  readonly property bool islas: !!(t && t.islasSuperior)
  readonly property bool frame: !!(t && t.frameSuperior)
  readonly property bool pixelado: !!(t && t.pixelado)
  readonly property bool transparente: !!(t && t.opacidad === 0)
  readonly property real altoUtil: (t ? t.alto : 42) - 2 * (islas ? 0 : (t ? t.borde : 1))
  readonly property real margen: t ? (t.margen || 0) : 0
  readonly property real relleno: t ? (t.relleno || 14) : 14
  readonly property real aireIsla: 10
  readonly property real radioIsla: pixelado ? 0 : (t ? Math.min(t.radio || 21, (t.alto || 42) / 2) : 21)

  function visibles(grupos) {
    if (!grupos) return []
    var out = []
    for (var i = 0; i < grupos.length; i++) {
      var g = []
      for (var j = 0; j < grupos[i].length; j++) {
        var m = grupos[i][j]
        if (m === "widgets" && b && !b.widgets) continue
        if (typeof esPrimaria !== "undefined" && !esPrimaria && m === "bandeja") continue
        g.push(m)
      }
      if (g.length) out.push(g)
    }
    return out
  }

  // ---------- Vidrio de Windows (barra/cristal.py) ----------
  readonly property var cristal: {
    if (!t || !t.cristal || escondida || fuera > 2) return []
    if (!islas) return [[cuerpo.x, cuerpo.y, cuerpo.width, cuerpo.height, cuerpo.radius]]
    var r = []
    if (izquierda.mio > 0) r.push([izquierda.x - aireIsla, cuerpo.y, izquierda.mio + 2 * aireIsla, cuerpo.height, radioIsla])
    if (islaCentro.width > 1) r.push([islaCentro.x, cuerpo.y + (cuerpo.height - islaCentro.height) / 2, islaCentro.width, islaCentro.height, pixelado ? 0 : islaCentro.height / 2])
    if (derecha.mio > 0) r.push([derecha.x - aireIsla, cuerpo.y, derecha.mio + 2 * aireIsla, cuerpo.height, radioIsla])
    return r
  }
  onCristalChanged: if (b) b.cristal_movido()

  // ---------- Escondida ----------
  readonly property bool escondida: typeof oculta !== "undefined" && oculta
  property real fuera: escondida ? height + 6 : 0
  Behavior on fuera { enabled: !!root.b && root.b.animar; NumberAnimation { duration: 210; easing.type: Easing.OutCubic } }

  Rectangle {
    opacity: root.escondida ? 0.8 : 0
    Behavior on opacity { NumberAnimation { duration: 180 } }
    visible: opacity > 0
    color: root.m3.primary
    radius: root.pixelado ? 0 : 2
    width: Math.min(200, root.width * 0.16); height: 3
    x: (root.width - width) / 2; y: 0
  }

  Item {
    id: contenido
    anchors.fill: parent
    visible: root.fuera < root.height + 4
    transform: Translate { y: -root.fuera }

    HoverHandler { id: brilloCursor }
    readonly property real cursorX: brilloCursor.hovered ? brilloCursor.point.position.x : -400

    // Sombra dura 4 px en Píxel Studio para modo Frame Conectado
    Rectangle {
      visible: root.frame && root.pixelado && !(root.t && root.t.altoContraste)
      x: cuerpo.x + 4; y: cuerpo.y + 4; width: cuerpo.width; height: cuerpo.height
      color: root.c.borde
    }

    // Fondo continuo o Frame Conectado DMS
    Rectangle {
      id: cuerpo
      x: root.frame ? root.margen + 4 : root.margen
      y: root.margen
      width: root.width - 2 * x
      height: root.t ? (root.t.alto || 42) : 42
      radius: root.islas || root.frame ? root.radioIsla : 0
      clip: !root.islas
      border.width: root.frame ? (root.pixelado ? 2 : 1) : 0
      border.color: root.transparente ? Qt.rgba(1, 1, 1, root.t && root.t.clara ? 0.32 : 0.18) : root.m3.outline
      gradient: Gradient {
        GradientStop { position: 0; color: root.islas || (root.t && root.t.acrilico) ? "transparent"
                                           : root.transparente ? (root.t && root.t.clara ? Qt.rgba(1, 1, 1, 0.36) : Qt.rgba(0.05, 0.06, 0.09, 0.38)) : root.c.fondo2 }
        GradientStop { position: 1; color: root.islas || (root.t && root.t.acrilico) ? "transparent"
                                           : root.transparente ? (root.t && root.t.clara ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(0.05, 0.06, 0.09, 0.16)) : root.c.fondo }
      }
      Acrilico {
        visible: !!(root.t && root.t.acrilico) && !root.islas
        anchors { fill: parent; margins: parent.border.width }
        tinte: root.c.fondo
        fuerza: root.t ? (root.t.acrilicoFuerza || 0) : 0
        radios: root.frame ? [cuerpo.radius, cuerpo.radius, cuerpo.radius, cuerpo.radius] : [0, 0, 0, 0]
      }
      Loader {
        anchors { fill: parent; margins: parent.border.width }
        active: !root.islas && !root.transparente && !!(root.t && root.t.fondoUrl && root.t.fondoUrl !== "")
        source: active ? root.t.fondoUrl : ""
        opacity: root.tenueAdorno * 0.45
        onLoaded: {
          item.radio = root.frame ? Math.max(0, cuerpo.radius - cuerpo.border.width) : 0
          if (item.sinAstro !== undefined) item.sinAstro = true
        }
      }
      // Reflejo especular sutil que sigue al cursor
      Rectangle {
        visible: !root.islas && !root.pixelado && !(root.t && root.t.altoContraste)
        y: 0; height: parent.height; width: 240
        x: Math.max(-120, Math.min(parent.width - 120, contenido.cursorX - width / 2))
        opacity: brilloCursor.hovered ? (root.t && root.t.clara ? 0.24 : 0.10) : 0
        Behavior on x { enabled: !!root.b && root.b.animar; NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
        Behavior on opacity { enabled: !!root.b && root.b.animar; NumberAnimation { duration: 220 } }
        gradient: Gradient {
          orientation: Gradient.Horizontal
          GradientStop { position: 0.0; color: "transparent" }
          GradientStop { position: 0.5; color: "#FFFFFF" }
          GradientStop { position: 1.0; color: "transparent" }
        }
      }
      // Filo especular superior 1 px
      Rectangle {
        visible: !root.islas && !root.pixelado && !(root.t && root.t.altoContraste)
        x: cuerpo.radius; width: Math.max(0, parent.width - 2 * cuerpo.radius)
        y: parent.border.width; height: 1
        color: root.m3.spec
      }
      // Línea inferior sutil en modo Barra Continua
      Rectangle {
        visible: !root.islas && !root.frame
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: root.pixelado ? 2 : 1
        color: root.transparente ? Qt.rgba(1, 1, 1, root.t && root.t.clara ? 0.16 : 0.08) : (root.m3.outlineSubtle || root.m3.outline)
      }
    }

    // Píldoras flotantes DMS (izquierda y derecha; el centro lo dibuja IslaDinamica)
    PiezaDock {
      visible: root.islas && izquierda.mio > 0
      x: izquierda.x - root.aireIsla; y: cuerpo.y
      width: izquierda.mio + 2 * root.aireIsla; height: cuerpo.height
      t: root.t; radio: root.radioIsla; alzada: false; conAstro: false
    }
    PiezaDock {
      visible: root.islas && derecha.mio > 0
      x: derecha.x - root.aireIsla; y: cuerpo.y
      width: derecha.mio + 2 * root.aireIsla; height: cuerpo.height
      t: root.t; radio: root.radioIsla; alzada: false; conAstro: true
    }

    // Clic derecho en huecos vacíos: Ajustes DMS
    MouseArea {
      anchors.fill: parent
      acceptedButtons: Qt.RightButton
      onClicked: if (root.b) root.b.menu()
    }

    // Zona Izquierda: Launcher + Escritorios elásticos + CPU/RAM/GPU + Clima
    Zona {
      id: izquierda
      tema: root.t
      alto: root.altoUtil
      limite: Math.max(140, (root.width - islaCentro.width) / 2 - 36)
      hueco: Math.max(140, (root.width - islaCentro.width) / 2 - 36)
      total: root.width
      grupos: root.visibles(root.t && root.t.modulos ? root.t.modulos.izquierda : [])
      x: root.islas ? root.margen + root.aireIsla + 8 : cuerpo.x + root.relleno
      y: cuerpo.y + (cuerpo.height - height) / 2
    }

    // Centro: Píldora Dinámica Dank (Cava + Música/Actividad + Reloj + Fecha -> DankDash)
    IslaDinamica {
      id: islaCentro
      tema: root.t
      altoMaximo: root.islas ? cuerpo.height : Math.max(30, cuerpo.height - 6)
      anchors.horizontalCenter: parent.horizontalCenter
      y: cuerpo.y + (cuerpo.height - height) / 2
      z: 5
    }

    // Zona Derecha: Bandeja + Control + Modos/Turbo + Campana Alertas + Ajustes
    Zona {
      id: derecha
      tema: root.t
      alto: root.altoUtil
      limite: Math.max(160, (root.width - islaCentro.width) / 2 - 36)
      hueco: Math.max(160, (root.width - islaCentro.width) / 2 - 36)
      total: root.width
      grupos: root.visibles(root.t && root.t.modulos ? root.t.modulos.derecha : [])
      x: (root.islas ? root.width - root.margen - root.aireIsla - 8 : cuerpo.x + cuerpo.width - root.relleno) - width
      y: cuerpo.y + (cuerpo.height - height) / 2
    }
  }
}

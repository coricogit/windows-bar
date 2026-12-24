import QtQuick
import BarraTemas

// Barra Superior v5.0 — Dank Material Edition:
// Soporta los 3 estilos de DankMaterialShell:
//  - `islasSuperior` («Píldoras DMS»): 3 cápsulas flotantes independientes con acrílico real y paletas M3.
//  - `frameSuperior` («Frame Conectado DMS»): una barra cápsula flotante unificada con margen de 6 px.
//  - Continua («Barra Continua»): barra superior completa de borde a borde.
Item {
  id: root
  readonly property var b: (typeof barra !== "undefined" && barra) ? barra : null
  readonly property var t: b ? (b.temaSuperior || b.tema) : ({})
  readonly property real esc: b && b.escala ? b.escala : 1
  readonly property real ancho: width / esc
  readonly property var c: (t && t.colores) ? t.colores : ({ fondo: "#E6161926", fondo2: "#E61F2438", isla: "#E6161926",
                                                             borde: "#407AA2F7", texto: "#DCE4FF", tenue: "#9CA8D6",
                                                             acento: "#7AA2F7", acento2: "#BB9AF7", alerta: "#F7768E", encima: "#22FFFFFF" })
  readonly property var m3: (t && t.m3) ? t.m3 : ({ surface: "#161926", surfaceMed: "#232840", primary: "#7AA2F7",
                                                    outline: "#407AA2F7", spec: "#24FFFFFF" })
  readonly property real tenueAdorno: (t && t.adorno !== undefined) ? t.adorno : 1
  readonly property bool islas: !!(t && t.islasSuperior)
  readonly property bool frame: !!(t && t.frameSuperior)
  readonly property bool continua: !islas && !frame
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
  readonly property var cristal: piezasCristal.map(function(p) { return p.map(function(n) { return n * root.esc }) })
  readonly property var piezasCristal: {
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
    // El «Tamaño del texto» de Windows agranda la barra entera: lo menos importante se esconde solo (Zona.qml).
    width: root.ancho; height: root.height / root.esc
    scale: root.esc; transformOrigin: Item.TopLeft
    visible: root.fuera < root.height + 4
    transform: Translate { y: -root.fuera }

    // Frame Conectado: el mismo fondo que las píldoras y el dock (sombra, degradado y paisaje recortado a las
    // puntas), en una sola pieza. Con un fondo propio, al cambiar de estilo el paisaje se salía por las esquinas.
    PiezaDock {
      visible: root.frame
      x: cuerpo.x; y: cuerpo.y; width: cuerpo.width; height: cuerpo.height
      t: root.t; radio: root.radioIsla; alzada: false; conAstro: false
    }

    // Barra Continua: su fondo. En los otros dos estilos solo da la medida (lo pintan las PiezaDock).
    Rectangle {
      id: cuerpo
      x: root.margen
      y: root.margen
      width: root.ancho - 2 * x
      height: root.t ? (root.t.alto || 42) : 42
      radius: root.islas || root.frame ? root.radioIsla : 0
      clip: root.continua
      border.width: 0
      gradient: Gradient {
        GradientStop { position: 0; color: !root.continua || (root.t && root.t.acrilico) ? "transparent"
                                           : root.transparente ? root.t.velo || (root.t && root.t.clara ? Qt.rgba(1, 1, 1, 0.36) : Qt.rgba(0.05, 0.06, 0.09, 0.38)) : root.c.fondo2 }
        GradientStop { position: 1; color: !root.continua || (root.t && root.t.acrilico) ? "transparent"
                                           : root.transparente ? root.t.velo || (root.t && root.t.clara ? Qt.rgba(1, 1, 1, 0.18) : Qt.rgba(0.05, 0.06, 0.09, 0.16)) : root.c.fondo }
      }
      Acrilico {
        visible: !!(root.t && root.t.acrilico) && root.continua
        anchors { fill: parent; margins: parent.border.width }
        tinte: root.c.fondo
        fuerza: root.t ? (root.t.acrilicoFuerza || 0) : 0
        radios: [0, 0, 0, 0]
      }
      Loader {
        anchors { fill: parent; margins: parent.border.width }
        active: root.continua && !root.transparente && !!(root.t && root.t.fondoUrl && root.t.fondoUrl !== "")
        source: active ? root.t.fondoUrl : ""
        opacity: root.tenueAdorno * 0.7
        onLoaded: {
          item.radio = 0
          if (item.sinAstro !== undefined) item.sinAstro = true
        }
      }
      // Línea inferior sutil en modo Barra Continua
      Rectangle {
        visible: root.continua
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
      t: root.t; radio: root.radioIsla; alzada: false; conAstro: false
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
      limite: Math.max(140, (root.ancho - islaCentro.width) / 2 - 36)
      hueco: Math.max(140, (root.ancho - islaCentro.width) / 2 - 36)
      total: root.ancho
      grupos: root.visibles(root.t && root.t.modulos ? root.t.modulos.izquierda : [])
      x: root.islas ? root.margen + root.aireIsla + 8 : cuerpo.x + root.relleno
      y: cuerpo.y + (cuerpo.height - height) / 2
    }

    // Centro: Píldora Dinámica Dank (Cava + Música/Actividad + Reloj + Fecha -> DankDash)
    IslaDinamica {
      id: islaCentro
      tema: root.t
      apretado: root.ancho < 1000
      altoMaximo: root.islas ? cuerpo.height : Math.max(30, cuerpo.height - 6)
      x: Math.round((parent.width - width) / 2)
      y: cuerpo.y + (cuerpo.height - height) / 2
      z: 5
    }

    // Zona Derecha: Bandeja + Control + Modos/Turbo + Campana Alertas + Ajustes
    Zona {
      id: derecha
      tema: root.t
      alto: root.altoUtil
      limite: Math.max(160, (root.ancho - islaCentro.width) / 2 - 36)
      hueco: Math.max(160, (root.ancho - islaCentro.width) / 2 - 36)
      total: root.ancho
      grupos: root.visibles(root.t && root.t.modulos ? root.t.modulos.derecha : [])
      x: (root.islas ? root.ancho - root.margen - root.aireIsla - 8 : cuerpo.x + cuerpo.width - root.relleno) - width
      y: cuerpo.y + (cuerpo.height - height) / 2
    }
  }
}

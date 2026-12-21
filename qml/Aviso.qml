import QtQuick
import QtQuick.Controls

// Tooltip v3.1: detecta automáticamente si pertenece a la barra superior o al dock inferior
// para abrir siempre hacia dentro de la pantalla sin recortarse. Respeta WCAG 1.4.13 y tema Píxel.
Item {
  id: aviso
  property string texto: ""
  property var fuente
  property string ladoForzado: ""
  readonly property var b: (typeof barra !== "undefined" && barra) ? barra : null
  readonly property var t: b ? b.tema : ({})
  readonly property var c: (t && t.colores) ? t.colores : ({ fondo: "#202020", texto: "#FFFFFF", borde: "#40FFFFFF", acento: "#4CC2FF" })
  readonly property string lado: {
    if (ladoForzado !== "") return ladoForzado
    var w = aviso.Window.window
    if (w && w.title === "Windows Bar Superior") return "arriba"
    if (w && w.title === "Windows Bar Dock") return "abajo"
    return (t && t.lado) ? t.lado : "abajo"
  }
  anchors.fill: parent
  ToolTip {
    id: globo
    popupType: Popup.Window
    parent: aviso
    x: aviso.lado === "izquierda" ? aviso.width + 8 : aviso.lado === "derecha" ? -width - 8 : (aviso.width - width) / 2
    y: aviso.lado === "arriba" ? aviso.height + 8 : aviso.lado === "abajo" ? -height - 8 : (aviso.height - height) / 2
    delay: 420
    topPadding: 6; bottomPadding: 6; leftPadding: 11; rightPadding: 11
    // WCAG 1.4.13: se puede pasar el ratón al globo sin que se vaya (y cruzar el hueco),
    // se queda mientras no te vayas y se cierra con Esc sin mover el ratón.
    property bool cerrado: false
    readonly property bool encima: (aviso.fuente && aviso.fuente.containsMouse) || sobreGlobo.hovered || cruzando.running
    visible: aviso.texto !== "" && encima && !(aviso.fuente && aviso.fuente.pressed) && !cerrado
    Connections {
      target: aviso.fuente || null
      function onContainsMouseChanged() {
        if (aviso.fuente && aviso.fuente.containsMouse) globo.cerrado = false
        else cruzando.restart()
      }
    }
    Timer { id: cruzando; interval: 350 }
    Timer {          // Esc: se mira la tecla mientras hay globo, sin gancho de teclado
      interval: 120; repeat: true; running: globo.visible && !!aviso.b
      onRunningChanged: if (running && aviso.b) aviso.b.tecla_esc()
      onTriggered: if (aviso.b && aviso.b.tecla_esc()) globo.cerrado = true
    }
    contentItem: Text {
      text: aviso.texto
      color: aviso.c.texto
      font.family: (aviso.t && aviso.t.fuente) ? aviso.t.fuente : "Segoe UI Variable"
      readonly property int tam: Math.round(12 * ((aviso.b && aviso.b.escala) ? aviso.b.escala : 1))
      font.pixelSize: tam; font.variableAxes: ({ "opsz": tam >= 20 ? 36 : tam > 12 ? 10.5 : 8 })
      textFormat: Text.PlainText
      HoverHandler { id: sobreGlobo }
    }
    background: Rectangle {
      readonly property var m3: (aviso.t && aviso.t.m3) ? aviso.t.m3 : ({})
      readonly property color fondo: m3.surface || aviso.c.fondo
      color: Qt.rgba(fondo.r, fondo.g, fondo.b, 0.96)
      border.width: (aviso.t && aviso.t.pixelado) ? 2 : 1
      border.color: (aviso.t && aviso.t.altoContraste) ? aviso.c.texto
                    : (aviso.t && aviso.t.pixelado) ? (aviso.c.borde || aviso.c.acento)
                    : (m3.outline || Qt.rgba(1, 1, 1, 0.12))
      radius: (aviso.t && aviso.t.pixelado) ? 0 : 10
    }
  }
}

import QtQuick
import "Tono.js" as Tono

// Iconos ocultos de la bandeja v4.0 Fluent Studio (barra/bandeja.py):
// Cuadrícula limpia de 4 columnas con chincheta al pasar el ratón, navegación segura por teclado
// y coherencia total con los 7 temas (incluye sombra dura 4 px y borde 2 px en Píxel Studio).
FocusScope {
  id: raiz
  readonly property var b: (typeof barra !== "undefined" && barra) ? barra : null
  readonly property var t: b ? b.tema : ({})
  readonly property var c: (t && t.colores) ? t.colores : ({ fondo: "#202020", texto: "#FFFFFF", tenue: "#A0A0A0",
                                                             borde: "#40FFFFFF", acento: "#4CC2FF" })
  readonly property var iconos: b ? (b.bandejaOculta || []) : []
  readonly property bool pixelado: !!(t && t.pixelado)
  readonly property bool altoContraste: !!(t && t.altoContraste)
  readonly property real sombraPx: pixelado && !altoContraste && !(t && t.omarchy) ? 4 : 0
  readonly property real radio: pixelado ? 0 : 12
  readonly property real r2: pixelado ? 0 : 8
  function pil(h) { return r2 }
  function velo(a) { var k = Qt.lighter(c.texto, 1.0); return Qt.rgba(k.r, k.g, k.b, a) }
  readonly property color fondo: {
    var k = Qt.lighter(c.fondo || "#202020", 1.0)
    return Qt.rgba(k.r, k.g, k.b, Math.max(t && t.translucida ? 0.90 : 0.97, k.a))
  }
  readonly property color acento: c.acento_grafico || c.acento || "#4CC2FF"
  readonly property int columnas: Math.max(1, Math.min(4, iconos.length))
  readonly property int celda: 42
  property int elegido: -1
  property bool abierta: false
  onAbiertaChanged: if (abierta) elegido = -1
  onIconosChanged: if (elegido >= iconos.length) elegido = iconos.length - 1
  readonly property bool valido: elegido >= 0 && elegido < iconos.length
  readonly property string tipEncima: valido ? iconos[elegido].tip : ""
  width: (iconos.length === 0 ? pie.implicitWidth + 32 : rejilla.width + 18) + sombraPx
  height: (iconos.length === 0 ? 48 : rejilla.height + 18) + sombraPx
  focus: true
  Keys.onEscapePressed: ventana.cerrar()
  Keys.onRightPressed: if (iconos.length > 0) elegido = Math.min(iconos.length - 1, elegido + 1)
  Keys.onLeftPressed: if (iconos.length > 0) elegido = Math.max(0, elegido <= 0 ? 0 : elegido - 1)
  Keys.onDownPressed: if (iconos.length > 0) elegido = Math.min(iconos.length - 1, elegido < 0 ? 0 : elegido + columnas)
  Keys.onUpPressed: if (iconos.length > 0) elegido = Math.max(0, elegido < 0 ? 0 : elegido - columnas)
  Keys.onReturnPressed: if (valido && b) b.pulsar_bandeja_arriba(iconos[elegido].key, "izquierdo")
  Keys.onMenuPressed: if (valido && b) b.pulsar_bandeja_arriba(iconos[elegido].key, "derecho")
  Keys.onDeletePressed: if (valido && b) b.pulsar_bandeja_arriba(iconos[elegido].key, "central")
  Accessible.role: Accessible.Dialog
  Accessible.name: "Iconos ocultos de la bandeja"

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
    border.color: raiz.c.borde && Qt.lighter(raiz.c.borde, 1.0).a > 0.06 ? raiz.c.borde : raiz.velo(0.16)
    VidrioMenu { fondo: raiz.fondo; radio: raiz.radio }
    Rectangle {
      visible: !raiz.pixelado && !raiz.altoContraste
      x: raiz.radio; width: Math.max(0, parent.width - 2 * raiz.radio); y: 1; height: 1
      color: Qt.rgba(1, 1, 1, raiz.t && raiz.t.clara ? 0.55 : 0.14)
    }
  }

  Grid {
    id: rejilla
    x: 9; y: 9
    columns: raiz.columnas
    spacing: 2
    Repeater {
      model: raiz.iconos
      Rectangle {
        id: celda
        readonly property bool encima: index === raiz.elegido
        width: raiz.celda; height: raiz.celda
        radius: raiz.pil(height)
        color: encima ? raiz.velo(0.11) : "transparent"
        border.width: encima && raiz.activeFocus ? 1 : 0
        border.color: raiz.acento
        Behavior on color { ColorAnimation { duration: 100 } }
        Accessible.role: Accessible.Button
        Accessible.name: modelData.tip
        Accessible.onPressAction: if (raiz.b) raiz.b.pulsar_bandeja_arriba(modelData.key, "izquierdo")
        Image {
          id: imgOculto
          anchors.centerIn: parent
          readonly property bool programa: (modelData.programa || "") !== ""
          readonly property real dpr: Screen.devicePixelRatio || 1
          readonly property real lado: programa ? 20 : implicitWidth > 0 ? Math.min(20, implicitWidth / dpr) : 16
          width: lado; height: lado
          sourceSize: programa ? Qt.size(Math.round(20 * dpr), Math.round(20 * dpr)) : undefined
          source: programa ? modelData.programa + (raiz.t.estiloBandeja || "") : modelData.icono === "" ? "" : modelData.icono + (raiz.t.estiloBandeja || "")
          smooth: !raiz.pixelado || !!raiz.t.omarchy; mipmap: !raiz.pixelado || !!raiz.t.omarchy
          cache: false
          scale: celda.encima ? 1.08 : 1
          Behavior on scale { enabled: !!raiz.b && raiz.b.animar; NumberAnimation { duration: 100 } }
        }
        MouseArea {
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
          onEntered: raiz.elegido = index
          onClicked: function(m) {
            if (!raiz.b) return
            raiz.b.pulsar_bandeja_arriba(modelData.key, m.button === Qt.RightButton ? "derecho"
                                                        : m.button === Qt.MiddleButton ? "central" : "izquierdo")
          }
        }
        Rectangle {
          visible: celda.encima
          anchors { right: parent.right; top: parent.top; margins: 2 }
          width: 16; height: 16; radius: raiz.pixelado ? 0 : 8
          color: zch.containsMouse ? raiz.acento : raiz.velo(0.22)
          Accessible.role: Accessible.Button; Accessible.name: "Dejar " + modelData.tip + " a la vista"
          Text {
            anchors.centerIn: parent; text: "\uE718"; font.family: "Segoe Fluent Icons"; font.pixelSize: 9; font.variableAxes: ({ "opsz": 8 })
            color: zch.containsMouse ? (Tono.sobre(raiz.acento)) : raiz.c.texto
          }
          MouseArea {
            id: zch; anchors.fill: parent; anchors.margins: -2; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: if (raiz.b) raiz.b.pulsar_bandeja_arriba(modelData.key, "central")
          }
        }
      }
    }
  }
  Text {
    id: pie
    visible: raiz.iconos.length === 0
    x: (marco.width - width) / 2; y: (marco.height - height) / 2
    text: "No hay iconos ocultos."
    color: raiz.c.tenue
    font.family: (raiz.t && raiz.t.fuente) ? raiz.t.fuente : "Segoe UI Variable"
    font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 })
  }
}

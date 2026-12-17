import QtQuick

// Los iconos ocultos de la bandeja, en una ventanita que sale hacia arriba al pulsar la flecha «˄»,
// como en Windows 11, pero con la forma, los colores y la opacidad del tema.
// 2.1: con su título, iconos más grandes en celdas que se iluminan, una chincheta para dejar cada uno
// a la vista en la barra y un enlace a los ajustes de la bandeja de Windows.
// Clic: el del icono · Clic derecho: su menú · Clic central o la chincheta: dejarlo a la vista en la barra.
// Teclado: flechas entre iconos, Intro (clic), tecla Menú (clic derecho), Supr (a la vista), Esc cierra.
FocusScope {
  id: raiz
  readonly property var t: barra.tema
  readonly property var c: t.colores
  readonly property var iconos: barra.bandejaOculta
  readonly property real radio: t.pixelado ? 0 : Math.min(Math.max(t.radio, 10), 18)
  readonly property real r2: t.pixelado ? 0 : Math.max(6, radio - 6)
  // A juego con la barra (2.1): lo que es de una línea, en cápsula como las del dock; lo alto, redondeado.
  function pil(h) { return t.pixelado ? 0 : h <= 52 ? h / 2 : Math.max(r2, 16) }
  function velo(a) { var k = Qt.lighter(c.texto, 1.0); return Qt.rgba(k.r, k.g, k.b, a) }
  readonly property color fondo: { var k = Qt.lighter(c.fondo, 1.0); return Qt.rgba(k.r, k.g, k.b, Math.max(t.translucida ? 0.9 : 0.97, k.a)) }
  readonly property color acento: c.acento_grafico || c.acento
  readonly property int columnas: Math.max(3, Math.min(5, iconos.length))
  readonly property int celda: 40          // para iconos de 16-20 (antes 46, con los de 24)
  property int elegido: -1
  property bool abierta: false              // la pone barra/emergente.py
  onAbiertaChanged: if (abierta) elegido = -1
  readonly property string tipEncima: elegido >= 0 && elegido < iconos.length ? iconos[elegido].tip : ""
  width: Math.max(columnas * (celda + 4) + 24, 196)
  height: cabeza.height + rejilla.height + pie.height + 30 + 22         // 22: el paisaje del tema, al pie
  focus: true
  Keys.onEscapePressed: ventana.cerrar()
  Keys.onRightPressed: elegido = Math.min(iconos.length - 1, elegido + 1)
  Keys.onLeftPressed: elegido = Math.max(0, elegido - 1)
  Keys.onDownPressed: elegido = Math.min(iconos.length - 1, elegido < 0 ? 0 : elegido + columnas)
  Keys.onUpPressed: elegido = Math.max(0, elegido - columnas)
  Keys.onReturnPressed: if (elegido >= 0) barra.pulsar_bandeja_arriba(iconos[elegido].key, "izquierdo")
  Keys.onMenuPressed: if (elegido >= 0) barra.pulsar_bandeja_arriba(iconos[elegido].key, "derecho")
  Keys.onDeletePressed: if (elegido >= 0) barra.pulsar_bandeja_arriba(iconos[elegido].key, "central")
  Accessible.role: Accessible.Dialog
  Accessible.name: "Iconos ocultos de la bandeja"

  Rectangle {
    anchors.fill: parent
    radius: raiz.radio
    color: raiz.fondo
    border.width: 1
    border.color: raiz.c.borde && Qt.lighter(raiz.c.borde, 1.0).a > 0.05 ? raiz.c.borde : raiz.velo(0.14)
    // El filo de luz de arriba, como el dock.
    Rectangle {
      visible: !raiz.t.pixelado
      x: raiz.radio; width: parent.width - 2 * raiz.radio; y: 1; height: 1
      color: Qt.rgba(1, 1, 1, raiz.t.clara ? 0.5 : 0.08)
    }
    PaisajeMenu { t: raiz.t; radio: Math.max(0, raiz.radio - 1) }
  }

  // ---------- arriba: el título y los ajustes ----------
  Item {
    id: cabeza
    x: 14; y: 10
    width: raiz.width - 28; height: 26
    Text {
      anchors.verticalCenter: parent.verticalCenter
      text: "Iconos ocultos" + (raiz.iconos.length > 0 ? "  ·  " + raiz.iconos.length : "")
      color: raiz.c.texto; font.family: raiz.t.fuente; font.pixelSize: 12; font.variableAxes: ({ "opsz": font.pixelSize >= 20 ? 36 : font.pixelSize > 12 ? 10.5 : 8 }); font.bold: true
    }
    Rectangle {
      anchors { right: parent.right; verticalCenter: parent.verticalCenter }
      width: 26; height: 26; radius: raiz.pil(height)
      color: zaj.containsMouse ? raiz.velo(0.14) : "transparent"
      Accessible.role: Accessible.Button; Accessible.name: "Ajustes de la bandeja de Windows"
      Text { anchors.centerIn: parent; text: "\uE713"; font.family: "Segoe Fluent Icons"; font.pixelSize: 13; font.variableAxes: ({ "opsz": font.pixelSize >= 20 ? 36 : font.pixelSize > 12 ? 10.5 : 8 }); color: raiz.c.tenue }
      MouseArea {
        id: zaj; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        onClicked: { ventana.cerrar(); Qt.openUrlExternally("ms-settings:taskbar") }
      }
    }
  }

  Rectangle {
    id: fondoRejilla
    x: 10; y: cabeza.y + cabeza.height + 6
    width: raiz.width - 20; height: rejilla.height + 12
    radius: raiz.pil(height)
    color: raiz.velo(0.05)
  }
  Grid {
    id: rejilla
    x: (raiz.width - width) / 2; y: fondoRejilla.y + 6
    columns: raiz.columnas
    spacing: 4
    Repeater {
      model: raiz.iconos
      Rectangle {
        id: celda
        readonly property bool encima: index === raiz.elegido
        width: raiz.celda; height: raiz.celda
        radius: raiz.pil(height)
        color: encima ? raiz.velo(0.14) : "transparent"
        border.width: encima && raiz.activeFocus ? 1 : 0
        border.color: raiz.acento
        Behavior on color { ColorAnimation { duration: 100 } }
        Accessible.role: Accessible.Button
        Accessible.name: modelData.tip
        Accessible.onPressAction: barra.pulsar_bandeja_arriba(modelData.key, "izquierdo")
        Image {
          id: imgOculto
          anchors.centerIn: parent
          // El icono del programa, el de Windows (grande y nítido, como en el dock), a 20 px y cargado a ese
          // tamaño exacto. Si no lo hay (apps dentro de Python, iconos de Windows...), el que manda la app, a
          // su tamaño de verdad, píxel a píxel (16 a 100 %): estirarlo lo pixelaba.
          readonly property bool programa: (modelData.programa || "") !== ""
          readonly property real dpr: Screen.devicePixelRatio || 1
          readonly property real lado: programa ? 20 : implicitWidth > 0 ? Math.min(20, implicitWidth / dpr) : 16
          width: lado; height: lado
          sourceSize: programa ? Qt.size(Math.round(20 * dpr), Math.round(20 * dpr)) : undefined
          source: programa ? modelData.programa : modelData.icono === "" ? "" : modelData.icono + raiz.t.estiloBandeja
          smooth: !raiz.t.pixelado; mipmap: !raiz.t.pixelado
          cache: false
          scale: celda.encima ? 1.08 : 1
          Behavior on scale { NumberAnimation { duration: 100 } }
        }
        MouseArea {
          anchors.fill: parent
          hoverEnabled: true
          acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
          onEntered: raiz.elegido = index
          onClicked: function(m) {
            barra.pulsar_bandeja_arriba(modelData.key, m.button === Qt.RightButton ? "derecho"
                                                       : m.button === Qt.MiddleButton ? "central" : "izquierdo")
          }
        }
        // La chincheta: dejarlo a la vista en la barra (lo mismo que el clic central).
        Rectangle {
          visible: celda.encima
          anchors { right: parent.right; top: parent.top; margins: 2 }
          width: 16; height: 16; radius: raiz.t.pixelado ? 0 : 8
          color: zch.containsMouse ? raiz.acento : raiz.velo(0.22)
          Accessible.role: Accessible.Button; Accessible.name: "Dejar " + modelData.tip + " a la vista"
          Text {
            anchors.centerIn: parent; text: "\uE718"; font.family: "Segoe Fluent Icons"; font.pixelSize: 9; font.variableAxes: ({ "opsz": font.pixelSize >= 20 ? 36 : font.pixelSize > 12 ? 10.5 : 8 })
            color: zch.containsMouse ? (Qt.lighter(raiz.acento, 1.0).hslLightness > 0.6 ? "#000000" : "#FFFFFF") : raiz.c.texto
          }
          MouseArea {
            id: zch; anchors.fill: parent; anchors.margins: -2; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: barra.pulsar_bandeja_arriba(modelData.key, "central")
          }
        }
      }
    }
  }
  Text {
    id: pie
    visible: true                 // siempre su sitio: si apareciera al pasar el ratón, la ventana saltaría
    x: 14; y: fondoRejilla.y + fondoRejilla.height + 4
    width: raiz.width - 28
    height: 28
    verticalAlignment: Text.AlignVCenter
    text: raiz.iconos.length === 0 ? "No hay iconos ocultos."
          : raiz.tipEncima !== "" ? raiz.tipEncima.split("\n")[0] : "Chincheta o clic central: dejarlo en la barra"
    color: raiz.c.tenue
    font.family: raiz.t.fuente; font.pixelSize: 11; font.variableAxes: ({ "opsz": font.pixelSize >= 20 ? 36 : font.pixelSize > 12 ? 10.5 : 8 })
    elide: Text.ElideRight
  }
}

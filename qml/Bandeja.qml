import QtQuick

// Los iconos ocultos de la bandeja, en una ventanita que sale hacia arriba al pulsar la flecha «˄»,
// como en Windows 11, pero con la forma, los colores y la opacidad del tema.
// Clic: el del icono · Clic derecho: su menú · Clic central: dejarlo a la vista en la barra.
// Teclado: flechas entre iconos, Intro (clic), tecla Menú (clic derecho), Supr (a la vista), Esc cierra.
FocusScope {
  id: raiz
  readonly property var t: barra.tema
  readonly property var c: t.colores
  readonly property var iconos: barra.bandejaOculta
  readonly property real radio: t.pixelado ? 0 : Math.min(Math.max(t.radio, 8), 16)
  function velo(a) { var k = Qt.lighter(c.texto, 1.0); return Qt.rgba(k.r, k.g, k.b, a) }
  readonly property color fondo: { var k = Qt.lighter(c.fondo, 1.0); return Qt.rgba(k.r, k.g, k.b, Math.max(t.translucida ? 0.88 : 0.97, k.a)) }
  readonly property color acento: c.acento_grafico || c.acento
  readonly property int columnas: Math.max(1, Math.min(5, iconos.length))
  readonly property int celda: 40
  property int elegido: -1
  property bool abierta: false              // la pone barra/emergente.py
  onAbiertaChanged: if (abierta) elegido = -1
  readonly property string tipEncima: elegido >= 0 && elegido < iconos.length ? iconos[elegido].tip : ""
  width: Math.max(columnas * celda + 16, 140)
  height: rejilla.height + pie.height + 12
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
  }
  Grid {
    id: rejilla
    x: (raiz.width - width) / 2; y: 8
    columns: raiz.columnas
    Repeater {
      model: raiz.iconos
      Rectangle {
        width: raiz.celda; height: raiz.celda
        radius: raiz.t.pixelado ? 0 : Math.min(8, raiz.radio)
        color: index === raiz.elegido ? raiz.velo(0.16) : "transparent"
        border.width: index === raiz.elegido && raiz.activeFocus ? 1 : 0
        border.color: raiz.acento
        Accessible.role: Accessible.Button
        Accessible.name: modelData.tip
        Accessible.onPressAction: barra.pulsar_bandeja_arriba(modelData.key, "izquierdo")
        Image {
          anchors.centerIn: parent
          width: 20; height: 20
          sourceSize: Qt.size(20, 20)
          source: modelData.icono === "" ? "" : modelData.icono + raiz.t.estiloBandeja
          smooth: !raiz.t.pixelado; mipmap: !raiz.t.pixelado
          cache: false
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
      }
    }
  }
  Text {
    id: pie
    visible: true                 // siempre su sitio: si apareciera al pasar el ratón, la ventana saltaría
    x: 10; y: rejilla.y + rejilla.height + 2
    width: raiz.width - 20
    height: 30
    verticalAlignment: Text.AlignVCenter
    text: raiz.iconos.length === 0 ? "No hay iconos ocultos." : raiz.tipEncima.split("\n")[0]
    color: raiz.c.tenue
    font.family: raiz.t.fuente; font.pixelSize: 11
    elide: Text.ElideRight
  }
}

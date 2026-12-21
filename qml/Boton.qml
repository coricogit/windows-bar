import QtQuick

Item {
  id: boton
  property var tema: barra.tema
  property real alto: 40
  property var colores: tema.colores
  property alias texto: et.text
  property alias colorTexto: et.color
  property real tam: tema.tamano
  property string fuente: tema.fuente
  property int alineado: Text.AlignHCenter
  property string ayuda: ""
  property string glifo: ""          // iconos de Segoe Fluent delante del texto (red, batería)
  property string nombre: ""         // para el lector de pantalla; si no, lo primero de la ayuda
  // 2.2 (maqueta): con su menú abierto, el botón se rellena del «contenedor» del acento (en Original, el
  // acento mismo, con el texto en negro).
  property bool abierto: false
  readonly property bool maqueta: !!tema.maqueta
  readonly property bool superior: !!tema.esSuperior
  readonly property color acentoK: Qt.lighter(colores.acento_grafico || colores.acento, 1.0)
  readonly property bool lleno: tema.id === "original"
  readonly property color contenedor: lleno ? acentoK : Qt.rgba(acentoK.r, acentoK.g, acentoK.b, 0.28)
  readonly property color sobreContenedor: lleno ? (acentoK.hslLightness > 0.6 ? "#000000" : "#FFFFFF") : colores.texto
  // Lector de pantalla (WCAG 4.1.2): un botón con nombre, que se pulsa también desde él.
  Accessible.role: Accessible.Button
  Accessible.name: nombre !== "" ? nombre : ayuda !== "" ? ayuda.split(" · ")[0] : et.text
  Accessible.description: ayuda
  Accessible.focusable: true
  Accessible.onPressAction: boton.pulsado(Qt.LeftButton)
  readonly property real natural: fila.implicitWidth + (superior ? 16 : tema.compacto ? 12 : 16)
  property real ancho: natural
  readonly property alias encima: raton.containsMouse
  signal pulsado(int b)
  signal rueda(int paso)
  readonly property bool v: !!tema.vertical
  width: v ? alto : ancho
  height: v ? (et.text === "" && glifo === "" ? ancho : fila.implicitHeight + 12) : alto
  Rectangle {
    id: fondoBoton
    readonly property real margenV: boton.maqueta ? Math.max(0, (boton.height - (boton.tema.botonMq || 44)) / 2)
                                    : boton.superior ? 4 : boton.tema.compacto ? 2 : 4
    anchors { fill: parent; topMargin: margenV; bottomMargin: margenV }
    radius: boton.tema.pixelado ? 0 : boton.maqueta ? boton.tema.radioBoton
            : boton.superior ? 7 : Math.min(Math.max(boton.tema.radio, boton.tema.radioBoton), 10)
    color: boton.abierto && (boton.maqueta || boton.superior) ? boton.contenedor
           : raton.containsMouse ? boton.colores.encima : "transparent"
    Behavior on color { enabled: typeof barra === "undefined" || barra.animar; ColorAnimation { duration: 180; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0, 1, 1, 1] } }
  }
  scale: raton.pressed && boton.superior ? 0.95 : 1.0
  Behavior on scale { enabled: typeof barra === "undefined" || barra.animar; SpringAnimation { spring: 6.0; damping: 0.52; epsilon: 0.005 } }
  transform: Translate {
    y: boton.superior && raton.containsMouse && !raton.pressed && !(boton.tema && boton.tema.pixelado) ? -1 : 0
    Behavior on y { enabled: typeof barra === "undefined" || barra.animar; SpringAnimation { spring: 5.5; damping: 0.5; epsilon: 0.1 } }
  }
  Onda { anchors.fill: fondoBoton; radius: fondoBoton.radius; pulsado: raton.pressed; color: boton.colores.texto }
  Grid {
    id: fila
    anchors.centerIn: parent
    columns: boton.v ? 1 : 2
    columnSpacing: boton.glifo !== "" && et.text !== "" ? 7 : 0
    rowSpacing: boton.glifo !== "" && et.text !== "" ? 4 : 0
    horizontalItemAlignment: Grid.AlignHCenter
    verticalItemAlignment: Grid.AlignVCenter
    Texto {
      visible: boton.glifo !== ""
      text: boton.glifo
      color: boton.abierto && (boton.maqueta || boton.superior) ? boton.sobreContenedor : et.color
      font.family: "Segoe Fluent Icons"
      font.pixelSize: boton.superior ? 14 : 15; font.variableAxes: ({ "opsz": 10.5 })
      font.bold: false
      font.letterSpacing: 5
    }
    Texto { id: et; horizontalAlignment: boton.alineado; color: boton.abierto && (boton.maqueta || boton.superior) ? boton.sobreContenedor : boton.colores.texto; font.pixelSize: boton.tam; font.variableAxes: ({ "opsz": (boton.tam) >= 20 ? 36 : (boton.tam) > 12 ? 10.5 : 8 }); font.family: boton.fuente }
  }
  Aviso { texto: boton.ayuda; fuente: raton; ladoForzado: boton.tema.lado || "" }
  MouseArea {
    id: raton
    anchors.fill: parent
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    onClicked: function(e) { boton.pulsado(e.button) }
    onWheel: function(e) { boton.rueda(e.angleDelta.y > 0 ? 1 : -1) }
  }
}

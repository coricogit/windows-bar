import QtQuick

// El menú Inicio de la barra (barra/inicio.py): buscar, tus programas, los espacios, lo reciente y,
// abajo, los controles y apagar. Con la forma, la letra, los colores y la opacidad del tema.
// Teclado: escribir busca; Tab entre piezas; Intro abre; Esc cierra.
FocusScope {
  id: raiz
  readonly property var t: barra.tema
  readonly property var c: t.colores
  readonly property real radio: t.pixelado ? 0 : Math.min(Math.max(t.radio, 10), 22)
  readonly property real r2: t.pixelado ? 0 : Math.max(6, radio - 6)
  function velo(a) { var k = Qt.lighter(c.texto, 1.0); return Qt.rgba(k.r, k.g, k.b, a) }
  readonly property color fondo: { var k = Qt.lighter(c.fondo, 1.0); return Qt.rgba(k.r, k.g, k.b, Math.max(t.translucida ? 0.88 : 0.97, k.a)) }
  readonly property color acento: c.acento_grafico || c.acento
  property bool energiaAbierta: false
  width: 440
  height: cuerpo.height + pie.height + 30
  focus: true
  Keys.onEscapePressed: if (energiaAbierta) energiaAbierta = false; else ventana.cerrar()
  Keys.onPressed: function(e) {
    // Escribir en cualquier sitio: al buscador de la barra, con lo escrito.
    if (!(e.modifiers & (Qt.ControlModifier | Qt.AltModifier)) && e.text.length === 1 && /\S/.test(e.text)) {
      inicio.buscar(e.text); e.accepted = true
    }
  }
  Accessible.role: Accessible.Dialog
  Accessible.name: "Inicio"

  Rectangle {
    anchors.fill: parent
    radius: raiz.radio
    color: raiz.fondo
    border.width: 1
    border.color: raiz.c.borde && Qt.lighter(raiz.c.borde, 1.0).a > 0.05 ? raiz.c.borde : raiz.velo(0.14)
  }
  component Texto: Text {
    color: raiz.c.texto
    font.family: raiz.t.fuente
    font.pixelSize: 13
    textFormat: Text.PlainText
    elide: Text.ElideRight
  }
  component Seccion: Item {
    property string texto
    property string extra
    signal pulsarExtra()
    width: cuerpo.width; height: 22
    Texto { anchors.verticalCenter: parent.verticalCenter; text: parent.texto; color: raiz.c.tenue; font.pixelSize: 11; font.bold: true; font.letterSpacing: 1 }
    Texto {
      visible: parent.extra !== ""
      anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
      text: parent.extra; color: raiz.acento; font.pixelSize: 12
      MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: parent.parent.pulsarExtra() }
    }
  }
  component BotonGlifo: Rectangle {
    id: bg
    property string glifo
    property string nombre
    signal pulsar()
    width: 40; height: 40; radius: raiz.r2
    color: zg.containsMouse || activeFocus ? raiz.velo(0.14) : "transparent"
    border.width: activeFocus ? 2 : 0; border.color: raiz.c.texto
    activeFocusOnTab: true
    Accessible.role: Accessible.Button; Accessible.name: nombre
    Keys.onReturnPressed: bg.pulsar()
    Keys.onSpacePressed: bg.pulsar()
    Text { anchors.centerIn: parent; text: bg.glifo; font.family: "Segoe Fluent Icons"; font.pixelSize: 16; color: raiz.c.texto }
    MouseArea { id: zg; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bg.pulsar() }
  }

  Column {
    id: cuerpo
    x: 16; y: 16
    width: raiz.width - 32
    spacing: 12

    Rectangle {           // buscar: al escribir, el buscador de la barra
      width: parent.width; height: 38
      radius: raiz.t.pixelado ? 0 : 19
      color: zb.containsMouse || activeFocus ? raiz.velo(0.12) : raiz.velo(0.07)
      border.width: activeFocus ? 2 : 0; border.color: raiz.acento
      activeFocusOnTab: true
      Accessible.role: Accessible.EditableText; Accessible.name: "Buscar programas, ajustes, cuentas"
      Keys.onReturnPressed: inicio.buscar("")
      Text { x: 14; anchors.verticalCenter: parent.verticalCenter; text: ""; font.family: "Segoe Fluent Icons"; font.pixelSize: 13; color: raiz.c.tenue }
      Texto { x: 38; anchors.verticalCenter: parent.verticalCenter; text: "Buscar programas, ajustes, cuentas…"; color: raiz.c.tenue }
      MouseArea { id: zb; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.IBeamCursor; onClicked: inicio.buscar("") }
    }

    Seccion { texto: "PROGRAMAS"; extra: "Todas  ›"; onPulsarExtra: inicio.todas() }
    Grid {
      width: parent.width
      columns: 6
      Repeater {
        model: inicio.apps
        Rectangle {
          id: app
          width: cuerpo.width / 6; height: 74
          radius: raiz.r2
          color: za.containsMouse || activeFocus ? raiz.velo(0.12) : "transparent"
          border.width: activeFocus ? 2 : 0; border.color: raiz.c.texto
          activeFocusOnTab: true
          Accessible.role: Accessible.Button; Accessible.name: "Abrir " + modelData.nombre
          Keys.onReturnPressed: inicio.abrir(index)
          Keys.onSpacePressed: inicio.abrir(index)
          Image {
            anchors.horizontalCenter: parent.horizontalCenter; y: 10
            width: 32; height: 32
            sourceSize: Qt.size(64, 64)
            source: modelData.icono || ""
            smooth: true; mipmap: true
          }
          Texto {
            anchors.horizontalCenter: parent.horizontalCenter; y: 48
            width: parent.width - 6
            horizontalAlignment: Text.AlignHCenter
            text: modelData.nombre; font.pixelSize: 11
          }
          MouseArea { id: za; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: inicio.abrir(index) }
        }
      }
    }
    Texto { visible: inicio.apps.length === 0; text: "Ancla programas a la barra (clic derecho en un botón) y saldrán aquí."; color: raiz.c.tenue; font.pixelSize: 12; width: parent.width; wrapMode: Text.Wrap }

    Seccion { visible: barra.nombresEspacios.length > 0; texto: "ESPACIOS" }
    Flow {
      visible: barra.nombresEspacios.length > 0
      width: parent.width
      spacing: 8
      Repeater {
        model: barra.nombresEspacios
        Rectangle {
          width: Math.max(120, te.implicitWidth + 28); height: 34; radius: raiz.r2
          color: ze.containsMouse || activeFocus ? raiz.velo(0.14) : raiz.velo(0.07)
          border.width: activeFocus ? 2 : 0; border.color: raiz.c.texto
          activeFocusOnTab: true
          Accessible.role: Accessible.Button; Accessible.name: "Abrir el espacio " + modelData
          Keys.onReturnPressed: { barra.abrir_espacio(modelData); ventana.cerrar() }
          Texto { id: te; anchors.centerIn: parent; text: modelData; font.pixelSize: 12; font.bold: true }
          MouseArea { id: ze; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                      onClicked: { barra.abrir_espacio(modelData); ventana.cerrar() } }
        }
      }
    }

    Seccion { visible: inicio.archivos.length > 0; texto: "RECIENTES" }
    Column {
      visible: inicio.archivos.length > 0
      width: parent.width
      Repeater {
        model: inicio.archivos
        Rectangle {
          width: cuerpo.width; height: 32; radius: raiz.r2
          color: zr.containsMouse || activeFocus ? raiz.velo(0.12) : "transparent"
          activeFocusOnTab: true
          Accessible.role: Accessible.Button; Accessible.name: "Abrir " + modelData.nombre
          Keys.onReturnPressed: inicio.abrir_reciente(index)
          Texto { x: 10; width: parent.width - 20; anchors.verticalCenter: parent.verticalCenter; text: modelData.nombre; font.pixelSize: 12 }
          MouseArea { id: zr; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: inicio.abrir_reciente(index) }
        }
      }
    }
  }

  // ---------- abajo: los controles y apagar ----------
  Rectangle {
    id: pie
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 1 }
    height: 56
    color: raiz.velo(0.05)
    bottomLeftRadius: raiz.radio; bottomRightRadius: raiz.radio
    Row {
      x: 14; anchors.verticalCenter: parent.verticalCenter
      spacing: 4
      BotonGlifo { glifo: ""; nombre: "Sonido"; onPulsar: barra.control_desde_inicio("sonido") }
      BotonGlifo { glifo: ""; nombre: "Wi-Fi"; onPulsar: barra.control_desde_inicio("wifi") }
      BotonGlifo { glifo: ""; nombre: "Bluetooth"; onPulsar: barra.control_desde_inicio("") }
      BotonGlifo { glifo: ""; nombre: "Brillo y más"; onPulsar: barra.control_desde_inicio("") }
      BotonGlifo { glifo: ""; nombre: "Configuración de Windows"; onPulsar: { ventana.cerrar(); barra.accion("configuracion") } }
    }
    BotonGlifo {
      anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
      glifo: ""; nombre: "Apagar, reiniciar o suspender"
      onPulsar: raiz.energiaAbierta = !raiz.energiaAbierta
    }
  }
  // El menú de apagar, encima de su botón.
  Rectangle {
    visible: raiz.energiaAbierta
    anchors { right: parent.right; rightMargin: 14; bottom: pie.top; bottomMargin: -6 }
    width: 200; height: energia.height + 12
    radius: raiz.r2
    color: Qt.rgba(raiz.fondo.r, raiz.fondo.g, raiz.fondo.b, 1)
    border.width: 1; border.color: raiz.velo(0.16)
    z: 10
    Column {
      id: energia
      x: 6; y: 6; width: parent.width - 12
      Repeater {
        model: [["bloquear", "", "Bloquear"], ["suspender", "", "Suspender"], ["salir", "", "Cerrar sesión"],
                ["reiniciar", "", "Reiniciar"], ["apagar", "", "Apagar"]]
        Rectangle {
          width: energia.width; height: 34; radius: raiz.r2
          color: zen.containsMouse || activeFocus ? raiz.velo(0.12) : "transparent"
          activeFocusOnTab: true
          Accessible.role: Accessible.Button; Accessible.name: modelData[2]
          Keys.onReturnPressed: inicio.energia(modelData[0])
          Text { x: 10; anchors.verticalCenter: parent.verticalCenter; text: modelData[1]; font.family: "Segoe Fluent Icons"; font.pixelSize: 14; color: raiz.c.texto }
          Texto { x: 36; anchors.verticalCenter: parent.verticalCenter; text: modelData[2] }
          MouseArea { id: zen; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: inicio.energia(modelData[0]) }
        }
      }
    }
  }
}

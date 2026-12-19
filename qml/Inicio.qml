import QtQuick

// El menú Inicio de la barra (barra/inicio.py), 2.3: como el de Windows 11. Buscar, tus programas en dos
// filas de seis, lo recomendado en dos columnas y, abajo, tu cuenta y apagar.
// Con la forma, la letra, los colores y la opacidad del tema.
// Teclado: escribir busca; Tab entre piezas; Intro abre; Esc cierra.
FocusScope {
  id: raiz
  readonly property var t: barra.tema
  readonly property var c: t.colores
  // 2.3, Fluent: el menú con las esquinas de Windows 11 (12) y lo que se pulsa, poco redondeado (6).
  readonly property real radio: t.pixelado ? 0 : 12
  readonly property real r2: t.pixelado ? 0 : 6
  function pil(h) { return r2 }
  // El pie, algo más oscuro que el menú (como el de Inicio de Windows).
  readonly property color pieColor: t.clara ? Qt.rgba(0, 0, 0, 0.04) : Qt.rgba(0, 0, 0, 0.16)
  function velo(a) { var k = Qt.lighter(c.texto, 1.0); return Qt.rgba(k.r, k.g, k.b, a) }
  readonly property color fondo: { var k = Qt.lighter(c.fondo, 1.0); return Qt.rgba(k.r, k.g, k.b, Math.max(t.translucida ? 0.88 : 0.97, k.a)) }
  readonly property color acento: c.acento_grafico || c.acento
  property bool energiaAbierta: false
  property bool abierta: false              // la pone barra/emergente.py
  onAbiertaChanged: if (abierta) { campo.text = ""; energiaAbierta = false; campo.forceActiveFocus() }
  property int elegido: 0                   // el resultado elegido con las flechas
  property alias texto: campo.text
  readonly property bool buscando: campo.text.trim() !== ""
  width: 600
  height: cuerpo.y + cuerpo.height + 14 + pie.height + 1
  focus: true
  Keys.onEscapePressed: if (energiaAbierta) energiaAbierta = false; else ventana.cerrar()
  Keys.onPressed: function(e) {
    // Escribir en cualquier sitio: al campo de buscar.
    if (!campo.activeFocus && !(e.modifiers & (Qt.ControlModifier | Qt.AltModifier)) && e.text.length === 1 && /\S/.test(e.text)) {
      campo.forceActiveFocus(); campo.text += e.text; e.accepted = true
    }
  }
  Accessible.role: Accessible.Dialog
  Accessible.name: "Inicio"

  Rectangle {
    anchors.fill: parent
    radius: raiz.radio
    color: "transparent"          // lo pinta VidrioMenu: el escritorio difuminado y el color encima
    border.width: 1
    border.color: raiz.c.borde && Qt.lighter(raiz.c.borde, 1.0).a > 0.05 ? raiz.c.borde : raiz.velo(0.14)
    VidrioMenu { fondo: raiz.fondo; radio: raiz.radio }
    Rectangle {          // el filo de luz de arriba, como el dock
      visible: !raiz.t.pixelado
      x: raiz.radio; width: parent.width - 2 * raiz.radio; y: 1; height: 1
      color: Qt.rgba(1, 1, 1, raiz.t.clara ? 0.5 : 0.08)
    }
    PaisajeMenu { t: raiz.t; radio: Math.max(0, raiz.radio - 1) }
  }
  component Texto: Text {
    color: raiz.c.texto
    font.family: raiz.t.fuente
    font.pixelSize: 13; font.variableAxes: ({ "opsz": 10.5 })
    textFormat: Text.PlainText
    elide: Text.ElideRight
  }
  component Seccion: Item {
    property string texto
    property string extra
    signal pulsarExtra()
    id: secc
    width: cuerpo.width; height: 28
    Texto { x: 4; anchors.verticalCenter: parent.verticalCenter; text: parent.texto; font.pixelSize: 14; font.variableAxes: ({ "opsz": 10.5 }); font.bold: true }
    Rectangle {          // 2.3: un botón discreto, como «Todas las aplicaciones ›» de Windows
      visible: parent.extra !== ""
      anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
      width: extraT.implicitWidth + 20; height: 26; radius: raiz.t.pixelado ? 0 : 4
      color: zex.pressed ? raiz.velo(0.04) : zex.containsMouse ? raiz.velo(0.1) : raiz.velo(0.06)
      border.width: 1; border.color: raiz.velo(0.06)
      Behavior on color { ColorAnimation { duration: 120 } }
      Accessible.role: Accessible.Button; Accessible.name: secc.extra
      Texto { id: extraT; anchors.centerIn: parent; text: secc.extra; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }) }
      MouseArea { id: zex; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: secc.pulsarExtra() }
    }
  }
  component BotonGlifo: Rectangle {
    id: bg
    property string glifo
    property string nombre
    signal pulsar()
    width: 40; height: 40; radius: raiz.pil(height)
    color: zg.containsMouse || activeFocus ? raiz.velo(0.14) : "transparent"
    border.width: activeFocus ? 2 : 0; border.color: raiz.c.texto
    activeFocusOnTab: true
    Accessible.role: Accessible.Button; Accessible.name: nombre
    Keys.onReturnPressed: bg.pulsar()
    Keys.onSpacePressed: bg.pulsar()
    Text { anchors.centerIn: parent; text: bg.glifo; font.family: "Segoe Fluent Icons"; font.pixelSize: 16; font.variableAxes: ({ "opsz": 10.5 }); color: raiz.c.texto }
    MouseArea { id: zg; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bg.pulsar() }
  }

  Column {
    id: cuerpo
    objectName: "escalon"          // 2.2: sus filas entran escalonadas (barra/emergente.py)
    x: 24; y: 22
    width: raiz.width - 48
    spacing: 16

    Rectangle {           // buscar: los resultados salen aquí mismo, debajo
      id: cajaBuscar
      width: parent.width; height: 36
      radius: raiz.t.pixelado ? 0 : 18
      color: campo.activeFocus ? raiz.velo(0.04) : raiz.velo(0.07)
      border.width: 1; border.color: raiz.velo(0.08)
      clip: true
      Rectangle {          // 2.3: la raya del acento abajo, como los campos de Windows 11
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: cajaBuscar.radius * 0.6; rightMargin: cajaBuscar.radius * 0.6 }
        height: 2
        color: raiz.acento
      }
      Text { x: 14; anchors.verticalCenter: parent.verticalCenter; text: "\uE721"; font.family: "Segoe Fluent Icons"; font.pixelSize: 13; font.variableAxes: ({ "opsz": 10.5 }); color: raiz.c.tenue }
      TextInput {
        id: campo
        x: 38; width: parent.width - x - 14
        anchors.verticalCenter: parent.verticalCenter
        color: raiz.c.texto; selectionColor: raiz.acento
        font.family: raiz.t.fuente; font.pixelSize: 13; font.variableAxes: ({ "opsz": 10.5 })
        clip: true
        focus: true
        activeFocusOnTab: true
        Accessible.role: Accessible.EditableText; Accessible.name: "Buscar programas, ajustes, cuentas"
        Accessible.description: raiz.buscando ? inicio.resultados.length + " resultados" : ""
        onTextChanged: { raiz.elegido = 0; inicio.buscar(text) }
        Keys.onDownPressed: raiz.elegido = Math.min(inicio.resultados.length - 1, raiz.elegido + 1)
        Keys.onUpPressed: raiz.elegido = Math.max(0, raiz.elegido - 1)
        Keys.onReturnPressed: if (raiz.buscando) inicio.usar(raiz.elegido)
        Keys.onEnterPressed: if (raiz.buscando) inicio.usar(raiz.elegido)
        Keys.onEscapePressed: function(e) { if (text !== "") { text = ""; e.accepted = true } else ventana.cerrar() }
        Texto { visible: campo.text === ""; text: "Escribe para buscar programas, ajustes y archivos"; color: raiz.c.tenue }
      }
      MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onPressed: function(m) { m.accepted = false; campo.forceActiveFocus() } }
    }

    // Los resultados (como en el buscador de la barra): Intro abre el elegido.
    Column {
      visible: raiz.buscando
      width: parent.width
      spacing: 2
      Repeater {
        model: inicio.resultados
        Rectangle {
          width: cuerpo.width; height: 44; radius: raiz.pil(height)
          color: index === raiz.elegido ? raiz.velo(0.14) : zres.containsMouse ? raiz.velo(0.08) : "transparent"
          border.width: index === raiz.elegido ? 1 : 0; border.color: raiz.acento
          Accessible.role: Accessible.ListItem; Accessible.name: modelData.nombre + ", " + modelData.detalle
          Image {
            id: iconoRes
            visible: (modelData.icono || "") !== ""
            x: 10; anchors.verticalCenter: parent.verticalCenter
            width: 24; height: 24; sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
            source: modelData.icono || ""
          }
          Text {
            visible: !iconoRes.visible
            x: 14; anchors.verticalCenter: parent.verticalCenter
            text: ({ ajuste: "\uE713", archivos: "\uE8B7", cuenta: "\uE8EF", temporizador: "\uE916", concentracion: "\uE708",
                     ajustes_barra: "\uE771", espacio: "\uE8A9", guardar_espacio: "\uE74E" })[modelData.tipo] || "\uE721"
            font.family: "Segoe Fluent Icons"; font.pixelSize: 16; font.variableAxes: ({ "opsz": 10.5 }); color: raiz.acento
          }
          Column {
            x: 46; anchors.verticalCenter: parent.verticalCenter
            width: parent.width - x - 10
            Texto { width: parent.width; text: modelData.nombre; font.bold: index === raiz.elegido }
            Texto { width: parent.width; text: modelData.detalle; color: raiz.c.tenue; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); visible: text !== "" }
          }
          MouseArea { id: zres; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                      onEntered: raiz.elegido = index; onClicked: inicio.usar(index) }
        }
      }
      Texto { visible: inicio.resultados.length === 0; text: "Nada con «" + campo.text.trim() + "»."; color: raiz.c.tenue; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); leftPadding: 10 }
    }

    Seccion { visible: !raiz.buscando; texto: "Anclado"; extra: "Todas las aplicaciones  ›"; onPulsarExtra: inicio.todas() }
    Grid {
      visible: !raiz.buscando
      width: parent.width
      columns: 6; rowSpacing: 4; columnSpacing: 4
      Repeater {
        model: inicio.apps
        Rectangle {
          id: app
          width: (cuerpo.width - 20) / 6; height: 76
          radius: raiz.pil(height)
          color: za.containsMouse || activeFocus ? raiz.velo(0.12) : "transparent"
          border.width: activeFocus ? 2 : 0; border.color: raiz.c.texto
          activeFocusOnTab: true
          Accessible.role: Accessible.Button; Accessible.name: "Abrir " + modelData.nombre
          Keys.onReturnPressed: inicio.abrir(index)
          Keys.onSpacePressed: inicio.abrir(index)
          Image {
            anchors.horizontalCenter: parent.horizontalCenter; y: 8
            width: 32; height: 32
            sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
            source: modelData.icono || ""
            smooth: true; mipmap: true
          }
          Texto {
            anchors.horizontalCenter: parent.horizontalCenter; y: 45
            width: parent.width - 6
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap; maximumLineCount: 2; lineHeight: 0.9
            text: modelData.nombre; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 })
          }
          MouseArea { id: za; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: inicio.abrir(index) }
          Onda { anchors.fill: parent; radius: parent.radius; pulsado: za.pressed; color: raiz.c.texto }
        }
      }
    }
    Texto { visible: !raiz.buscando && inicio.apps.length === 0; text: "Ancla programas a la barra (clic derecho en un botón) y saldrán aquí."; color: raiz.c.tenue; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); width: parent.width; wrapMode: Text.Wrap }

    Seccion { visible: !raiz.buscando && inicio.archivos.length > 0; texto: "Recomendado"; extra: "Más  ›"; onPulsarExtra: inicio.mas() }
    Grid {                // 2.3: en dos columnas, el nombre y debajo cuándo (como Inicio de Windows)
      visible: !raiz.buscando && inicio.archivos.length > 0
      width: parent.width
      columns: 2; columnSpacing: 4; rowSpacing: 4
      Repeater {
        model: inicio.archivos.slice(0, 4)
        Rectangle {
          width: (cuerpo.width - 4) / 2; height: 52; radius: raiz.pil(height)
          color: zr.containsMouse || activeFocus ? raiz.velo(0.12) : "transparent"
          activeFocusOnTab: true
          Accessible.role: Accessible.Button; Accessible.name: "Abrir " + modelData.nombre + (modelData.cuando ? ", " + modelData.cuando : "")
          Keys.onReturnPressed: inicio.abrir_reciente(index)
          Rectangle {        // el icono, en su cuadrito (como en la maqueta)
            x: 10; anchors.verticalCenter: parent.verticalCenter
            width: 32; height: 32; radius: raiz.r2
            color: raiz.velo(0.08)
            Image {
              id: iconoRec
              visible: (modelData.icono || "") !== ""
              anchors.centerIn: parent
              width: 20; height: 20; sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
              source: modelData.icono || ""; smooth: true; mipmap: true
            }
            Text { visible: !iconoRec.visible; anchors.centerIn: parent; text: "\uE8A5"; font.family: "Segoe Fluent Icons"; font.pixelSize: 16
                   font.variableAxes: ({ "opsz": 10.5 }); color: raiz.acento }
          }
          Column {
            x: 54; width: parent.width - x - 8; anchors.verticalCenter: parent.verticalCenter
            spacing: 1
            Texto { width: parent.width; text: modelData.nombre; font.pixelSize: 13; font.variableAxes: ({ "opsz": 10.5 }) }
            Texto { width: parent.width; visible: text !== ""; text: modelData.cuando || ""; color: raiz.c.tenue; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }) }
          }
          MouseArea { id: zr; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: inicio.abrir_reciente(index) }
          Onda { anchors.fill: parent; radius: parent.radius; pulsado: zr.pressed; color: raiz.c.texto }
        }
      }
    }
  }

  // ---------- abajo: tu cuenta y apagar ----------
  Rectangle {
    id: pie
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 1 }
    height: 60
    color: raiz.pieColor
    bottomLeftRadius: Math.max(0, raiz.radio - 1); bottomRightRadius: bottomLeftRadius
    Rectangle { width: parent.width; height: 1; color: raiz.velo(0.08) }
    // Tu cuenta: tu inicial en un círculo del acento y tu nombre. Clic: tu información en Configuración.
    Rectangle {
      id: cuentaB
      x: 16; anchors.verticalCenter: parent.verticalCenter
      width: Math.min(nombreT.implicitWidth + 58, parent.width - 100); height: 44; radius: raiz.r2
      color: zcu.containsMouse || activeFocus ? raiz.velo(0.1) : "transparent"
      activeFocusOnTab: true
      Accessible.role: Accessible.Button; Accessible.name: "Tu cuenta: " + inicio.nombreUsuario
      Keys.onReturnPressed: inicio.cuenta()
      Rectangle {
        x: 8; anchors.verticalCenter: parent.verticalCenter
        width: 32; height: 32; radius: raiz.t.pixelado ? 0 : 16
        color: raiz.acento
        Text {
          anchors.centerIn: parent
          text: (inicio.nombreUsuario.trim()[0] || "").toLocaleUpperCase()
          color: Qt.lighter(raiz.acento, 1.0).hslLightness > 0.6 ? "#000000" : "#FFFFFF"
          font.family: raiz.t.fuente; font.pixelSize: 14; font.variableAxes: ({ "opsz": 10.5 }); font.bold: true
        }
      }
      Texto { id: nombreT; x: 50; width: parent.width - x - 8; anchors.verticalCenter: parent.verticalCenter
              text: inicio.nombreUsuario.trim().split(" ")[0].replace(/^./, function(l) { return l.toLocaleUpperCase() }) }
      MouseArea { id: zcu; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: inicio.cuenta() }
    }
    BotonGlifo {
      anchors { right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
      width: 36; height: 36
      glifo: "\uE7E8"; nombre: "Apagar, reiniciar o suspender"; onPulsar: raiz.energiaAbierta = !raiz.energiaAbierta
    }
  }
  // El menú de apagar, encima de su botón.
  Rectangle {
    visible: raiz.energiaAbierta
    anchors { right: parent.right; rightMargin: 12; bottom: pie.top; bottomMargin: -6 }
    width: 200; height: energia.height + 12
    radius: raiz.t.pixelado ? 0 : 8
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
          width: energia.width; height: 34; radius: raiz.pil(height)
          color: zen.containsMouse || activeFocus ? raiz.velo(0.12) : "transparent"
          activeFocusOnTab: true
          Accessible.role: Accessible.Button; Accessible.name: modelData[2]
          Keys.onReturnPressed: inicio.energia(modelData[0])
          Text { x: 10; anchors.verticalCenter: parent.verticalCenter; text: modelData[1]; font.family: "Segoe Fluent Icons"; font.pixelSize: 14; font.variableAxes: ({ "opsz": 10.5 }); color: raiz.c.texto }
          Texto { x: 36; anchors.verticalCenter: parent.verticalCenter; text: modelData[2] }
          MouseArea { id: zen; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: inicio.energia(modelData[0]) }
          Onda { anchors.fill: parent; radius: parent.radius; pulsado: zen.pressed; color: raiz.c.texto }
        }
      }
    }
  }
}

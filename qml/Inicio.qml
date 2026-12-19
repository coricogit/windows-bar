import QtQuick

// El menú Inicio de la barra (barra/inicio.py): buscar, tus programas, las carpetas de siempre, los
// espacios, lo reciente (con su icono y cuándo) y, abajo, tu cuenta, los controles y apagar.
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
  height: cuerpo.height + pie.height + 44         // 2.3: el paisaje del tema (PaisajeMenu) va detrás del pie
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
  // Iconos 2.1: el glifo en su insignia, teñida del acento (como en el panel de control).
  component Insignia: Rectangle {
    id: ins
    property string glifo
    property color marca: raiz.acento
    property real lado: 28
    width: lado; height: lado
    radius: raiz.t.pixelado ? 0 : Math.round(lado * 0.3)
    color: Qt.rgba(marca.r, marca.g, marca.b, 0.16)
    border.width: 1; border.color: Qt.rgba(marca.r, marca.g, marca.b, 0.22)
    Text { anchors.centerIn: parent; text: ins.glifo; font.family: "Segoe Fluent Icons"; font.pixelSize: Math.round(ins.lado * 0.5); font.variableAxes: ({ "opsz": (Math.round(ins.lado * 0.5)) >= 20 ? 36 : (Math.round(ins.lado * 0.5)) > 12 ? 10.5 : 8 }); color: ins.marca }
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
    spacing: 12

    Item {                // el saludo, con la letra de la hora del tema (2.1), y la fecha
      id: saludo
      property date ahora: new Date()
      Connections { target: raiz; function onAbiertaChanged() { if (raiz.abierta) saludo.ahora = new Date() } }
      readonly property int h: ahora.getHours()
      // El nombre de pila, con mayúscula aunque la cuenta lo tenga en minúscula («abram» → «Abram»).
      readonly property string nombre: {
        var n = (inicio.nombreUsuario || "").trim().split(" ")[0]
        return n ? n.charAt(0).toLocaleUpperCase() + n.slice(1) : ""
      }
      width: parent.width; height: 30
      Text {
        anchors { left: parent.left; leftMargin: 4; verticalCenter: parent.verticalCenter }
        width: parent.width - fechaS.width - 16
        elide: Text.ElideRight
        text: (saludo.h < 6 ? "Buenas noches" : saludo.h < 13 ? "Buenos días" : saludo.h < 21 ? "Buenas tardes" : "Buenas noches")
              + (saludo.nombre ? ", " + saludo.nombre : "")
        color: raiz.c.texto
        font.family: raiz.t.fuente
        font.pixelSize: 19; font.variableAxes: ({ "opsz": 10.5 })
        font.bold: true
      }
      Text {
        id: fechaS
        anchors { right: parent.right; rightMargin: 4; verticalCenter: parent.verticalCenter }
        text: saludo.ahora.toLocaleDateString(Qt.locale(), "ddd d MMM")
        color: raiz.c.tenue
        font.family: raiz.t.fuente
        font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 })
      }
    }

    Rectangle {           // buscar: los resultados salen aquí mismo, debajo
      id: cajaBuscar
      width: parent.width; height: 36
      radius: raiz.t.pixelado ? 0 : 18
      color: campo.activeFocus ? raiz.velo(0.04) : raiz.velo(0.07)
      border.width: 1; border.color: raiz.velo(0.08)
      clip: true
      Rectangle {          // 2.3: la raya del acento abajo, como los campos de Windows 11
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: cajaBuscar.radius * 0.6; rightMargin: cajaBuscar.radius * 0.6 }
        height: campo.activeFocus ? 2 : 1
        color: campo.activeFocus ? raiz.acento : raiz.velo(0.3)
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
        Texto { visible: campo.text === ""; text: "Buscar programas, ajustes, cuentas…"; color: raiz.c.tenue }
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
      columns: 6; rowSpacing: 4
      Repeater {
        model: inicio.apps
        Rectangle {
          id: app
          width: cuerpo.width / 6; height: 80
          radius: raiz.pil(height)
          color: za.containsMouse || activeFocus ? raiz.velo(0.12) : "transparent"
          border.width: activeFocus ? 2 : 0; border.color: raiz.c.texto
          activeFocusOnTab: true
          Accessible.role: Accessible.Button; Accessible.name: "Abrir " + modelData.nombre
          Keys.onReturnPressed: inicio.abrir(index)
          Keys.onSpacePressed: inicio.abrir(index)
          Image {
            anchors.horizontalCenter: parent.horizontalCenter; y: 10
            width: 32; height: 32
            sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
            source: modelData.icono || ""
            smooth: true; mipmap: true
          }
          Texto {
            anchors.horizontalCenter: parent.horizontalCenter; y: 50
            width: parent.width - 8
            horizontalAlignment: Text.AlignHCenter
            // en dos líneas si hace falta («Explorador de archivos» ya no se corta en «Explorador de ...»)
            wrapMode: Text.Wrap; maximumLineCount: 2; lineHeight: 0.95
            text: modelData.nombre; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 })
          }
          MouseArea { id: za; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: inicio.abrir(index) }
          Onda { anchors.fill: parent; radius: parent.radius; pulsado: za.pressed; color: raiz.c.texto }
        }
      }
    }
    Texto { visible: !raiz.buscando && inicio.apps.length === 0; text: "Ancla programas a la barra (clic derecho en un botón) y saldrán aquí."; color: raiz.c.tenue; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); width: parent.width; wrapMode: Text.Wrap }

    // Las carpetas de siempre, a un clic (2.1).
    Seccion { visible: !raiz.buscando; texto: "Carpetas" }
    Grid {
      visible: !raiz.buscando
      width: parent.width
      columns: 3; columnSpacing: 6; rowSpacing: 6
      Repeater {
        model: inicio.carpetas
        Rectangle {
          width: (cuerpo.width - 12) / 3; height: 40; radius: raiz.pil(height)
          color: zc.containsMouse || activeFocus ? raiz.velo(0.1) : raiz.velo(0.05)
          border.width: activeFocus ? 2 : 1; border.color: activeFocus ? raiz.c.texto : raiz.velo(0.05)
          activeFocusOnTab: true
          Accessible.role: Accessible.Button; Accessible.name: "Abrir " + modelData.nombre
          Keys.onReturnPressed: inicio.abrir_carpeta(modelData.id)
          Insignia { x: 7; anchors.verticalCenter: parent.verticalCenter; glifo: modelData.glifo; lado: 26 }
          Texto { x: 40; width: parent.width - x - 6; anchors.verticalCenter: parent.verticalCenter; text: modelData.nombre; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }) }
          MouseArea { id: zc; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: inicio.abrir_carpeta(modelData.id) }
          Onda { anchors.fill: parent; radius: parent.radius; pulsado: zc.pressed; color: raiz.c.texto }
        }
      }
    }

    Seccion { visible: !raiz.buscando && barra.nombresEspacios.length > 0; texto: "Espacios" }
    Flow {
      visible: !raiz.buscando && barra.nombresEspacios.length > 0
      width: parent.width
      spacing: 8
      Repeater {
        model: barra.nombresEspacios
        Rectangle {
          width: Math.max(120, te.implicitWidth + 28); height: 34; radius: raiz.pil(height)
          color: ze.containsMouse || activeFocus ? raiz.velo(0.14) : raiz.velo(0.07)
          border.width: activeFocus ? 2 : 0; border.color: raiz.c.texto
          activeFocusOnTab: true
          Accessible.role: Accessible.Button; Accessible.name: "Abrir el espacio " + modelData
          Keys.onReturnPressed: { barra.abrir_espacio(modelData); ventana.cerrar() }
          Texto { id: te; anchors.centerIn: parent; text: modelData; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); font.bold: true }
          MouseArea { id: ze; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                      onClicked: { barra.abrir_espacio(modelData); ventana.cerrar() } }
        }
      }
    }

    Seccion { visible: !raiz.buscando && inicio.archivos.length > 0; texto: "Recomendado" }
    Grid {                // 2.3: en dos columnas, el nombre y debajo cuándo (como Inicio de Windows)
      visible: !raiz.buscando && inicio.archivos.length > 0
      width: parent.width
      columns: 2; columnSpacing: 4; rowSpacing: 4
      Repeater {
        model: inicio.archivos.slice(0, 6)
        Rectangle {
          width: (cuerpo.width - 4) / 2; height: 52; radius: raiz.pil(height)
          color: zr.containsMouse || activeFocus ? raiz.velo(0.12) : "transparent"
          activeFocusOnTab: true
          Accessible.role: Accessible.Button; Accessible.name: "Abrir " + modelData.nombre + (modelData.cuando ? ", " + modelData.cuando : "")
          Keys.onReturnPressed: inicio.abrir_reciente(index)
          Image {
            id: iconoRec
            visible: (modelData.icono || "") !== ""
            x: 12; anchors.verticalCenter: parent.verticalCenter
            width: 28; height: 28; sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
            source: modelData.icono || ""; smooth: true; mipmap: true
          }
          Insignia { visible: !iconoRec.visible; x: 10; anchors.verticalCenter: parent.verticalCenter; glifo: "\uE8A5"; lado: 32 }
          Column {
            x: 52; width: parent.width - x - 8; anchors.verticalCenter: parent.verticalCenter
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

  // ---------- abajo: tu cuenta, los controles y apagar ----------
  Rectangle {
    id: pie
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 1 }
    height: 60
    color: raiz.pieColor
    bottomLeftRadius: raiz.radio; bottomRightRadius: raiz.radio
    Rectangle { width: parent.width; height: 1; color: raiz.velo(0.08) }
    // Tu cuenta: tus iniciales en un círculo del acento y tu nombre. Clic: tu información en Configuración.
    Rectangle {
      id: cuentaB
      x: 18; anchors.verticalCenter: parent.verticalCenter
      width: Math.min(nombreT.implicitWidth + 52, parent.width - controles.width - 40); height: 42; radius: raiz.pil(height)
      color: zcu.containsMouse || activeFocus ? raiz.velo(0.12) : "transparent"
      activeFocusOnTab: true
      Accessible.role: Accessible.Button; Accessible.name: "Tu cuenta: " + inicio.nombreUsuario
      Keys.onReturnPressed: inicio.cuenta()
      Rectangle {
        x: 6; anchors.verticalCenter: parent.verticalCenter
        width: 30; height: 30; radius: raiz.t.pixelado ? 0 : 15
        color: raiz.acento
        Text {
          anchors.centerIn: parent
          text: inicio.nombreUsuario.split(" ").filter(function(x) { return x !== "" }).slice(0, 2)
                  .map(function(x) { return x[0].toUpperCase() }).join("")
          color: Qt.lighter(raiz.acento, 1.0).hslLightness > 0.6 ? "#000000" : "#FFFFFF"
          font.family: raiz.t.fuente; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); font.bold: true
        }
      }
      Texto { id: nombreT; x: 44; width: parent.width - x - 8; anchors.verticalCenter: parent.verticalCenter; text: inicio.nombreUsuario.replace(/(^|\s)(\S)/g, function(m, e, l) { return e + l.toLocaleUpperCase() }); font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }) }
      MouseArea { id: zcu; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: inicio.cuenta() }
    }
    Row {
      id: controles
      anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
      spacing: 2
      BotonGlifo { glifo: "\uE767"; nombre: "Sonido"; onPulsar: barra.control_desde_inicio("sonido") }
      BotonGlifo { glifo: "\uE701"; nombre: "Wi-Fi"; onPulsar: barra.control_desde_inicio("wifi") }
      BotonGlifo { glifo: "\uE702"; nombre: "Bluetooth y más"; onPulsar: barra.control_desde_inicio("rapido") }
      BotonGlifo { glifo: "\uE713"; nombre: "Configuración de Windows"; onPulsar: { ventana.cerrar(); barra.accion("configuracion") } }
      Rectangle { width: 1; height: 24; anchors.verticalCenter: parent.verticalCenter; color: raiz.velo(0.14) }
      BotonGlifo { glifo: "\uE7E8"; nombre: "Apagar, reiniciar o suspender"; onPulsar: raiz.energiaAbierta = !raiz.energiaAbierta }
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

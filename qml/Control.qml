import QtQuick

// El panel de la barra (barra/controles.py y barra/modos.py). Se abre en Rápido (2.3, como los ajustes
// rápidos de Windows 11): seis botones, las rutinas, el brillo, el volumen y, al pie, la batería del mouse.
// El lápiz del pie lleva a las demás pestañas:
// - Sonido: el volumen, el mezclador (cada programa con su volumen), la salida, el micrófono y la música.
// - Modos: los modos de un clic, el Turbo, la carga del equipo y los modos automáticos.
// - Foco: el temporizador y el pomodoro, la concentración y lo que llevas hoy.
// Dos estilos (Funciones → Panel de control): «tarjetas» (cuadrícula, como Windows 11) y «lista». Toma la
// forma, la letra, los colores y la opacidad del tema. Teclado: Tab entre piezas, Intro o Espacio,
// Ctrl+Tab cambia de pestaña, Esc cierra.
FocusScope {
  id: raiz
  readonly property var t: barra.tema
  readonly property var c: t.colores
  readonly property var e: control.estado
  readonly property string estilo: barra.estiloPanel
  // Los colores de estado (2.1.6): los vivos sobre fondo oscuro; en los temas claros, los de Windows 11 en
  // modo claro (crítico y precaución), que se leen: el rojo y el ámbar de siempre salían pálidos.
  readonly property color rojo: t.clara ? "#C42B1C" : "#FF6B6B"
  readonly property color ambar: t.clara ? "#9D5D00" : "#FFB020"
  readonly property bool lista: false          // 2.3: un solo estilo, el de Windows 11
  // 2.3, Fluent: el panel con las esquinas de Windows 11 (12) y lo que se pulsa, poco redondeado (6).
  readonly property real radio: t.pixelado ? 0 : 12
  readonly property real r2: t.pixelado ? 0 : 6
  function pil(h) { return r2 }
  readonly property string letra: t.fuente
  // Lo mismo que se ve del tema, pero sin bajar de lo que deja leer (sobre ventanas, no sobre el fondo).
  function velo(a) { var k = Qt.lighter(c.texto, 1.0); return Qt.rgba(k.r, k.g, k.b, a) }
  readonly property color fondo: { var k = Qt.lighter(c.fondo, 1.0); return Qt.rgba(k.r, k.g, k.b, Math.max(t.translucida ? 0.86 : 0.96, k.a)) }
  readonly property color acento: c.acento_grafico || c.acento
  readonly property color sobreAcento: Qt.lighter(acento, 1.0).hslLightness > 0.6 ? "#000000" : "#FFFFFF"
  function sobre(col) { return Qt.lighter(col, 1.0).hslLightness > 0.6 ? "#000000" : "#FFFFFF" }
  readonly property var cancion: barra.cancion
  property string rutina: ""          // la rutina de un toque elegida (Jugar, Trabajar, Dormir) o ""
  readonly property var m: modos.estado
  readonly property var pestanas: [["rapido", "Rápido", "\uE701"], ["sonido", "Sonido", "\uE767"], ["modos", "Modos", "\uE945"], ["foco", "Foco", "\uE916"]]
  readonly property string pest: e.pestana || "rapido"
  readonly property bool portada: e.pagina === "" && pest === "modos"
  readonly property bool enSonido: e.pagina === "" && pest === "sonido"
  readonly property bool enRapido: e.pagina === "" && pest === "rapido"
  property var disp: ({})
  property string respuesta: ""
  // El color de cada modo, de los del tema (como en Núcleo Bar): foco el acento, juego el rojo de
  // urgencia, llamada el del texto y relax el ámbar de aviso; los propios, el segundo acento.
  function colorModo(id) {
    if (id === "foco") return acento
    if (id === "juego") return raiz.rojo
    if (id === "llamada") return c.texto
    if (id === "relax") return raiz.ambar
    if (id === "") return c.tenue
    return c.acento2 || acento
  }
  function cambiarPestana(paso) {
    var ids = pestanas.map(function(x) { return x[0] })
    control.pestana(ids[(ids.indexOf(pest) + paso + ids.length) % ids.length])
  }
  onPestChanged: { respuesta = ""; if (pest === "rapido") disp = modos.dispositivos() }
  Component.onCompleted: disp = modos.dispositivos()
  width: 380
  readonly property real colchon: enRapido ? 18 : 16
  height: cuerpo.height + 2 * colchon + pie.height
  focus: true
  Keys.onEscapePressed: if (e.pagina !== "") control.pagina(""); else control.cerrar()
  Keys.onTabPressed: function(k) { if (k.modifiers & Qt.ControlModifier) cambiarPestana(1); else k.accepted = false }
  Keys.onBacktabPressed: function(k) { if (k.modifiers & Qt.ControlModifier) cambiarPestana(-1); else k.accepted = false }
  Accessible.role: Accessible.Dialog
  Accessible.name: "Panel de control"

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

  // ---------- piezas ----------
  component Texto: Text {
    color: raiz.c.texto
    font.family: raiz.letra
    font.pixelSize: 13; font.variableAxes: ({ "opsz": 10.5 })
    textFormat: Text.PlainText
    elide: Text.ElideRight
  }
  component Glifo: Text {
    font.family: "Segoe Fluent Icons"
    font.pixelSize: 16; font.variableAxes: ({ "opsz": 10.5 })
    color: raiz.c.texto
  }
  // Iconos 2.1: cada glifo en su insignia, un cuadrado redondeado teñido de su color (o del acento),
  // como los ajustes de Windows 11. Encendida: lleno del color y el glifo en contraste.
  component Insignia: Rectangle {
    id: ins
    property string glifo
    property color marca: raiz.acento
    property bool llena: false
    property real lado: 28
    width: lado; height: lado
    radius: raiz.t.pixelado ? 0 : Math.round(lado * 0.3)
    color: llena ? marca : Qt.rgba(marca.r, marca.g, marca.b, 0.16)
    border.width: llena ? 0 : 1
    border.color: Qt.rgba(marca.r, marca.g, marca.b, 0.22)
    Behavior on color { ColorAnimation { duration: 140 } }
    Text {
      anchors.centerIn: parent
      text: ins.glifo
      font.family: "Segoe Fluent Icons"
      font.pixelSize: Math.round(ins.lado * 0.5); font.variableAxes: ({ "opsz": (Math.round(ins.lado * 0.5)) >= 20 ? 36 : (Math.round(ins.lado * 0.5)) > 12 ? 10.5 : 8 })
      color: ins.llena ? (Qt.lighter(ins.marca, 1.0).hslLightness > 0.6 ? "#000000" : "#FFFFFF") : ins.marca
    }
  }
  // Una tarjeta que se enciende y apaga; con `flecha`, abre su página.
  component Tarjeta: Rectangle {
    id: tj
    property string glifo
    property string titulo
    property string detalle
    property bool encendida
    property bool ocupada
    property string flecha: ""
    signal pulsar()
    signal abrir()
    height: 60
    // 2.3, Fluent: como los botones de los ajustes rápidos de Windows 11; encendida, del acento.
    radius: raiz.r2
    color: encendida ? (zt.containsMouse ? Qt.lighter(raiz.acento, 1.08) : raiz.acento) : zt.containsMouse ? raiz.velo(0.1) : raiz.velo(0.06)
    border.width: activeFocus ? 2 : 1
    border.color: activeFocus ? raiz.c.texto : encendida ? Qt.darker(raiz.acento, 1.08) : raiz.velo(0.08)
    opacity: ocupada ? 0.6 : 1
    activeFocusOnTab: true
    Accessible.role: Accessible.CheckBox
    Accessible.name: titulo + (detalle ? ", " + detalle : "")
    Accessible.checked: encendida
    Accessible.onToggleAction: tj.pulsar()
    Keys.onReturnPressed: tj.pulsar()
    Keys.onSpacePressed: tj.pulsar()
    Keys.onRightPressed: if (tj.flecha !== "") tj.abrir()
    Behavior on color { ColorAnimation { duration: 140 } }
    MouseArea { id: zt; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tj.pulsar() }
    Onda { anchors.fill: parent; radius: tj.radius; pulsado: zt.pressed; color: tj.encendida ? raiz.sobreAcento : raiz.c.texto }
    Glifo {           // 2.3: el glifo solo, sin su caja (como en Windows 11)
      x: tj.estrecha ? 14 : 16; anchors.verticalCenter: parent.verticalCenter
      text: tj.glifo; font.pixelSize: 16
      color: tj.encendida ? raiz.sobreAcento : raiz.c.texto
    }
    // Con letras anchas (la monoespaciada de Tokyo), el texto se encoge un poco antes de cortarse:
    // «Enfoque» cabe entero y del nombre del Wi-Fi se ve más. Más estrecha, la insignia se acerca.
    readonly property bool estrecha: width < 140
    Column {
      x: tj.estrecha ? 42 : 46; anchors.verticalCenter: parent.verticalCenter
      width: parent.width - x - (tj.flecha !== "" ? 34 : tj.estrecha ? 6 : 10)
      Texto { width: parent.width; text: tj.titulo; font.bold: false; font.pixelSize: 13; font.variableAxes: ({ "opsz": 10.5 }); color: tj.encendida ? raiz.sobreAcento : raiz.c.texto
              fontSizeMode: Text.HorizontalFit; minimumPixelSize: 10 }
      Texto { width: parent.width; visible: text !== ""; text: tj.detalle; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); color: tj.encendida ? raiz.sobreAcento : raiz.c.tenue; opacity: tj.encendida ? 0.85 : 1
              fontSizeMode: Text.HorizontalFit; minimumPixelSize: 9 }
    }
    Rectangle {
      visible: tj.flecha !== ""
      anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
      width: 30
      color: zf.containsMouse ? Qt.rgba(0, 0, 0, 0.12) : "transparent"
      radius: tj.radius
      Glifo { anchors.centerIn: parent; text: ""; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); color: tj.encendida ? raiz.sobreAcento : raiz.c.tenue }
      MouseArea { id: zf; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tj.abrir() }
      Accessible.role: Accessible.Button
      Accessible.name: "Más de " + tj.titulo
    }
  }
  // Un deslizador 0-100: arrastrar, clic, rueda o flechas.
  component Deslizador: Item {
    id: dz
    property string glifo
    property int valor: 0
    property string nombre
    signal mover(int v)
    signal glifoPulsado()
    property string icono: ""          // en vez del glifo, la imagen de un programa (el mezclador)
    property bool sinCifra: false      // 2.3: sin el porcentaje (los ajustes rápidos, como Windows 11)
    property color marca: raiz.acento
    // 2.3, Fluent: como el de Windows 11. El icono a la izquierda (clic: lo suyo, silenciar...), una pista
    // fina con lo hecho en el acento y su bolita, y el porcentaje a la derecha. Arrastrar, clic, rueda o flechas.
    height: 40
    activeFocusOnTab: true
    Accessible.role: Accessible.Slider
    Accessible.name: nombre + " " + valor + " %"
    Keys.onLeftPressed: dz.mover(Math.max(0, valor - 5))
    Keys.onRightPressed: dz.mover(Math.min(100, valor + 5))
    readonly property real rad: raiz.t.pixelado ? 0 : height / 2
    property real visto: valor
    Behavior on visto { enabled: barra.mover && !zd.pressed; NumberAnimation { duration: 220; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0, 1, 1, 1] } }
    Rectangle {          // el foco del teclado, alrededor de todo
      anchors.fill: parent
      visible: dz.activeFocus
      radius: raiz.r2
      color: "transparent"
      border.width: 2; border.color: raiz.c.texto
    }
    Rectangle {          // donde se pulsa el icono
      x: 2; width: 36; height: 36; anchors.verticalCenter: parent.verticalCenter
      radius: raiz.r2
      color: zd.enIconoEncima ? raiz.velo(0.1) : "transparent"
    }
    Item {
      id: pista
      x: 48; width: parent.width - x - (dz.sinCifra ? 12 : 66); height: parent.height
      readonly property real lleno: width * dz.visto / 100
      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width; height: 4; radius: raiz.t.pixelado ? 0 : 2
        color: raiz.velo(0.22)
      }
      Rectangle {          // lo hecho
        anchors.verticalCenter: parent.verticalCenter
        width: pista.lleno; height: 4; radius: raiz.t.pixelado ? 0 : 2
        color: dz.marca
        opacity: dz.valor === 0 ? 0.35 : 1
      }
      Rectangle {          // la bolita: un aro del color del menú con su punto del acento
        x: pista.lleno - width / 2; anchors.verticalCenter: parent.verticalCenter
        width: 20; height: 20; radius: raiz.t.pixelado ? 0 : 10
        color: Qt.rgba(raiz.fondo.r, raiz.fondo.g, raiz.fondo.b, 1)
        border.width: 1; border.color: raiz.velo(0.16)
        Rectangle {
          anchors.centerIn: parent
          property real l: zd.pressed ? 8 : zd.containsMouse ? 14 : 12
          Behavior on l { enabled: barra.mover; NumberAnimation { duration: 150; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0, 1, 1, 1] } }
          width: l; height: l; radius: raiz.t.pixelado ? 0 : l / 2
          color: dz.marca
        }
      }
    }
    Glifo {
      visible: dz.icono === ""
      x: 10; anchors.verticalCenter: parent.verticalCenter
      text: dz.glifo; font.pixelSize: 16
      color: raiz.c.texto
    }
    Image {
      visible: dz.icono !== ""
      x: 10; anchors.verticalCenter: parent.verticalCenter
      width: 20; height: 20; sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
      source: dz.icono; smooth: true; mipmap: true
      opacity: dz.valor === 0 ? 0.45 : 1
    }
    Texto { visible: !dz.sinCifra; anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter
            text: dz.valor + " %"; color: raiz.c.tenue
            font.pixelSize: 12; font.bold: false; font.variableAxes: ({ "opsz": 8 }); font.features: { "tnum": 1 } }
    MouseArea {
      id: zd
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      property bool enIcono: false
      readonly property bool enIconoEncima: containsMouse && mouseX < 40
      function en(x) { return Math.round(Math.max(0, Math.min(1, (x - pista.x) / pista.width)) * 100) }
      onPressed: function(m) { enIcono = m.x < 40; if (!enIcono) dz.mover(en(m.x)) }
      onPositionChanged: function(m) { if (pressed && !enIcono) dz.mover(en(m.x)) }
      onClicked: function(m) { if (enIcono) dz.glifoPulsado() }
      onWheel: function(w) { dz.mover(Math.max(0, Math.min(100, dz.valor + (w.angleDelta.y > 0 ? 5 : -5)))) }
    }
  }
  // 2.3: un botón de los ajustes rápidos, como los de Windows 11: el cuadro con su icono (encendido, del
  // acento) y el nombre debajo. `conMas`: al pasar el ratón, una flecha a la derecha abre lo suyo.
  component Boton: Item {
    id: bo
    property string glifo
    property string nombre
    property string detalle
    property bool encendido
    property bool ocupado
    property bool conMas: false
    signal pulsar()
    signal mas()
    width: (cuerpo.width - 20) / 3; height: 50 + 6 + 16
    Rectangle {
      id: cuadro
      width: parent.width; height: 50
      radius: raiz.r2
      color: bo.encendido ? (zb.pressed ? Qt.darker(raiz.acento, 1.08) : zb.containsMouse ? Qt.lighter(raiz.acento, 1.08) : raiz.acento)
             : zb.pressed ? raiz.velo(0.04) : zb.containsMouse ? raiz.velo(0.1) : raiz.velo(0.06)
      border.width: bo.activeFocus ? 2 : 1
      border.color: bo.activeFocus ? raiz.c.texto : bo.encendido ? Qt.darker(raiz.acento, 1.08) : raiz.velo(0.08)
      opacity: bo.ocupado ? 0.6 : 1
      Behavior on color { ColorAnimation { duration: 150 } }
      Glifo { anchors.centerIn: parent; text: bo.glifo; font.pixelSize: 16; color: bo.encendido ? raiz.sobreAcento : raiz.c.texto }
      MouseArea { id: zb; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bo.pulsar() }
      Rectangle {          // la flecha de «más»
        visible: bo.conMas && (zb.containsMouse || zm2.containsMouse)
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom; margins: 1 }
        width: 22
        topRightRadius: Math.max(0, raiz.r2 - 1); bottomRightRadius: topRightRadius
        color: zm2.containsMouse ? Qt.rgba(0, 0, 0, 0.14) : "transparent"
        Rectangle { width: 1; height: parent.height - 16; anchors.verticalCenter: parent.verticalCenter
                    color: bo.encendido ? Qt.rgba(0, 0, 0, 0.18) : raiz.velo(0.12) }
        Glifo { anchors.centerIn: parent; text: "\uE76C"; font.pixelSize: 10; font.variableAxes: ({ "opsz": 8 })
                color: bo.encendido ? raiz.sobreAcento : raiz.c.tenue }
        MouseArea { id: zm2; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bo.mas() }
      }
    }
    Texto {
      y: 56; width: parent.width
      horizontalAlignment: Text.AlignHCenter
      text: bo.nombre; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 })
    }
    activeFocusOnTab: true
    Accessible.role: Accessible.CheckBox
    Accessible.name: nombre + (detalle ? ", " + detalle : "")
    Accessible.checked: encendido
    Accessible.onToggleAction: bo.pulsar()
    Keys.onReturnPressed: bo.pulsar()
    Keys.onSpacePressed: bo.pulsar()
    Keys.onRightPressed: function(k) { if (bo.conMas) bo.mas(); else k.accepted = false }
  }
  // Un botón de solo icono (32 × 32), como los del pie de los ajustes rápidos.
  component BotonGlifo: Rectangle {
    id: bgl
    property string glifo
    property string nombre
    property real tam: 13
    signal pulsar()
    width: 32; height: 32; radius: raiz.r2
    color: zbg.pressed ? raiz.velo(0.05) : zbg.containsMouse ? raiz.velo(0.1) : "transparent"
    border.width: activeFocus ? 2 : 0; border.color: raiz.c.texto
    activeFocusOnTab: true
    Accessible.role: Accessible.Button; Accessible.name: nombre
    Accessible.onPressAction: bgl.pulsar()
    Keys.onReturnPressed: bgl.pulsar()
    Keys.onSpacePressed: bgl.pulsar()
    Glifo { anchors.centerIn: parent; text: bgl.glifo; font.pixelSize: bgl.tam }
    MouseArea { id: zbg; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bgl.pulsar() }
  }
  // Una fila pulsable (listas de redes y dispositivos, y el estilo «lista»).
  component Fila: Rectangle {
    id: fl
    property string glifo
    property string texto
    property string derecha
    property bool marcada
    property bool interruptor: false
    property bool encendida: false
    signal pulsar()
    width: parent ? parent.width : 300
    height: 42
    radius: raiz.pil(height)
    color: marcada ? Qt.rgba(raiz.acento.r, raiz.acento.g, raiz.acento.b, 0.18) : zfl.containsMouse || activeFocus ? raiz.velo(0.1) : "transparent"
    border.width: activeFocus ? 2 : marcada ? 1 : 0
    border.color: activeFocus ? raiz.c.texto : raiz.acento
    activeFocusOnTab: true
    Accessible.role: interruptor ? Accessible.CheckBox : Accessible.Button
    Accessible.name: texto + (derecha ? ", " + derecha : "") + (marcada ? ", elegido" : "")
    Accessible.checked: encendida
    Accessible.onPressAction: fl.pulsar()
    Keys.onReturnPressed: fl.pulsar()
    Keys.onSpacePressed: fl.pulsar()
    MouseArea { id: zfl; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: fl.pulsar() }
    Onda { anchors.fill: parent; radius: parent.radius; pulsado: zfl.pressed; color: raiz.c.texto }
    Insignia { visible: fl.glifo !== ""; x: 8; anchors.verticalCenter: parent.verticalCenter; glifo: fl.glifo; lado: 26
               marca: fl.marcada ? raiz.acento : raiz.c.texto }
    Texto {
      x: fl.glifo !== "" ? 44 : 12; anchors.verticalCenter: parent.verticalCenter
      width: parent.width - x - derechaT.implicitWidth - (fl.interruptor ? 52 : 18)
      text: (fl.marcada ? "✓  " : "") + fl.texto; font.bold: fl.marcada
    }
    Texto { id: derechaT; visible: !fl.interruptor; anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; text: fl.derecha; color: raiz.c.tenue; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }) }
    Rectangle {          // el interruptor
      visible: fl.interruptor
      anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
      width: 38; height: 20; radius: raiz.t.pixelado ? 0 : 10
      color: fl.encendida ? raiz.acento : "transparent"
      border.width: fl.encendida ? 0 : 1.5; border.color: raiz.c.tenue
      Rectangle {
        width: 12; height: 12; radius: raiz.t.pixelado ? 0 : 6
        anchors.verticalCenter: parent.verticalCenter
        x: fl.encendida ? parent.width - width - 4 : 4
        color: fl.encendida ? raiz.sobreAcento : raiz.c.tenue
        Behavior on x { NumberAnimation { duration: 120 } }
      }
    }
  }
  component Titulo: Item {
    property string texto
    signal volver()
    width: parent ? parent.width : 300
    height: 34
    Rectangle {
      width: 30; height: 30; radius: raiz.pil(height); anchors.verticalCenter: parent.verticalCenter
      color: zv.containsMouse || activeFocus ? raiz.velo(0.12) : "transparent"
      activeFocusOnTab: true
      Accessible.role: Accessible.Button; Accessible.name: "Volver"
      Keys.onReturnPressed: parent.volver()
      Glifo { anchors.centerIn: parent; text: ""; font.pixelSize: 13; font.variableAxes: ({ "opsz": 10.5 }) }
      MouseArea { id: zv; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.parent.volver() }
    }
    Texto { x: 40; anchors.verticalCenter: parent.verticalCenter; text: parent.texto; font.bold: true; font.pixelSize: 14; font.variableAxes: ({ "opsz": 10.5 }) }
  }
  // 2.3, Fluent: los títulos de sección, en minúscula y negrita (como en Windows 11).
  component Seccion: Texto { text: ""; color: raiz.c.texto; font.pixelSize: 13; font.variableAxes: ({ "opsz": 10.5 }); font.bold: true }

  // ---------- textos de estado ----------
  readonly property var redActual: { for (var i = 0; i < e.redes.length; i++) if (e.redes[i].conectada) return e.redes[i]; return null }
  readonly property string textoWifi: !e.wifi ? "Apagado" : redActual ? redActual.ssid : "Sin conectar"
  readonly property var salida: { for (var i = 0; i < e.salidas.length; i++) if (e.salidas[i].predeterminado) return e.salidas[i]; return null }
  readonly property var entrada: { for (var i = 0; i < e.entradas.length; i++) if (e.entradas[i].predeterminado) return e.entradas[i]; return null }
  function corto(n) { var i = n.indexOf(" ("); return i > 0 ? n.substring(0, i) : n }
  // El nombre que distingue un dispositivo: «Micrófono (HyperX Cloud)» → «HyperX Cloud», que «Micrófono»
  // ya lo dice la sección; los demás, como corto().
  function distintivo(n) {
    var c = corto(n), i = n.indexOf(" (")
    if (i > 0 && /^(micr[oó]fono|microphone|altavoces|speakers|auriculares|headphones)$/i.test(c))
      return n.substring(i + 2).replace(/\)$/, "")
    return c
  }
  function tiempo(s) { s = Math.max(0, Math.round(s)); return Math.floor(s / 60) + ":" + ("0" + s % 60).slice(-2) }

  // Un modo: su icono y su nombre; el activo, lleno de su color.
  component Chip: Rectangle {
    id: ch
    property string glifo
    property string texto
    property color marca: raiz.acento
    property bool activo
    property bool tenue: false
    // Un interruptor (los automáticos): encendido, se tiñe de su color con una marca, sin llenarse,
    // para no confundirse con el modo que está puesto.
    property bool suave: false
    readonly property bool lleno: activo && !suave
    signal pulsar()
    signal derecho()
    width: chF.implicitWidth + 20; height: 30
    radius: raiz.t.pixelado ? 0 : 15
    color: lleno ? marca : activo ? Qt.rgba(marca.r, marca.g, marca.b, zch.containsMouse ? 0.28 : 0.2)
         : zch.containsMouse || activeFocus ? raiz.velo(0.14) : raiz.velo(0.07)
    border.width: activeFocus ? 2 : lleno ? 0 : 1
    border.color: activeFocus ? raiz.c.texto : Qt.rgba(marca.r, marca.g, marca.b, tenue ? 0.25 : activo ? 0.9 : 0.55)
    readonly property color sobre: Qt.lighter(marca, 1.0).hslLightness > 0.6 ? "#000000" : "#FFFFFF"
    activeFocusOnTab: true
    Accessible.role: suave ? Accessible.CheckBox : Accessible.Button
    Accessible.checked: suave && activo
    Accessible.name: texto + (activo && !suave ? ", activo" : "")
    Keys.onReturnPressed: ch.pulsar()
    Keys.onSpacePressed: ch.pulsar()
    Keys.onMenuPressed: ch.derecho()
    Row {
      id: chF
      anchors.centerIn: parent
      spacing: 6
      Glifo { visible: ch.glifo !== ""; text: ch.glifo; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); color: ch.lleno ? ch.sobre : ch.marca; anchors.verticalCenter: parent.verticalCenter }
      Texto { text: ch.texto; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); font.bold: ch.activo; color: ch.lleno ? ch.sobre : raiz.c.texto; anchors.verticalCenter: parent.verticalCenter }
      Glifo { visible: ch.suave && ch.activo; text: "\uE73E"; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); color: ch.marca; anchors.verticalCenter: parent.verticalCenter }
    }
    MouseArea {
      id: zch; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
      acceptedButtons: Qt.LeftButton | Qt.RightButton
      onClicked: function(ev) { if (ev.button === Qt.RightButton) ch.derecho(); else ch.pulsar() }
    }
  }
  // Una cifra con su nombre debajo (la carga, lo de hoy).
  component Cifra: Rectangle {
    property string valor
    property string nombre
    property color marca: raiz.c.texto
    height: 46; radius: raiz.pil(height)
    color: raiz.velo(0.07)
    Column {
      anchors.centerIn: parent
      Texto { anchors.horizontalCenter: parent.horizontalCenter; text: parent.parent.valor; font.bold: true; font.pixelSize: 15; font.variableAxes: ({ "opsz": 10.5 }); color: parent.parent.marca }
      Texto { anchors.horizontalCenter: parent.horizontalCenter; text: parent.parent.nombre; font.pixelSize: 10; font.variableAxes: ({ "opsz": 8 }); color: raiz.c.tenue }
    }
  }

  // El modo que se está creando o cambiando (página «modo»).
  property var borrador: ({})
  function editar(mm) {
    borrador = mm ? Object.assign({}, mm) : { id: "", nombre: "", glifo: raiz.m.glifosPropios[0], perfil: "", no_molestar: false, despierto: false, tema: "" }
    control.pagina("modo")
  }
  function poner(k, v) { var b = Object.assign({}, borrador); b[k] = v; borrador = b }
  function nombreTema(id) { var l = raiz.m.temas || []; for (var i = 0; i < l.length; i++) if (l[i][0] === id) return l[i][1]; return "El de siempre" }
  function siguienteTema(id) {
    var l = [""].concat((raiz.m.temas || []).map(function(x) { return x[0] }))
    return l[(l.indexOf(id) + 1) % l.length]
  }
  function reloj(s) { s = Math.max(0, Math.round(s)); return Math.floor(s / 60) + ":" + ("0" + s % 60).slice(-2) }

  Column {
    id: cuerpo
    objectName: "escalon"          // 2.2: sus filas entran escalonadas (barra/emergente.py)
    x: raiz.colchon; y: raiz.colchon
    width: raiz.width - 2 * raiz.colchon
    spacing: raiz.enRapido ? 16 : 12

    // ======== las pestañas ========
    // Un control segmentado: un carril y la pestaña elegida, una pieza llena encima.
    Rectangle {
      visible: raiz.e.pagina === "" && !raiz.enRapido
      width: parent.width; height: 38
      radius: raiz.pil(height)
      color: raiz.velo(0.06)
      border.width: 1; border.color: raiz.velo(0.06)
    Row {
      x: 3; y: 3
      width: parent.width - 6
      spacing: 0
      Repeater {
        model: raiz.pestanas
        Rectangle {
          readonly property bool elegida: raiz.pest === modelData[0]
          width: (cuerpo.width - 6) / 4; height: 32
          radius: raiz.pil(height)
          color: elegida ? raiz.velo(0.12) : zp.containsMouse || activeFocus ? raiz.velo(0.07) : "transparent"
          Behavior on color { ColorAnimation { duration: 120 } }
          border.width: activeFocus ? 2 : 0; border.color: raiz.c.texto
          activeFocusOnTab: true
          Accessible.role: Accessible.PageTab
          Accessible.name: modelData[1] + (elegida ? ", elegida" : "")
          Keys.onReturnPressed: control.pestana(modelData[0])
          Keys.onSpacePressed: control.pestana(modelData[0])
          Row {
            anchors.centerIn: parent
            spacing: 5
            Glifo { text: modelData[2]; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); color: parent.parent.elegida ? raiz.acento : raiz.c.tenue; anchors.verticalCenter: parent.verticalCenter }
            Texto { text: modelData[1]; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); font.bold: parent.parent.elegida; color: parent.parent.elegida ? raiz.c.texto : raiz.c.tenue; anchors.verticalCenter: parent.verticalCenter }
          }
          MouseArea { id: zp; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: control.pestana(modelData[0]) }
        }
      }
    }
    }

    // ======== Modos: los modos y el Turbo ========
    Item {
      visible: raiz.portada
      width: parent.width; height: 14
      Seccion { text: "Modo"; anchors.verticalCenter: parent.verticalCenter }
      Texto {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        text: raiz.m.fuente ? "Automático: " + raiz.m.nombre : raiz.m.nombrePerfil
        font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); color: raiz.c.tenue
      }
    }
    Flow {
      visible: raiz.portada
      width: parent.width
      spacing: 6
      Repeater {
        model: [["", "Estándar"], ["foco", "Foco"], ["juego", "Juego"], ["llamada", "Llamada"], ["relax", "Relax"]]
        Chip {
          glifo: ({ "": "\uE80F", foco: "\uE916", juego: "\uE7FC", llamada: "\uE717", relax: "\uE708" })[modelData[0]]
          texto: modelData[1]; marca: raiz.colorModo(modelData[0]); activo: raiz.m.activo === modelData[0]
          onPulsar: modos.aplicar(modelData[0])
        }
      }
      Repeater {
        model: raiz.m.propios || []
        Chip {
          glifo: modelData.glifo; texto: modelData.nombre; marca: raiz.colorModo(modelData.id); activo: raiz.m.activo === modelData.id
          onPulsar: modos.alternar(modelData.id)
          onDerecho: raiz.editar(modelData)
        }
      }
      Chip {
        visible: (raiz.m.propios || []).length < 8
        glifo: "\uE710"; texto: "Nuevo"; tenue: true; marca: raiz.c.tenue
        onPulsar: raiz.editar(null)
      }
    }
    Texto {
      visible: raiz.portada && (raiz.m.propios || []).length > 0
      width: parent.width; text: "Clic derecho en un modo tuyo: cambiarlo o borrarlo"; font.pixelSize: 10; font.variableAxes: ({ "opsz": 8 }); color: raiz.c.tenue
    }
    Rectangle {          // el Turbo
      visible: raiz.portada
      width: parent.width; height: 52
      radius: raiz.pil(height)
      readonly property color rojo: raiz.rojo
      color: raiz.m.turbo ? Qt.rgba(rojo.r, rojo.g, rojo.b, 0.16) : raiz.velo(0.07)
      border.width: raiz.m.turbo ? 1 : 0; border.color: rojo
      Rectangle {        // lo que le queda
        visible: raiz.m.turbo && raiz.m.turboQueda >= 0
        x: 1; y: parent.height - 3; height: 2
        width: Math.max(0, (parent.width - 2) * raiz.m.turboParte)
        color: parent.rojo
      }
      Insignia { x: 12; anchors.verticalCenter: parent.verticalCenter; glifo: "\uEC4A"; marca: parent.rojo; llena: raiz.m.turbo; lado: 30 }
      Column {
        x: 50; anchors.verticalCenter: parent.verticalCenter
        width: parent.width - x - chipTurbo.width - 70          // sin pisar la duración ni el interruptor
        Texto { width: parent.width; text: "Turbo"; font.bold: true }
        Texto {
          width: parent.width
          font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); color: raiz.c.tenue
          // Cortas: al lado de la duración y el interruptor no cabía «Máximo rendimiento, luego tu plan».
          text: raiz.m.turbo ? (raiz.m.turboQueda >= 0 ? "Quedan " + raiz.reloj(raiz.m.turboQueda) + ", luego tu plan" : "Hasta que lo quites")
                             : "A tope, luego tu plan"
        }
      }
      Chip {
        id: chipTurbo
        anchors { right: interruptorTurbo.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        height: 26
        texto: raiz.m.turboMinutos > 0 ? raiz.m.turboMinutos + " min" : "Sin límite"; tenue: true; marca: raiz.c.tenue
        onPulsar: modos.ciclar_turbo()
        Accessible.name: "Duración del Turbo: " + texto + ". Pulsar para cambiarla"
      }
      Rectangle {
        id: interruptorTurbo
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        width: 38; height: 20; radius: raiz.t.pixelado ? 0 : 10
        color: raiz.m.turbo ? parent.rojo : "transparent"
        border.width: raiz.m.turbo ? 0 : 1.5; border.color: raiz.c.tenue
        activeFocusOnTab: true
        Accessible.role: Accessible.CheckBox; Accessible.name: "Turbo"; Accessible.checked: raiz.m.turbo
        Keys.onReturnPressed: modos.alternar_turbo()
        Keys.onSpacePressed: modos.alternar_turbo()
        Rectangle {
          width: 12; height: 12; radius: raiz.t.pixelado ? 0 : 6
          anchors.verticalCenter: parent.verticalCenter
          x: raiz.m.turbo ? parent.width - width - 4 : 4
          color: raiz.m.turbo ? "#FFFFFF" : raiz.c.tenue
          Behavior on x { NumberAnimation { duration: 120 } }
        }
        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: modos.alternar_turbo() }
      }
    }
    Rectangle { visible: raiz.portada; width: parent.width; height: 1; color: raiz.velo(0.1) }

    // ======== Sonido: el volumen, grande ========
    Rectangle {
      visible: raiz.enSonido
      width: parent.width; height: 84; radius: raiz.pil(height)
      color: raiz.velo(0.06)
      border.width: 1; border.color: raiz.velo(0.08)
      Item {
        x: 14; y: 10; width: parent.width - 28; height: 18
        Texto { anchors.verticalCenter: parent.verticalCenter; text: raiz.e.silencio ? "Volumen · silenciado" : "Volumen"; font.bold: true }
        // La salida ya va en la fila de debajo: aquí, silenciar o devolver el sonido de un clic.
        Texto {
          anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
          text: !raiz.salida ? "Sin salida de sonido" : raiz.e.silencio ? "Activar sonido" : "Silenciar"
          color: raiz.salida ? raiz.acento : raiz.c.tenue; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 })
          Accessible.role: raiz.salida ? Accessible.Button : Accessible.StaticText; Accessible.name: text
          MouseArea {
            enabled: !!raiz.salida
            anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor
            onClicked: control.silenciar()
          }
        }
      }
      Deslizador {
        x: 10; y: 38; width: parent.width - 24
        glifo: raiz.e.silencio || raiz.e.volumen === 0 ? "\uE74F" : raiz.e.volumen < 34 ? "\uE993" : raiz.e.volumen < 67 ? "\uE994" : "\uE995"
        nombre: "Volumen"
        valor: raiz.e.volumen
        marca: raiz.e.silencio ? raiz.c.tenue : raiz.acento
        onMover: function(v) { control.poner_volumen(v) }
        onGlifoPulsado: control.silenciar()
      }
    }
    Fila {
      visible: raiz.enSonido
      glifo: "\uE7F5"; texto: raiz.salida ? raiz.distintivo(raiz.salida.nombre) : "Elegir la salida"
      derecha: (raiz.e.salidas.length > 1 ? raiz.e.salidas.length + " salidas" : "") + "  ›"
      onPulsar: control.pagina("sonido")
    }
    // El mezclador (2.1): cada programa con sonido abierto, con su icono y su volumen; los que suenan,
    // primero y con un punto. Clic en el icono: silenciarlo o devolverlo a la mitad.
    Item {
      visible: raiz.enSonido
      width: parent.width; height: 16
      Seccion { anchors.verticalCenter: parent.verticalCenter; text: "Mezclador" }
      Texto {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        text: "Más  ›"; color: raiz.acento; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 })
        MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: control.abrir("ms-settings:apps-volume") }
      }
    }
    Column {
      visible: raiz.enSonido
      width: parent.width
      spacing: 4
      Repeater {
        model: raiz.e.apps || []
        Item {
          id: filaApp
          width: cuerpo.width; height: 52
          Deslizador {
            id: dzApp
            y: 12; width: parent.width
            icono: modelData.icono || ""; glifo: "\uE8D6"
            nombre: "Volumen de " + modelData.nombre
            valor: modelData.nivel
            marca: modelData.nivel === 0 ? raiz.c.tenue : raiz.acento
            onMover: function(v) { control.poner_volumen_app(modelData.exe, v) }
            onGlifoPulsado: control.poner_volumen_app(modelData.exe, modelData.nivel > 0 ? 0 : 50)
          }
          // 2.3: el nombre del programa encima de su pista (y un punto si suena), como el mezclador de Windows 11.
          Row {
            x: 48; y: 2
            spacing: 6
            readonly property color tinta: raiz.c.tenue
            Texto { width: Math.min(implicitWidth, cuerpo.width - 130); text: modelData.nombre; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); color: parent.tinta }
            Rectangle { visible: modelData.suena; anchors.verticalCenter: parent.verticalCenter; width: 6; height: 6; radius: 3; color: parent.tinta }
          }
        }
      }
      Texto {
        visible: (raiz.e.apps || []).length === 0
        width: parent.width; leftPadding: 4
        text: "Ningún programa tiene el sonido abierto."; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); color: raiz.c.tenue
      }
    }
    Item {
      visible: raiz.enSonido && raiz.e.entradas.length > 0
      width: parent.width; height: 16
      Seccion { anchors.verticalCenter: parent.verticalCenter; text: "Micrófono" }
      Texto {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 110; horizontalAlignment: Text.AlignRight
        text: raiz.entrada ? raiz.distintivo(raiz.entrada.nombre) : ""; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); color: raiz.c.tenue; elide: Text.ElideRight
      }
    }
    Deslizador {
      visible: raiz.enSonido && raiz.e.entradas.length > 0
      width: parent.width
      glifo: raiz.e.microSilencio ? "\uF781" : "\uE720"
      nombre: "Micrófono"
      valor: raiz.e.micro
      marca: raiz.e.microSilencio ? raiz.c.tenue : raiz.acento
      onMover: function(v) { control.poner_micro(v) }
      onGlifoPulsado: control.silenciar_micro()
    }
    Texto {
      width: parent.width; leftPadding: 42
      // Quién lo está usando ahora (los mismos que enciende el punto naranja de la barra).
      visible: raiz.enSonido && raiz.e.entradas.length > 0 && (raiz.e.microSilencio || (raiz.e.grabando || []).length > 0)
      text: raiz.e.microSilencio ? "Silenciado" : "En uso: " + (raiz.e.grabando || []).join(", ")
      font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); color: raiz.e.microSilencio ? raiz.c.tenue : (raiz.c.atencion || "#E8912D")
    }
    // ======== Sonido: la música ========
    Rectangle {
      visible: raiz.enSonido && !!raiz.cancion.titulo
      width: parent.width; height: 72
      radius: raiz.pil(height)
      color: raiz.velo(0.07)
      Image {
        id: tapa
        x: 10; anchors.verticalCenter: parent.verticalCenter
        width: 52; height: 52
        source: raiz.cancion.portada || ""
        sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
        fillMode: Image.PreserveAspectCrop
        visible: source != ""
      }
      Rectangle { visible: !tapa.visible; x: 10; anchors.verticalCenter: parent.verticalCenter; width: 52; height: 52; radius: raiz.pil(height); color: raiz.velo(0.1)
                  Glifo { anchors.centerIn: parent; text: ""; color: raiz.c.tenue } }
      Column {
        x: 74; anchors.verticalCenter: parent.verticalCenter
        width: parent.width - x - 104
        spacing: 1
        Texto { width: parent.width; text: raiz.cancion.titulo || ""; font.bold: true; font.pixelSize: 13; font.variableAxes: ({ "opsz": 10.5 }) }
        Texto { width: parent.width; text: raiz.cancion.artista || ""; color: raiz.c.tenue; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }) }
      }
      Row {
        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 2
        Repeater {
          model: [["anterior", "", "Anterior"], ["pausa", raiz.cancion.sonando ? "" : "", "Pausa o seguir"], ["siguiente", "", "Siguiente"]]
          Rectangle {
            width: 30; height: 30; radius: raiz.t.pixelado ? 0 : 15
            color: zm.containsMouse || activeFocus ? raiz.velo(0.14) : "transparent"
            activeFocusOnTab: true
            Accessible.role: Accessible.Button; Accessible.name: modelData[2]
            Keys.onReturnPressed: control.musica(modelData[0])
            Glifo { anchors.centerIn: parent; text: modelData[1]; font.pixelSize: 13; font.variableAxes: ({ "opsz": 10.5 }) }
            MouseArea { id: zm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: control.musica(modelData[0]) }
          }
        }
      }
    }

    // ======== Rápido (2.3): como los ajustes rápidos de Windows 11 ========
    // Seis botones: clic, encender o apagar; los de Wi-Fi y Bluetooth, con su flecha (al pasar el ratón) o
    // flecha derecha, abren lo suyo.
    Grid {
      visible: raiz.enRapido
      width: parent.width
      columns: 3; columnSpacing: 10; rowSpacing: 10
      Boton {
        glifo: "\uE701"; nombre: "Wi-Fi"; detalle: raiz.textoWifi; encendido: raiz.e.wifi; ocupado: raiz.e.ocupado === "wifi"
        conMas: true; onPulsar: control.alternar_wifi(); onMas: control.pagina("wifi")
      }
      Boton {
        glifo: "\uE702"; nombre: "Bluetooth"; encendido: raiz.e.bluetooth; ocupado: raiz.e.ocupado === "bluetooth"
        conMas: true; onPulsar: control.alternar_bluetooth(); onMas: control.abrir("ms-settings:bluetooth")
      }
      Boton {
        glifo: "\uE7ED"; nombre: "No molestar"; detalle: "La isla solo avisa de lo importante"; encendido: barra.concentrado
        onPulsar: barra.concentrarse(!barra.concentrado)
      }
      Boton {
        glifo: "\uE708"; nombre: "Luz nocturna"; detalle: "El modo Relax: el tema de noche"; encendido: raiz.m.activo === "relax"
        onPulsar: modos.alternar("relax")
      }
      Boton {
        glifo: "\uE7FC"; nombre: "Modo juego"; encendido: barra.modoJuego
        onPulsar: barra.alternar_juego()
      }
      Boton {
        glifo: "\uE863"; nombre: "Ahorro"; detalle: "Plan Ahorro de energía"; encendido: raiz.m.perfil === "ahorro"
        onPulsar: modos.alternar_ahorro()
      }
    }
    // Rutinas de un toque (2.2): Jugar, Trabajar o Dormir cambian a la vez el modo juego, la concentración,
    // el brillo y el volumen.
    Row {
      visible: raiz.enRapido
      width: parent.width
      spacing: 6
      Repeater {
        model: [["jugar", "\uE7FC", "Jugar", true, false, 100, 70],
                ["trabajar", "\uE821", "Trabajar", false, true, 80, 35],
                ["dormir", "\uE708", "Dormir", false, true, 20, 10]]
        Rectangle {
          id: ru
          readonly property bool activa: raiz.rutina === modelData[0]
          width: (cuerpo.width - 12) / 3; height: 32
          radius: raiz.t.pixelado ? 0 : 16
          color: activa ? raiz.acento : zru.pressed ? raiz.velo(0.04) : zru.containsMouse ? raiz.velo(0.08) : "transparent"
          border.width: activeFocus ? 2 : 1
          border.color: activeFocus ? raiz.c.texto : activa ? raiz.acento : raiz.velo(0.16)
          Behavior on color { ColorAnimation { duration: 150 } }
          activeFocusOnTab: true
          Accessible.role: Accessible.Button
          Accessible.name: "Rutina " + modelData[2]
          Accessible.onPressAction: ru.poner()
          Keys.onReturnPressed: ru.poner()
          Keys.onSpacePressed: ru.poner()
          function poner() {
            if (ru.activa) { raiz.rutina = ""; return }
            raiz.rutina = modelData[0]
            if (barra.modoJuego !== modelData[3]) barra.alternar_juego()
            barra.concentrarse(modelData[4])
            if (raiz.e.conBrillo) control.poner_brillo(modelData[5])
            control.poner_volumen(modelData[6])
          }
          Row {
            anchors.centerIn: parent
            spacing: 6
            Glifo { anchors.verticalCenter: parent.verticalCenter; text: modelData[1]; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 })
                    color: ru.activa ? raiz.sobreAcento : raiz.c.texto }
            Texto { anchors.verticalCenter: parent.verticalCenter; text: modelData[2]; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 })
                    color: ru.activa ? raiz.sobreAcento : raiz.c.texto }
          }
          MouseArea { id: zru; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ru.poner() }
        }
      }
    }
    Deslizador {
      visible: raiz.enRapido && raiz.e.conBrillo
      width: parent.width; sinCifra: true
      glifo: "\uE706"; nombre: "Brillo"
      valor: Math.max(0, raiz.e.brillo)
      onMover: function(v) { control.poner_brillo(v) }
    }
    Item {
      visible: raiz.enRapido
      width: parent.width; height: 40
      Deslizador {
        width: parent.width - 40; sinCifra: true
        glifo: raiz.e.silencio || raiz.e.volumen === 0 ? "\uE74F" : raiz.e.volumen < 34 ? "\uE993" : raiz.e.volumen < 67 ? "\uE994" : "\uE995"
        nombre: "Volumen"
        valor: raiz.e.volumen
        marca: raiz.e.silencio ? raiz.c.tenue : raiz.acento
        onMover: function(v) { control.poner_volumen(v) }
        onGlifoPulsado: control.silenciar()
      }
      BotonGlifo {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        glifo: "\uE7F6"; nombre: "Salida de sonido" + (raiz.salida ? ": " + raiz.corto(raiz.salida.nombre) : "")
        onPulsar: control.pagina("sonido")
      }
    }
    // ======== Modos: la carga y los automáticos ========
    Row {
      id: carga
      visible: raiz.portada
      width: parent.width
      spacing: 6
      // Sin la temperatura de la GPU (el equipo no la da), tres cifras a todo lo ancho en vez de un «–».
      readonly property bool conTemp: raiz.m.gpuTemp >= 0
      readonly property real ancho: (cuerpo.width - (conTemp ? 18 : 12)) / (conTemp ? 4 : 3)
      Repeater {
        model: [["CPU", barra.datos.cpu, 85], ["GPU", barra.datos.gpu, 90], ["RAM", barra.datos.ram, 90]]
        Cifra {
          width: carga.ancho
          valor: modelData[1] >= 0 ? modelData[1] + " %" : "–"; nombre: modelData[0]
          marca: modelData[1] >= modelData[2] ? raiz.rojo : raiz.c.texto
        }
      }
      Cifra {
        visible: carga.conTemp
        width: carga.ancho
        valor: raiz.m.gpuTemp + " °C"; nombre: "GPU °C"
        marca: raiz.m.gpuTemp >= 0 && raiz.m.temperatura > 0 && raiz.m.gpuTemp >= raiz.m.temperatura ? raiz.rojo : raiz.c.texto
      }
    }
    Seccion { visible: raiz.portada; text: "Automáticos" }
    Flow {
      visible: raiz.portada
      width: parent.width
      spacing: 6
      Chip { glifo: "\uE7FC"; texto: "Juego al abrir uno"; marca: raiz.colorModo("juego"); suave: true; activo: raiz.m.auto.juego; onPulsar: modos.poner_auto("juego", !raiz.m.auto.juego) }
      Chip { glifo: "\uE717"; texto: "Llamada con el micro"; marca: raiz.colorModo("llamada"); suave: true; activo: raiz.m.auto.llamada; onPulsar: modos.poner_auto("llamada", !raiz.m.auto.llamada) }
      Chip { glifo: "\uE708"; texto: "Relax de 22 a 6"; marca: raiz.colorModo("relax"); suave: true; activo: raiz.m.auto.relax; onPulsar: modos.poner_auto("relax", !raiz.m.auto.relax) }
      Chip {
        glifo: "\uE7BA"; tenue: true; marca: raiz.c.tenue
        texto: raiz.m.temperatura > 0 ? "Aviso GPU a " + raiz.m.temperatura + " °C" : "Sin aviso de temperatura"
        onPulsar: modos.ciclar_umbral()
      }
    }

    // ======== página: crear o cambiar un modo ========
    Titulo { visible: raiz.e.pagina === "modo"; texto: raiz.borrador.id ? "Cambiar el modo" : "Nuevo modo"; onVolver: control.pagina("") }
    Rectangle {
      visible: raiz.e.pagina === "modo"
      width: parent.width; height: 36; radius: raiz.pil(height)
      color: raiz.velo(0.08)
      border.width: nombreModo.activeFocus ? 2 : 1; border.color: nombreModo.activeFocus ? raiz.acento : raiz.velo(0.2)
      TextInput {
        id: nombreModo
        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
        verticalAlignment: TextInput.AlignVCenter
        text: raiz.borrador.nombre || ""
        maximumLength: 24
        color: raiz.c.texto; font.family: raiz.letra; font.pixelSize: 13; font.variableAxes: ({ "opsz": 10.5 })
        selectByMouse: true
        activeFocusOnTab: true
        onTextEdited: raiz.poner("nombre", text)
        Accessible.role: Accessible.EditableText; Accessible.name: "Nombre del modo"
        Texto { visible: !parent.text; anchors.verticalCenter: parent.verticalCenter; text: "Nombre (Estudio, Lectura…)"; color: raiz.c.tenue }
      }
    }
    Flow {
      visible: raiz.e.pagina === "modo"
      width: parent.width; spacing: 6
      Repeater {
        model: raiz.m.glifosPropios || []
        Chip { glifo: modelData; texto: ""; width: 36; activo: raiz.borrador.glifo === modelData; onPulsar: raiz.poner("glifo", modelData); Accessible.name: "Icono " + (index + 1) }
      }
    }
    Seccion { visible: raiz.e.pagina === "modo"; text: "Energía" }
    Flow {
      visible: raiz.e.pagina === "modo"
      width: parent.width; spacing: 6
      Repeater {
        model: [["", "Sin cambiar"], ["rendimiento", "Turbo"], ["equilibrado", "Equilibrado"], ["ahorro", "Ahorro"]]
        Chip { texto: modelData[1]; activo: (raiz.borrador.perfil || "") === modelData[0]; onPulsar: raiz.poner("perfil", modelData[0]) }
      }
    }
    Fila { visible: raiz.e.pagina === "modo"; glifo: "\uE708"; texto: "No molestar (solo avisos importantes)"; interruptor: true; encendida: !!raiz.borrador.no_molestar; onPulsar: raiz.poner("no_molestar", !raiz.borrador.no_molestar) }
    Fila { visible: raiz.e.pagina === "modo"; glifo: "\uE7F4"; texto: "Pantalla siempre despierta"; interruptor: true; encendida: !!raiz.borrador.despierto; onPulsar: raiz.poner("despierto", !raiz.borrador.despierto) }
    Row {
      visible: raiz.e.pagina === "modo"
      spacing: 8
      Chip {
        glifo: "\uE74E"; texto: "Guardar"; activo: true
        opacity: (raiz.borrador.nombre || "").trim() ? 1 : 0.5
        onPulsar: if ((raiz.borrador.nombre || "").trim() && modos.guardar_propio(raiz.borrador) !== "") control.pagina("")
      }
      Chip {
        visible: !!raiz.borrador.id
        glifo: "\uE74D"; texto: "Borrar"; marca: raiz.rojo
        onPulsar: { modos.borrar_propio(raiz.borrador.id); control.pagina("") }
      }
    }

    // ======== Foco ========
    Rectangle {
      readonly property var cu: barra.cuenta
      visible: raiz.e.pagina === "" && raiz.pest === "foco"
      // Sin temporizador, una franja baja (lo de hoy ya va abajo, en HOY); con él, la cuenta en grande.
      width: parent.width; height: cu.texto ? 92 : 50; radius: raiz.pil(height)
      color: raiz.velo(0.07)
      Behavior on height { enabled: barra.mover; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
      Column {
        anchors.centerIn: parent
        spacing: parent.cu.texto ? 2 : 0
        Texto {
          anchors.horizontalCenter: parent.horizontalCenter
          text: parent.parent.cu.texto || "Sin temporizador"
          font.pixelSize: parent.parent.cu.texto ? 30 : 14; font.variableAxes: ({ "opsz": (parent.parent.cu.texto ? 30 : 14) >= 20 ? 36 : (parent.parent.cu.texto ? 30 : 14) > 12 ? 10.5 : 8 }); font.bold: true
          color: parent.parent.cu.fase === "descanso" ? (raiz.c.acento2 || raiz.acento) : raiz.c.texto
        }
        Texto {
          anchors.horizontalCenter: parent.horizontalCenter
          text: parent.parent.cu.texto ? (parent.parent.cu.pomodoro ? (parent.parent.cu.fase === "descanso" ? "Pomodoro · descanso" : "Pomodoro · trabajo") : "Temporizador")
                                       : "Empieza uno abajo"
          font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); color: raiz.c.tenue
        }
      }
      Rectangle {
        visible: !!parent.cu.texto && !parent.cu.hecho
        x: 1; y: parent.height - 3; height: 2
        width: Math.max(0, (parent.width - 2) * (parent.cu.parte || 0))
        color: raiz.acento
      }
    }
    Flow {
      visible: raiz.e.pagina === "" && raiz.pest === "foco"
      width: parent.width; spacing: 6
      Chip { glifo: "\uE916"; texto: "Pomodoro"; activo: !!barra.cuenta.pomodoro; onPulsar: modos.ejecutar("pomodoro") }
      Repeater {
        model: [5, 15, 25, 45]
        Chip { texto: modelData + " min"; onPulsar: modos.ejecutar(modelData + " min") }
      }
      Chip { visible: !!barra.cuenta.texto; glifo: "\uE71A"; texto: "Parar"; marca: raiz.rojo; onPulsar: barra.parar_cuenta() }
    }
    Fila {
      visible: raiz.e.pagina === "" && raiz.pest === "foco"
      glifo: "\uE708"; texto: "Concentración"; interruptor: true; encendida: barra.concentrado
      onPulsar: barra.concentrarse(!barra.concentrado)
    }
    Seccion { visible: raiz.e.pagina === "" && raiz.pest === "foco"; text: "Hoy" }
    Row {
      visible: raiz.e.pagina === "" && raiz.pest === "foco"
      width: parent.width; spacing: 6
      Cifra { width: (cuerpo.width - 6) / 2; valor: String(raiz.m.hoy.pomodoros); nombre: raiz.m.hoy.pomodoros === 1 ? "pomodoro hecho" : "pomodoros hechos"; marca: raiz.acento }
      Cifra { width: (cuerpo.width - 6) / 2; valor: raiz.m.hoy.focoTexto; nombre: "en foco" }
    }
    Column {
      visible: raiz.e.pagina === "" && raiz.pest === "foco"
      width: parent.width; spacing: 2
      Repeater {
        model: raiz.m.hoy.lista || []
        Fila { glifo: ""; texto: "En " + modelData[0]; derecha: modelData[1] }
      }
      Texto { visible: (raiz.m.hoy.lista || []).length === 0; text: "Aún no has pasado tiempo en ningún modo hoy."; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); color: raiz.c.tenue; leftPadding: 4 }
    }

    // ======== página: Wi-Fi ========
    Titulo { visible: raiz.e.pagina === "wifi"; texto: "Wi-Fi"; onVolver: control.pagina("") }
    Fila {
      visible: raiz.e.pagina === "wifi"
      glifo: ""; texto: raiz.e.wifi ? "Encendido" : "Apagado"; interruptor: true; encendida: raiz.e.wifi
      onPulsar: control.alternar_wifi()
    }
    Column {
      visible: raiz.e.pagina === "wifi" && raiz.e.wifi
      width: parent.width
      spacing: 2
      Repeater {
        model: raiz.e.redes
        Fila {
          readonly property var r: modelData
          glifo: r.senal > 75 ? "" : r.senal > 45 ? "" : ""
          texto: r.ssid
          marcada: r.conectada
          derecha: raiz.e.ocupado === "red:" + r.perfil ? "Conectando…" : r.conectada ? "Conectada" : r.guardada ? "Guardada" : r.segura ? "Con contraseña" : "Abierta"
          onPulsar: if (!r.conectada) control.conectar(r.guardada ? r.perfil : "")
        }
      }
      Texto { visible: raiz.e.redes.length === 0; text: "Buscando redes…"; color: raiz.c.tenue; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); leftPadding: 12 }
    }
    Fila { visible: raiz.e.pagina === "wifi"; glifo: ""; texto: "Más opciones de Wi-Fi"; derecha: "›"; onPulsar: control.abrir("ms-settings:network-wifi") }

    // ======== página: sonido ========
    Titulo { visible: raiz.e.pagina === "sonido"; texto: "Salida y micrófono"; onVolver: control.pagina("") }
    Deslizador {
      visible: raiz.e.pagina === "sonido"
      width: parent.width
      glifo: raiz.e.silencio || raiz.e.volumen === 0 ? "" : ""; nombre: "Volumen"
      valor: raiz.e.volumen
      onMover: function(v) { control.poner_volumen(v) }
      onGlifoPulsado: control.silenciar()
    }
    Seccion { visible: raiz.e.pagina === "sonido"; text: "Salida" }
    Column {
      visible: raiz.e.pagina === "sonido"
      width: parent.width
      spacing: 2
      Repeater {
        model: raiz.e.salidas
        Fila { glifo: ""; texto: modelData.nombre; marcada: modelData.predeterminado; onPulsar: control.poner_dispositivo(modelData.id) }
      }
    }
    Seccion { visible: raiz.e.pagina === "sonido" && raiz.e.entradas.length > 0; text: "Micrófono" }
    Column {
      visible: raiz.e.pagina === "sonido"
      width: parent.width
      spacing: 2
      Repeater {
        model: raiz.e.entradas
        Fila { glifo: ""; texto: modelData.nombre; marcada: modelData.predeterminado; onPulsar: control.poner_dispositivo(modelData.id) }
      }
      Fila {
        visible: raiz.e.entradas.length > 0
        glifo: raiz.e.microSilencio ? "" : ""; texto: "Silenciar el micrófono"; interruptor: true; encendida: raiz.e.microSilencio
        onPulsar: control.silenciar_micro()
      }
    }
    Fila { visible: raiz.e.pagina === "sonido"; glifo: ""; texto: "Más opciones de sonido"; derecha: "›"; onPulsar: control.abrir("ms-settings:sound") }

    // ======== página: pantalla (estilo lista) ========
    Titulo { visible: raiz.e.pagina === "pantalla"; texto: "Pantalla"; onVolver: control.pagina("") }
    Deslizador {
      visible: raiz.e.pagina === "pantalla"
      width: parent.width
      glifo: ""; nombre: "Brillo"; valor: Math.max(0, raiz.e.brillo)
      onMover: function(v) { control.poner_brillo(v) }
    }
    Fila { visible: raiz.e.pagina === "pantalla"; glifo: ""; texto: "Luz nocturna y más"; derecha: "›"; onPulsar: control.abrir("ms-settings:display") }
  }

  // ======== pie: la batería del mouse, más controles y los ajustes de la barra ========
  Rectangle {
    id: pie
    readonly property var r: raiz.disp.raton || ({})
    visible: raiz.enRapido
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 1 }
    height: visible ? 48 : 0
    color: raiz.t.clara ? Qt.rgba(0, 0, 0, 0.04) : Qt.rgba(0, 0, 0, 0.16)
    bottomLeftRadius: Math.max(0, raiz.radio - 1); bottomRightRadius: bottomLeftRadius
    Rectangle { width: parent.width; height: 1; color: raiz.velo(0.08) }
    Row {
      visible: pie.r.bateria !== undefined
      x: 18; anchors.verticalCenter: parent.verticalCenter
      spacing: 8
      Accessible.role: Accessible.StaticText
      Accessible.name: "Batería del mouse: " + pie.r.bateria + " %"
      Glifo { anchors.verticalCenter: parent.verticalCenter; text: pie.r.cargando ? "\uE83E" : "\uE962"; font.pixelSize: 15 }
      Texto { anchors.verticalCenter: parent.verticalCenter; text: pie.r.bateria + " %"
              color: !pie.r.cargando && pie.r.bateria <= 15 ? raiz.rojo : raiz.c.texto }
      MouseArea { width: 1; height: 1 }
    }
    MouseArea {
      visible: pie.r.bateria !== undefined && !!raiz.disp.app
      x: 10; width: 90; height: parent.height
      cursorShape: Qt.PointingHandCursor
      onClicked: control.abrir(raiz.disp.app)
    }
    Row {
      anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
      spacing: 2
      BotonGlifo { glifo: "\uE70F"; nombre: "Más controles: sonido, modos y foco"; onPulsar: control.pestana("sonido") }
      BotonGlifo { glifo: "\uE713"; nombre: "Ajustes de la barra"; tam: 14; onPulsar: { control.cerrar(); barra.menu() } }
    }
  }
}

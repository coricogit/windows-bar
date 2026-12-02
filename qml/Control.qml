import QtQuick

// El panel de control (barra/controles.py): sonido, Wi-Fi, Bluetooth, modo avión, brillo, música y
// lo de la barra (concentración, modo juego, espacios). Dos estilos (Funciones → Panel de control):
// «tarjetas» (cuadrícula, como Windows 11) y «lista» (filas que se despliegan). Toma la forma, la
// letra, los colores y la opacidad del tema. Teclado: Tab entre piezas, Intro o Espacio, Esc cierra.
FocusScope {
  id: raiz
  readonly property var t: barra.tema
  readonly property var c: t.colores
  readonly property var e: control.estado
  readonly property string estilo: barra.estiloPanel
  readonly property bool lista: estilo === "lista"
  readonly property real radio: t.pixelado ? 0 : Math.min(Math.max(t.radio, 10), 22)
  readonly property real r2: t.pixelado ? 0 : Math.max(6, radio - 6)
  readonly property string letra: t.fuente
  // Lo mismo que se ve del tema, pero sin bajar de lo que deja leer (sobre ventanas, no sobre el fondo).
  function velo(a) { var k = Qt.lighter(c.texto, 1.0); return Qt.rgba(k.r, k.g, k.b, a) }
  readonly property color fondo: { var k = Qt.lighter(c.fondo, 1.0); return Qt.rgba(k.r, k.g, k.b, Math.max(t.translucida ? 0.86 : 0.96, k.a)) }
  readonly property color acento: c.acento_grafico || c.acento
  readonly property color sobreAcento: Qt.lighter(acento, 1.0).hslLightness > 0.6 ? "#000000" : "#FFFFFF"
  readonly property var cancion: barra.cancion
  width: lista ? 330 : 372
  height: cuerpo.height + 28
  focus: true
  Keys.onEscapePressed: if (e.pagina !== "") control.pagina(""); else control.cerrar()
  Accessible.role: Accessible.Dialog
  Accessible.name: "Panel de control"

  Rectangle {
    anchors.fill: parent
    radius: raiz.radio
    color: raiz.fondo
    border.width: 1
    border.color: raiz.c.borde && Qt.lighter(raiz.c.borde, 1.0).a > 0.05 ? raiz.c.borde : raiz.velo(0.14)
  }

  // ---------- piezas ----------
  component Texto: Text {
    color: raiz.c.texto
    font.family: raiz.letra
    font.pixelSize: 13
    textFormat: Text.PlainText
    elide: Text.ElideRight
  }
  component Glifo: Text {
    font.family: "Segoe Fluent Icons"
    font.pixelSize: 16
    color: raiz.c.texto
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
    radius: raiz.r2
    color: encendida ? raiz.acento : zt.containsMouse ? raiz.velo(0.14) : raiz.velo(0.08)
    border.width: activeFocus ? 2 : 0
    border.color: raiz.c.texto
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
    Glifo { x: 14; anchors.verticalCenter: parent.verticalCenter; text: tj.glifo; color: tj.encendida ? raiz.sobreAcento : raiz.c.texto }
    Column {
      x: 42; anchors.verticalCenter: parent.verticalCenter
      width: parent.width - x - (tj.flecha !== "" ? 34 : 10)
      Texto { width: parent.width; text: tj.titulo; font.bold: true; font.pixelSize: 13; color: tj.encendida ? raiz.sobreAcento : raiz.c.texto }
      Texto { width: parent.width; visible: text !== ""; text: tj.detalle; font.pixelSize: 11; color: tj.encendida ? raiz.sobreAcento : raiz.c.tenue; opacity: tj.encendida ? 0.85 : 1 }
    }
    Rectangle {
      visible: tj.flecha !== ""
      anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
      width: 30
      color: zf.containsMouse ? Qt.rgba(0, 0, 0, 0.12) : "transparent"
      radius: tj.radius
      Glifo { anchors.centerIn: parent; text: ""; font.pixelSize: 11; color: tj.encendida ? raiz.sobreAcento : raiz.c.tenue }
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
    height: 34
    activeFocusOnTab: true
    Accessible.role: Accessible.Slider
    Accessible.name: nombre + " " + valor + " %"
    Keys.onLeftPressed: dz.mover(Math.max(0, valor - 5))
    Keys.onRightPressed: dz.mover(Math.min(100, valor + 5))
    Glifo {
      anchors.verticalCenter: parent.verticalCenter
      text: dz.glifo
      MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: dz.glifoPulsado() }
    }
    Item {
      id: pista
      x: 30; width: parent.width - x - 44; height: parent.height
      Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 4; radius: 2; color: raiz.velo(0.16) }
      Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width * dz.valor / 100; height: 4; radius: 2; color: raiz.acento }
      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: parent.width * dz.valor / 100 - width / 2
        width: zd.pressed || zd.containsMouse || dz.activeFocus ? 16 : 12; height: width; radius: raiz.t.pixelado ? 0 : width / 2
        color: raiz.c.texto
        border.width: dz.activeFocus ? 2 : 0; border.color: raiz.acento
      }
      MouseArea {
        id: zd
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        function en(x) { return Math.round(Math.max(0, Math.min(1, x / pista.width)) * 100) }
        onPressed: function(m) { dz.mover(en(m.x)) }
        onPositionChanged: function(m) { if (pressed) dz.mover(en(m.x)) }
        onWheel: function(w) { dz.mover(Math.max(0, Math.min(100, dz.valor + (w.angleDelta.y > 0 ? 5 : -5)))) }
      }
    }
    Texto { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: dz.valor + " %"; color: raiz.c.tenue; font.pixelSize: 12 }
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
    height: 38
    radius: raiz.r2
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
    Glifo { visible: fl.glifo !== ""; x: 12; anchors.verticalCenter: parent.verticalCenter; text: fl.glifo; font.pixelSize: 14; color: fl.marcada ? raiz.acento : raiz.c.texto }
    Texto {
      x: fl.glifo !== "" ? 38 : 12; anchors.verticalCenter: parent.verticalCenter
      width: parent.width - x - derechaT.implicitWidth - (fl.interruptor ? 52 : 18)
      text: (fl.marcada ? "✓  " : "") + fl.texto; font.bold: fl.marcada
    }
    Texto { id: derechaT; visible: !fl.interruptor; anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; text: fl.derecha; color: raiz.c.tenue; font.pixelSize: 12 }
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
      width: 30; height: 30; radius: raiz.r2; anchors.verticalCenter: parent.verticalCenter
      color: zv.containsMouse || activeFocus ? raiz.velo(0.12) : "transparent"
      activeFocusOnTab: true
      Accessible.role: Accessible.Button; Accessible.name: "Volver"
      Keys.onReturnPressed: parent.volver()
      Glifo { anchors.centerIn: parent; text: ""; font.pixelSize: 13 }
      MouseArea { id: zv; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: parent.parent.volver() }
    }
    Texto { x: 40; anchors.verticalCenter: parent.verticalCenter; text: parent.texto; font.bold: true; font.pixelSize: 14 }
  }
  component Seccion: Texto { text: ""; color: raiz.c.tenue; font.pixelSize: 11; font.bold: true; font.letterSpacing: 1 }

  // ---------- textos de estado ----------
  readonly property var redActual: { for (var i = 0; i < e.redes.length; i++) if (e.redes[i].conectada) return e.redes[i]; return null }
  readonly property string textoWifi: !e.wifi ? "Apagado" : redActual ? redActual.ssid : "Sin conectar"
  readonly property var salida: { for (var i = 0; i < e.salidas.length; i++) if (e.salidas[i].predeterminado) return e.salidas[i]; return null }
  readonly property var entrada: { for (var i = 0; i < e.entradas.length; i++) if (e.entradas[i].predeterminado) return e.entradas[i]; return null }
  function corto(n) { var i = n.indexOf(" ("); return i > 0 ? n.substring(0, i) : n }
  function tiempo(s) { s = Math.max(0, Math.round(s)); return Math.floor(s / 60) + ":" + ("0" + s % 60).slice(-2) }

  Column {
    id: cuerpo
    x: 14; y: 14
    width: raiz.width - 28
    spacing: 10

    // ======== estilo tarjetas: portada ========
    Grid {
      visible: !raiz.lista && raiz.e.pagina === ""
      width: parent.width
      columns: 2; columnSpacing: 8; rowSpacing: 8
      Tarjeta {
        width: (cuerpo.width - 8) / 2
        glifo: ""; titulo: "Wi-Fi"; detalle: raiz.textoWifi; encendida: raiz.e.wifi; ocupada: raiz.e.ocupado === "wifi"
        flecha: "wifi"; onPulsar: control.alternar_wifi(); onAbrir: control.pagina("wifi")
      }
      Tarjeta {
        width: (cuerpo.width - 8) / 2
        glifo: ""; titulo: "Bluetooth"; detalle: raiz.e.radios ? (raiz.e.bluetooth ? "Encendido" : "Apagado") : "…"
        encendida: raiz.e.bluetooth; ocupada: raiz.e.ocupado === "bluetooth"
        flecha: "bt"; onPulsar: control.alternar_bluetooth(); onAbrir: control.abrir("ms-settings:bluetooth")
      }
    }
    Grid {
      visible: !raiz.lista && raiz.e.pagina === ""
      width: parent.width
      columns: 3; columnSpacing: 8
      Tarjeta {
        width: (cuerpo.width - 16) / 3; height: 52
        glifo: ""; titulo: "Avión"; encendida: raiz.e.avion; ocupada: raiz.e.ocupado === "avion"
        onPulsar: control.alternar_avion()
      }
      Tarjeta {
        width: (cuerpo.width - 16) / 3; height: 52
        glifo: ""; titulo: "Enfoque"; encendida: barra.concentrado
        onPulsar: barra.concentrarse(!barra.concentrado)
      }
      Tarjeta {
        width: (cuerpo.width - 16) / 3; height: 52
        glifo: ""; titulo: "Juego"; encendida: barra.modoJuego
        onPulsar: barra.alternar_juego()
      }
    }
    Deslizador {
      visible: !raiz.lista && raiz.e.pagina === ""
      width: parent.width
      glifo: raiz.e.silencio || raiz.e.volumen === 0 ? "" : ""; nombre: "Volumen"
      valor: raiz.e.volumen
      onMover: function(v) { control.poner_volumen(v) }
      onGlifoPulsado: control.silenciar()
    }
    Deslizador {
      visible: !raiz.lista && raiz.e.pagina === "" && raiz.e.conBrillo
      width: parent.width
      glifo: ""; nombre: "Brillo"
      valor: Math.max(0, raiz.e.brillo)
      onMover: function(v) { control.poner_brillo(v) }
    }
    Fila {
      visible: !raiz.lista && raiz.e.pagina === ""
      glifo: ""; texto: raiz.salida ? raiz.corto(raiz.salida.nombre) : "Sin salida de sonido"; derecha: "Cambiar  ›"
      onPulsar: control.pagina("sonido")
    }

    // ======== estilo lista: portada ========
    Column {
      visible: raiz.lista && raiz.e.pagina === ""
      width: parent.width
      spacing: 2
      Fila { glifo: ""; texto: "Sonido"; derecha: (raiz.salida ? raiz.corto(raiz.salida.nombre) + " · " : "") + raiz.e.volumen + " %  ›"; onPulsar: control.pagina("sonido") }
      Fila { glifo: ""; texto: "Wi-Fi · " + raiz.textoWifi; interruptor: true; encendida: raiz.e.wifi; onPulsar: control.pagina("wifi") }
      Fila { glifo: ""; texto: "Bluetooth"; interruptor: true; encendida: raiz.e.bluetooth; onPulsar: control.alternar_bluetooth() }
      Fila { glifo: ""; texto: "Modo avión"; interruptor: true; encendida: raiz.e.avion; onPulsar: control.alternar_avion() }
      Fila { visible: raiz.e.conBrillo; glifo: ""; texto: "Pantalla"; derecha: "Brillo " + raiz.e.brillo + " %  ›"; onPulsar: control.pagina("pantalla") }
      Fila { glifo: ""; texto: "Concentración"; interruptor: true; encendida: barra.concentrado; onPulsar: barra.concentrarse(!barra.concentrado) }
      Fila { glifo: ""; texto: "Modo juego"; interruptor: true; encendida: barra.modoJuego; onPulsar: barra.alternar_juego() }
    }

    // ======== la música (los dos estilos) ========
    Rectangle {
      visible: raiz.e.pagina === "" && !!raiz.cancion.titulo
      width: parent.width; height: 72
      radius: raiz.r2
      color: raiz.velo(0.07)
      Image {
        id: tapa
        x: 10; anchors.verticalCenter: parent.verticalCenter
        width: 52; height: 52
        source: raiz.cancion.portada || ""
        sourceSize: Qt.size(104, 104)
        fillMode: Image.PreserveAspectCrop
        visible: source != ""
      }
      Rectangle { visible: !tapa.visible; x: 10; anchors.verticalCenter: parent.verticalCenter; width: 52; height: 52; radius: raiz.r2; color: raiz.velo(0.1)
                  Glifo { anchors.centerIn: parent; text: ""; color: raiz.c.tenue } }
      Column {
        x: 74; anchors.verticalCenter: parent.verticalCenter
        width: parent.width - x - 104
        spacing: 1
        Texto { width: parent.width; text: raiz.cancion.titulo || ""; font.bold: true; font.pixelSize: 13 }
        Texto { width: parent.width; text: raiz.cancion.artista || ""; color: raiz.c.tenue; font.pixelSize: 11 }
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
            Glifo { anchors.centerIn: parent; text: modelData[1]; font.pixelSize: 13 }
            MouseArea { id: zm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: control.musica(modelData[0]) }
          }
        }
      }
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
      Texto { visible: raiz.e.redes.length === 0; text: "Buscando redes…"; color: raiz.c.tenue; font.pixelSize: 12; leftPadding: 12 }
    }
    Fila { visible: raiz.e.pagina === "wifi"; glifo: ""; texto: "Más opciones de Wi-Fi"; derecha: "›"; onPulsar: control.abrir("ms-settings:network-wifi") }

    // ======== página: sonido ========
    Titulo { visible: raiz.e.pagina === "sonido"; texto: "Sonido"; onVolver: control.pagina("") }
    Deslizador {
      visible: raiz.e.pagina === "sonido"
      width: parent.width
      glifo: raiz.e.silencio || raiz.e.volumen === 0 ? "" : ""; nombre: "Volumen"
      valor: raiz.e.volumen
      onMover: function(v) { control.poner_volumen(v) }
      onGlifoPulsado: control.silenciar()
    }
    Seccion { visible: raiz.e.pagina === "sonido"; text: "SALIDA" }
    Column {
      visible: raiz.e.pagina === "sonido"
      width: parent.width
      spacing: 2
      Repeater {
        model: raiz.e.salidas
        Fila { glifo: ""; texto: modelData.nombre; marcada: modelData.predeterminado; onPulsar: control.poner_dispositivo(modelData.id) }
      }
    }
    Seccion { visible: raiz.e.pagina === "sonido" && raiz.e.entradas.length > 0; text: "MICRÓFONO" }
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

    // ======== pie ========
    Rectangle { visible: raiz.e.pagina === ""; width: parent.width; height: 1; color: raiz.velo(0.1) }
    Item {
      visible: raiz.e.pagina === ""
      width: parent.width; height: 26
      Flow {
        width: parent.width - ajustesT.width - 10
        spacing: 6
        Repeater {
          model: barra.nombresEspacios
          Rectangle {
            width: espT.implicitWidth + 18; height: 24; radius: raiz.t.pixelado ? 0 : 12
            color: ze.containsMouse || activeFocus ? raiz.velo(0.16) : raiz.velo(0.08)
            activeFocusOnTab: true
            Accessible.role: Accessible.Button; Accessible.name: "Abrir el espacio " + modelData
            Keys.onReturnPressed: { barra.abrir_espacio(modelData); control.cerrar() }
            Texto { id: espT; anchors.centerIn: parent; text: modelData; font.pixelSize: 12 }
            MouseArea { id: ze; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { barra.abrir_espacio(modelData); control.cerrar() } }
          }
        }
      }
      Texto {
        id: ajustesT
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        text: "Configuración  ›"; color: raiz.acento; font.pixelSize: 12
        MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: control.abrir("ms-settings:") }
      }
    }
  }
}

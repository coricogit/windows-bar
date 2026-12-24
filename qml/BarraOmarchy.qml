import QtQuick
import "Tono.js" as Tono

// La barra de estilo Omarchy (Disposición «Omarchy», temas.con_omarchy): una franja fina arriba, plana y de
// lado a lado. Izquierda: el menú, los escritorios y los programas. Centro: el día, la hora y el tiempo.
// Derecha: la bandeja, la red, el volumen, el procesador, la batería y los avisos.
Item {
  id: root
  readonly property var t: barra.tema
  readonly property var c: t.colores
  readonly property real esc: barra.escala || 1
  readonly property real ancho: width / esc
  readonly property var d: barra.datos
  readonly property var cristal: []                 // sin vidrio de Windows detrás
  readonly property bool escondida: oculta
  property real fuera: escondida ? height + 2 : 0
  Behavior on fuera { enabled: barra.animar; NumberAnimation { duration: 180; easing.type: Easing.OutQuint } }

  property date ahora: barra.horaFija ? new Date(barra.horaFija) : new Date()
  Timer {          // al empezar cada minuto
    interval: Math.max(200, 60020 - (root.ahora.getSeconds() * 1000 + root.ahora.getMilliseconds()))
    running: !barra.horaFija; repeat: true
    onTriggered: root.ahora = new Date()
  }
  function en(it, f) { var p = it.mapToGlobal(it.width / 2, it.height / 2); f(p.x, p.y) }

  Rectangle {      // escondida: una raya que dice dónde está
    visible: root.escondida
    width: Math.min(200, root.width * 0.16); height: 2
    x: (root.width - width) / 2
    color: root.c.acento
  }

  Item {
    width: root.ancho; height: root.t.alto
    scale: root.esc; transformOrigin: Item.TopLeft
    transform: Translate { y: -root.fuera }
    visible: root.fuera < root.height

    Rectangle { anchors.fill: parent; color: root.c.fondo }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.RightButton; onClicked: barra.menu() }

    // ---------- Izquierda ----------
    Row {
      id: izquierda
      x: 6; height: parent.height
      Modulo { id: menu; nombre: "inicio"; tema: root.t; alto: root.t.alto }
      Row {
        id: escritorios
        visible: root.t.conVista
        readonly property int total: Math.max(1, barra.escritorio.total || 1)
        readonly property int n: barra.escritorio.n || 1
        readonly property int caben: Math.min(total, root.ancho < 1100 ? 5 : 9)
        readonly property int primero: Math.max(1, Math.min(total - caben + 1, n - Math.floor(caben / 2)))
        Repeater {
          model: escritorios.caben
          Item {
            id: ws
            readonly property int num: escritorios.primero + index
            readonly property bool act: num === escritorios.n
            width: 27; height: root.t.alto
            Accessible.role: Accessible.Button
            Accessible.name: "Escritorio " + num + (act ? ", el actual" : "")
            Accessible.onPressAction: barra.ir_escritorio(num)
            Rectangle { anchors.fill: parent; color: zw.containsMouse ? root.c.encima : "transparent" }
            Rectangle { visible: ws.act; anchors.centerIn: parent; width: 11; height: 11; color: root.c.acento }
            Texto { visible: !ws.act; anchors.centerIn: parent; tema: root.t; text: ws.num; color: root.c.tenue }
            Aviso { texto: "Escritorio " + ws.num + " de " + escritorios.total + " · Rueda: cambiar · Clic central: nuevo · Clic derecho: verlos todos"; fuente: zw; ladoForzado: "arriba" }
            MouseArea {
              id: zw
              anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
              acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
              onClicked: function(e) {
                if (e.button === Qt.LeftButton) barra.ir_escritorio(ws.num)
                else barra.accion(e.button === Qt.MiddleButton ? "escritorio_nuevo" : "vista")
              }
              onWheel: function(w) { barra.accion(w.angleDelta.y > 0 ? "escritorio_ant" : "escritorio_sig") }
            }
          }
        }
      }
      Item {
        width: 13; height: parent.height
        Rectangle { anchors.centerIn: parent; width: 1; height: 14; color: root.c.tenue; opacity: 0.6 }
      }
      Modulo {
        id: programas
        nombre: "tareas"; tema: root.t; alto: root.t.alto
        limite: Math.max(72, centro.x - 12 - menu.width - escritorios.width - 13 - 6)
      }
    }

    // ---------- Centro ----------
    Row {
      id: centro
      height: parent.height
      // En medio de la pantalla; si los iconos de la derecha llegan hasta ahí, se aparta.
      x: Math.round(Math.max(160, Math.min((parent.width - width) / 2, derecha.x - width - 8)))
      CeldaOmarchy {
        id: hora
        tema: root.t
        texto: Qt.locale("es").toString(root.ahora, root.ancho < 1000 ? "HH:mm" : "dddd HH:mm")
        ayuda: Qt.locale("es").toString(root.ahora, "dddd, d 'de' MMMM 'de' yyyy") + " · Clic: calendario"
        abierta: (barra.abiertos || []).indexOf("calendario") >= 0
        onPulsado: function(b) { if (b === Qt.RightButton) barra.menu(); else root.en(hora, barra.calendario) }
      }
      Item {
        id: cielo
        visible: !!root.t.conTiempo && !!barra.tiempo.hay && root.ancho >= 900
        width: visible ? grados.x + grados.implicitWidth + 9 : 0; height: parent.height
        Accessible.role: Accessible.Button
        Accessible.name: "Tiempo en " + barra.tiempo.ciudad + ": " + barra.tiempo.grados + ", " + barra.tiempo.texto
        Accessible.onPressAction: root.en(cielo, barra.calendario)
        Rectangle { anchors.fill: parent; color: zc.containsMouse ? root.c.encima : "transparent" }
        Clima {
          id: dibujo
          visible: root.t.clima !== "emoji"
          tema: root.t; tipo: barra.tiempo.tipo || "despejado"; noche: !!barra.tiempo.noche
          x: 4; anchors.verticalCenter: parent.verticalCenter
        }
        Text {
          id: emoji
          visible: !dibujo.visible
          x: 4; anchors.verticalCenter: parent.verticalCenter
          text: barra.tiempo.icono || ""; font.family: "Segoe UI Emoji"; font.pixelSize: 14; color: root.c.texto
        }
        Texto { id: grados; x: 10 + (dibujo.visible ? dibujo.width : emoji.width); anchors.verticalCenter: parent.verticalCenter; tema: root.t; text: barra.tiempo.grados || "" }
        Aviso { texto: barra.tiempo.ciudad + ": " + barra.tiempo.grados + ", " + barra.tiempo.texto; fuente: zc; ladoForzado: "arriba" }
        MouseArea {
          id: zc
          anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
          acceptedButtons: Qt.LeftButton | Qt.RightButton
          onClicked: function(e) { if (e.button === Qt.RightButton) barra.menu(); else root.en(cielo, barra.calendario) }
        }
      }
      CeldaOmarchy {
        visible: barra.concentrado
        tema: root.t; texto: "no molestar"; tinta: root.c.alerta
        ayuda: "Solo pasan los avisos importantes · Clic: volver a recibirlos"
        onPulsado: barra.concentrarse(false)
      }
      Repeater {     // lo que está en marcha: el temporizador, una descarga, el Turbo
        model: root.ancho < 1100 ? [] : (barra.actividades || []).filter(function(a) { return ["cuenta", "descarga", "turbo"].indexOf(a.id) >= 0 })
        CeldaOmarchy {
          id: marcha
          tema: root.t; glifo: modelData.icono; texto: modelData.texto
          tinta: modelData.tono === "alerta" ? root.c.alerta : root.c.acento
          ayuda: modelData.titulo + (modelData.detalle ? " · " + modelData.detalle : "")
          onPulsado: root.en(marcha, barra.abrir_isla)
        }
      }
    }

    // ---------- Derecha ----------
    Row {
      id: derecha
      anchors { right: parent.right; rightMargin: 6 }
      height: parent.height
      Loader { active: esPrimaria; sourceComponent: Modulo { nombre: "bandeja"; tema: root.t; alto: root.t.alto } }
      CeldaOmarchy {
        id: red
        visible: !!root.d.red
        tema: root.t; glifo: root.d.red || ""
        texto: root.d.redTexto === "Sin conexión" ? "sin red" : ""
        ayuda: (root.d.redTexto || "Red") + " · Clic: accesos rápidos"
        onPulsado: function(b) { if (b === Qt.RightButton) barra.menu(); else root.en(red, function(x, y) { barra.abrir_centro(x, y, "rapido") }) }
      }
      CeldaOmarchy {
        id: volumen
        readonly property bool mudo: !!root.d.silencio || root.d.volumen === 0
        tema: root.t
        glifo: mudo ? "\uE74F" : ["\uE993", "\uE994", "\uE995"][Math.min(2, Math.floor(root.d.volumen / 34))]
        texto: mudo ? "mudo" : root.d.volumen + "%"
        ayuda: "Volumen · Rueda: subir o bajar · Clic central: silenciar"
        nombre: "Volumen, " + texto
        onPulsado: function(b) {
          if (b === Qt.RightButton) barra.menu()
          else if (b === Qt.MiddleButton) barra.accion("silencio")
          else root.en(volumen, function(x, y) { barra.abrir_centro(x, y, "sonido") })
        }
        onRueda: function(p) { barra.accion(p > 0 ? "mas" : "menos") }
      }
      CeldaOmarchy {
        id: cpu
        visible: !!root.t.conSistema && root.ancho >= 900
        tema: root.t; glifo: "\uE950"; texto: Math.round(root.d.cpu) + "%"
        tinta: root.d.cpu >= 90 ? root.c.alerta : root.c.texto
        ayuda: "Procesador " + Math.round(root.d.cpu) + " % · Memoria " + Math.round(root.d.ram) + " %" + (root.d.gpu >= 0 ? " · Gráfica " + Math.round(root.d.gpu) + " %" : "")
        onPulsado: function(b) { if (b === Qt.RightButton) barra.menu(); else root.en(cpu, function(x, y) { barra.abrir_centro(x, y, "rapido") }) }
      }
      CeldaOmarchy {
        id: pila
        readonly property int pct: root.d.bateriaPct === undefined ? -1 : root.d.bateriaPct
        visible: pct >= 0
        tema: root.t; glifo: root.d.bateria || ""; texto: pct + "%"
        tinta: pct <= 10 && !root.d.cargando ? root.c.alerta : root.c.texto
        ayuda: "Batería " + pct + " %" + (root.d.cargando ? ", cargando" : "")
        onPulsado: function(b) { if (b === Qt.RightButton) barra.menu(); else root.en(pila, function(x, y) { barra.abrir_centro(x, y, "rapido") }) }
      }
      CeldaOmarchy {
        id: campana
        readonly property int n: barra.historial.sinVer
        tema: root.t; glifo: "\uEA8F"; texto: n > 0 ? "" + n : ""
        tinta: n > 0 ? root.c.acento : root.c.texto
        ayuda: n > 0 ? n + (n === 1 ? " aviso sin ver" : " avisos sin ver") : "Avisos"
        abierta: (barra.abiertos || []).indexOf("lista_avisos") >= 0
        onPulsado: function(b) { if (b === Qt.RightButton) barra.menu(); else root.en(campana, barra.avisos_en) }
      }
    }
  }
}

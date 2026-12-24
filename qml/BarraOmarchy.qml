import QtQuick
import "Simbolos.js" as S

// La barra de estilo Omarchy (Disposición «Omarchy», temas.con_omarchy): una franja fina arriba, de lado a lado,
// transparente si no se elige otra cosa y toda de un solo color. Izquierda: el menú, los escritorios y los
// programas. Centro: el día, la hora y el tiempo. Derecha: la bandeja, Bluetooth, el volumen, la pantalla, la red,
// la batería y los avisos. Lo demás solo sale cuando tiene algo que decir.
Item {
  id: root
  // Dentro de la barra, los colores que se leen sobre el fondo de pantalla (temas.con_fondo_omarchy).
  readonly property var t: Object.assign({}, barra.tema, barra.tema.enBarra || {})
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

  function rapido(x, y) { barra.abrir_centro(x, y, "rapido") }

  Rectangle {      // escondida: una raya que dice dónde está
    visible: root.escondida
    width: Math.min(200, root.width * 0.16); height: 2
    x: (root.width - width) / 2
    color: barra.tema.colores.borde
  }

  Item {
    width: root.ancho; height: root.t.alto
    scale: root.esc; transformOrigin: Item.TopLeft
    transform: Translate { y: -root.fuera }
    visible: root.fuera < root.height

    readonly property var velos: root.t.velos || []
    Rectangle { visible: velos.length === 0; anchors.fill: parent; color: root.c.fondo; readonly property var velos: parent.velos }
    Repeater {       // el velo, solo tras las manchas del fondo de pantalla en las que no se leería; fundido
      model: parent.velos.length > 0 ? parent.velos.length + 1 : 0
      Rectangle {
        readonly property var v: parent.velos
        readonly property int n: v.length
        x: index === 0 ? 0 : Math.round(parent.width * (index - 0.5) / n)
        width: (index === n ? parent.width : Math.round(parent.width * (index + 0.5) / n)) - x
        height: parent.height
        gradient: Gradient {
          orientation: Gradient.Horizontal
          GradientStop { position: 0; color: v[Math.max(0, index - 1)] || "transparent" }
          GradientStop { position: 1; color: v[Math.min(n - 1, index)] || "transparent" }
        }
      }
    }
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
            width: 20; height: root.t.alto
            readonly property bool vacio: (barra.escritorio.con || []).indexOf(num) < 0
            Accessible.role: Accessible.Button
            Accessible.name: "Escritorio " + num + (act ? ", el actual" : vacio ? ", vacío" : "")
            Accessible.onPressAction: barra.ir_escritorio(num)
            Rectangle { anchors.fill: parent; color: zw.containsMouse ? root.c.encima : "transparent" }
            Rectangle { visible: ws.act; anchors.centerIn: parent; width: 11; height: 11; radius: 3; color: root.c.texto }
            Texto { visible: !ws.act; anchors.centerIn: parent; tema: root.t; text: ws.num; color: ws.vacio ? root.c.tenue : root.c.texto }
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
      Item { width: 10; height: parent.height }
      Modulo {
        id: programas
        nombre: "tareas"; tema: root.t; alto: root.t.alto
        limite: Math.max(72, centro.x - 12 - menu.width - escritorios.width - 10 - 6)
      }
    }

    // ---------- Centro ----------
    Row {
      id: centro
      height: parent.height
      // En medio de la pantalla; si los iconos de la derecha llegan hasta ahí, se aparta.
      x: Math.round(Math.max(160, Math.min((parent.width - width) / 2, derecha.x - width - 8)))
      CeldaOmarchy {
        visible: barra.concentrado
        tema: root.t; glifo: S.de("luna")
        ayuda: "No molestar: solo pasan los avisos importantes · Clic: volver a recibirlos"
        onPulsado: barra.concentrarse(false)
      }
      CeldaOmarchy {
        id: hora
        tema: root.t
        texto: Qt.locale("es").toString(root.ahora, root.ancho < 1000 ? "HH:mm" : "dddd HH:mm")
        ayuda: Qt.locale("es").toString(root.ahora, "dddd, d 'de' MMMM 'de' yyyy") + " · Clic: calendario"
        abierta: (barra.abiertos || []).indexOf("calendario") >= 0
        onPulsado: function(b) { if (b === Qt.RightButton) barra.menu(); else root.en(hora, barra.calendario) }
      }
      CeldaOmarchy {
        id: cielo
        visible: !!root.t.conTiempo && !!barra.tiempo.hay && root.ancho >= 900
        tema: root.t; glifo: S.tiempo(barra.tiempo.tipo, !!barra.tiempo.noche)
        ayuda: barra.tiempo.ciudad + ": " + barra.tiempo.grados + ", " + barra.tiempo.texto
        onPulsado: function(b) { if (b === Qt.RightButton) barra.menu(); else root.en(cielo, barra.calendario) }
      }
      Repeater {     // lo que está en marcha: el temporizador, una descarga, el Turbo
        model: root.ancho < 1100 ? [] : (barra.actividades || []).filter(function(a) { return ["cuenta", "descarga", "turbo"].indexOf(a.id) >= 0 })
        CeldaOmarchy {
          id: marcha
          tema: root.t; glifo: modelData.icono; texto: modelData.texto
          tinta: modelData.tono === "alerta" ? root.c.alerta : root.c.texto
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
      CeldaOmarchy {     // solo cuando el procesador va al límite, con margen para que no parpadee
        id: cpu
        readonly property real uso: root.d.cpu || 0
        property bool alto: false
        onUsoChanged: alto = uso >= (alto ? 75 : 90)
        visible: !!root.t.conSistema && alto
        tema: root.t; glifo: S.de("chip"); texto: Math.round(uso) + "%"; tinta: root.c.alerta
        ayuda: "Procesador " + Math.round(uso) + " % · Memoria " + Math.round(root.d.ram) + " %" + (root.d.gpu >= 0 ? " · Gráfica " + Math.round(root.d.gpu) + " %" : "")
        onPulsado: function(b) { if (b === Qt.RightButton) barra.menu(); else root.en(cpu, root.rapido) }
      }
      CeldaOmarchy {
        id: bt
        visible: root.ancho >= 900
        tema: root.t; glifo: S.de("bluetooth"); ayuda: "Bluetooth y accesos rápidos"
        onPulsado: function(b) { if (b === Qt.RightButton) barra.menu(); else root.en(bt, root.rapido) }
      }
      CeldaOmarchy {
        id: volumen
        readonly property bool mudo: !!root.d.silencio || root.d.volumen === 0
        tema: root.t
        glifo: S.de(mudo ? "mudo" : ["volBajo", "volMedio", "volAlto"][Math.min(2, Math.floor(root.d.volumen / 34))])
        nombre: "Volumen, " + (mudo ? "silenciado" : root.d.volumen + " %")
        ayuda: nombre + " · Rueda: subir o bajar · Clic central: silenciar"
        onPulsado: function(b) {
          if (b === Qt.RightButton) barra.menu()
          else if (b === Qt.MiddleButton) barra.accion("silencio")
          else root.en(volumen, function(x, y) { barra.abrir_centro(x, y, "sonido") })
        }
        onRueda: function(p) { barra.accion(p > 0 ? "mas" : "menos") }
      }
      CeldaOmarchy {
        id: pantalla
        visible: root.ancho >= 900
        tema: root.t; glifo: S.de("pantalla"); ayuda: "Brillo y accesos rápidos"
        onPulsado: function(b) { if (b === Qt.RightButton) barra.menu(); else root.en(pantalla, root.rapido) }
      }
      CeldaOmarchy {
        id: red
        visible: !!root.d.red
        readonly property bool sin: root.d.redTexto === "Sin conexión"
        tema: root.t; glifo: sin ? S.de("sinWifi") : S.red(root.d.red || "")
        tinta: sin ? root.c.alerta : root.c.texto
        ayuda: (root.d.redTexto || "Red") + " · Clic: accesos rápidos"
        onPulsado: function(b) { if (b === Qt.RightButton) barra.menu(); else root.en(red, root.rapido) }
      }
      CeldaOmarchy {
        id: pila
        readonly property int pct: root.d.bateriaPct === undefined ? -1 : root.d.bateriaPct
        readonly property bool poca: pct <= 10 && !root.d.cargando
        visible: pct >= 0
        tema: root.t; glifo: S.bateria(pct, !!root.d.cargando); texto: poca ? pct + "%" : ""
        tinta: poca ? root.c.alerta : root.c.texto
        ayuda: "Batería " + pct + " %" + (root.d.cargando ? ", cargando" : "")
        onPulsado: function(b) { if (b === Qt.RightButton) barra.menu(); else root.en(pila, root.rapido) }
      }
      CeldaOmarchy {
        id: campana
        readonly property int n: barra.historial.sinVer
        tema: root.t; glifo: S.de(n > 0 ? "campanaPunto" : "campana"); texto: n > 0 ? "" + n : ""
        ayuda: n > 0 ? n + (n === 1 ? " aviso sin ver" : " avisos sin ver") : "Avisos"
        abierta: (barra.abiertos || []).indexOf("lista_avisos") >= 0
        onPulsado: function(b) { if (b === Qt.RightButton) barra.menu(); else root.en(campana, barra.avisos_en) }
      }
    }
  }
}

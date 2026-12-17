import QtQuick

// El calendario que sale al pulsar la hora, con la forma, la letra, los colores y la opacidad del tema.
// Tres estilos (Funciones → Calendario):
//   «tarjeta»: la hora grande, el mes y temporizadores de un clic;
//   «hoy»: el mes y, al lado, los avisos y pomodoros del día elegido (barra/avisos.py);
//   «hora»: sale de la pastilla de la hora, con la semana; el mes, al desplegarlo.
// Teclado: flechas por los días, RePág y AvPág cambian de mes, Inicio vuelve a hoy, Esc cierra.
FocusScope {
  id: raiz
  readonly property var t: barra.tema
  readonly property var c: t.colores
  readonly property string estilo: barra.estiloCalendario
  readonly property real radio: t.pixelado ? 0 : Math.min(Math.max(t.radio, 10), 22)
  readonly property real r2: t.pixelado ? 0 : Math.max(6, radio - 6)
  readonly property string letra: t.fuente
  function velo(a) { var k = Qt.lighter(c.texto, 1.0); return Qt.rgba(k.r, k.g, k.b, a) }
  readonly property color fondo: { var k = Qt.lighter(c.fondo, 1.0); return Qt.rgba(k.r, k.g, k.b, Math.max(t.translucida ? 0.86 : 0.96, k.a)) }
  readonly property color acento: c.acento_grafico || c.acento
  function sobre(col) { return Qt.lighter(col, 1.0).hslLightness > 0.6 ? "#000000" : "#FFFFFF" }
  // «hora»: del color de la pastilla de la hora (la de acento en «Pastilla»; si no, la del tema).
  readonly property bool pastilla: (t.hora || "tema") === "pastilla"
  readonly property color fondoHora: estilo === "hora" && pastilla ? c.acento : fondo
  readonly property color tinta: estilo === "hora" && pastilla ? sobre(c.acento) : c.texto
  readonly property color tenue: estilo === "hora" && pastilla ? Qt.rgba(Qt.lighter(tinta, 1.0).r, Qt.lighter(tinta, 1.0).g, Qt.lighter(tinta, 1.0).b, 0.65) : c.tenue

  property bool abierta: false           // la pone barra/emergente.py
  property date ahora: new Date()
  Timer { interval: 1000; running: raiz.abierta; repeat: true; onTriggered: raiz.ahora = new Date() }
  property int anio: ahora.getFullYear()
  property int mes: ahora.getMonth()                 // 0-11
  property date elegido: ahora
  property bool mesAbierto: estilo !== "hora"
  property var pomodoros: barra.historial.dias_con_pomodoro()
  Connections { target: barra.historial; function onCambio() { raiz.pomodoros = barra.historial.dias_con_pomodoro() } }
  function volverAHoy() { var h = new Date(); anio = h.getFullYear(); mes = h.getMonth(); elegido = h }
  Component.onCompleted: volverAHoy()
  onAbiertaChanged: if (abierta) { ahora = new Date(); volverAHoy(); mesAbierto = estilo !== "hora" }
  function pasar(n) { var m = mes + n; anio += Math.floor(m / 12); mes = ((m % 12) + 12) % 12 }
  function iso(d) { return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2) }
  function mismoDia(a, b) { return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate() }
  readonly property int primero: Qt.locale().firstDayOfWeek        // 0 domingo ... 6 sábado
  readonly property var dias: {             // las 42 fechas del mes que se ve
    var uno = new Date(anio, mes, 1), atras = (uno.getDay() - primero + 7) % 7, out = []
    for (var i = 0; i < 42; i++) out.push(new Date(anio, mes, 1 - atras + i))
    return out
  }
  readonly property var semana: {          // la del día elegido
    var d = new Date(elegido.getFullYear(), elegido.getMonth(), elegido.getDate()), atras = (d.getDay() - primero + 7) % 7, out = []
    for (var i = 0; i < 7; i++) out.push(new Date(d.getFullYear(), d.getMonth(), d.getDate() - atras + i))
    return out
  }
  function nombreDia(i) { return Qt.locale().standaloneDayName((primero + i) % 7, Locale.NarrowFormat) }
  function mover(dias) { var e = new Date(elegido.getFullYear(), elegido.getMonth(), elegido.getDate() + dias); elegido = e; anio = e.getFullYear(); mes = e.getMonth() }

  width: estilo === "hoy" ? 640 : estilo === "hora" ? 268 : 330
  height: cuerpo.height + 28
  focus: true
  Keys.onEscapePressed: ventana.cerrar()
  Keys.onLeftPressed: mover(-1)
  Keys.onRightPressed: mover(1)
  Keys.onUpPressed: mover(-7)
  Keys.onDownPressed: mover(7)
  Keys.onPressed: function(e) {
    if (e.key === Qt.Key_PageUp) { pasar(-1); e.accepted = true }
    else if (e.key === Qt.Key_PageDown) { pasar(1); e.accepted = true }
    else if (e.key === Qt.Key_Home) { volverAHoy(); e.accepted = true }
  }
  Accessible.role: Accessible.Dialog
  Accessible.name: "Calendario. " + ahora.toLocaleDateString(Qt.locale(), Locale.LongFormat)

  Rectangle {
    anchors.fill: parent
    radius: raiz.radio
    color: raiz.estilo === "hora" ? raiz.fondoHora : raiz.fondo
    border.width: 1
    border.color: raiz.c.borde && Qt.lighter(raiz.c.borde, 1.0).a > 0.05 ? raiz.c.borde : raiz.velo(0.14)
  }

  component Texto: Text {
    color: raiz.tinta
    font.family: raiz.letra
    font.pixelSize: 13; font.variableAxes: ({ "opsz": font.pixelSize >= 20 ? 36 : font.pixelSize > 12 ? 10.5 : 8 })
    textFormat: Text.PlainText
  }
  component Chip: Rectangle {
    id: ch
    property string texto
    property bool fuerte: false
    signal pulsar()
    width: tc.implicitWidth + 22; height: 30; radius: raiz.t.pixelado ? 0 : 15
    color: fuerte ? raiz.acento : zc.containsMouse || activeFocus ? raiz.velo(0.16) : raiz.velo(0.08)
    border.width: activeFocus ? 2 : 0; border.color: raiz.c.texto
    activeFocusOnTab: true
    Accessible.role: Accessible.Button; Accessible.name: texto
    Keys.onReturnPressed: ch.pulsar()
    Keys.onSpacePressed: ch.pulsar()
    Texto { id: tc; anchors.centerIn: parent; text: ch.texto; font.pixelSize: 12; font.variableAxes: ({ "opsz": font.pixelSize >= 20 ? 36 : font.pixelSize > 12 ? 10.5 : 8 }); font.bold: ch.fuerte; color: ch.fuerte ? raiz.sobre(raiz.acento) : raiz.c.texto }
    MouseArea { id: zc; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ch.pulsar() }
  }
  // Un día: hoy con un aro (o relleno) del acento, el elegido con fondo suave, un puntito si hubo pomodoro.
  component Dia: Item {
    id: di
    property date d
    property real lado: 38
    readonly property bool hoy: raiz.mismoDia(d, raiz.ahora)
    readonly property bool fuera: d.getMonth() !== raiz.mes && raiz.estilo !== "hora"
    readonly property bool elegido: raiz.mismoDia(d, raiz.elegido)
    width: lado; height: lado
    Rectangle {
      anchors.centerIn: parent
      width: Math.min(parent.width, parent.height) - 6; height: width
      radius: raiz.t.pixelado ? 0 : width / 2
      color: di.hoy && raiz.estilo === "hora" ? (raiz.pastilla ? raiz.tinta : raiz.acento)
             : di.elegido && !di.hoy ? raiz.velo(0.14) : zd.containsMouse ? raiz.velo(0.1) : "transparent"
      border.width: di.hoy && raiz.estilo !== "hora" ? 2 : 0
      border.color: raiz.acento
    }
    Texto {
      anchors.centerIn: parent
      text: di.d.getDate()
      font.pixelSize: 13; font.variableAxes: ({ "opsz": font.pixelSize >= 20 ? 36 : font.pixelSize > 12 ? 10.5 : 8 })
      font.bold: di.hoy
      color: di.hoy && raiz.estilo === "hora" ? (raiz.pastilla ? raiz.fondoHora : raiz.sobre(raiz.acento)) : raiz.tinta
      opacity: di.fuera ? 0.4 : 1
    }
    Rectangle {
      visible: raiz.pomodoros.indexOf(raiz.iso(di.d)) >= 0
      anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 4
      width: 4; height: 4; radius: 2
      color: raiz.c.alerta || "#F7768E"
    }
    MouseArea { id: zd; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.elegido = di.d }
    Accessible.role: Accessible.Button
    Accessible.name: di.d.toLocaleDateString(Qt.locale(), Locale.LongFormat) + (di.hoy ? ", hoy" : "")
  }
  component Mes: Column {
    id: me
    property real lado: 38
    spacing: 0
    Item {
      width: 7 * me.lado; height: 30
      Texto { anchors.verticalCenter: parent.verticalCenter; x: 4
              text: Qt.locale().standaloneMonthName(raiz.mes, Locale.LongFormat).replace(/^./, function(x) { return x.toUpperCase() }) + (raiz.anio !== raiz.ahora.getFullYear() ? " " + raiz.anio : "")
              font.bold: true; font.pixelSize: 14; font.variableAxes: ({ "opsz": font.pixelSize >= 20 ? 36 : font.pixelSize > 12 ? 10.5 : 8 }) }
      Row {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Repeater {
          model: [["", -1, "Mes anterior"], ["", 1, "Mes siguiente"]]
          Rectangle {
            width: 28; height: 28; radius: raiz.r2
            color: zf.containsMouse || activeFocus ? raiz.velo(0.12) : "transparent"
            activeFocusOnTab: true
            Accessible.role: Accessible.Button; Accessible.name: modelData[2]
            Keys.onReturnPressed: raiz.pasar(modelData[1])
            Text { anchors.centerIn: parent; text: modelData[0]; font.family: "Segoe Fluent Icons"; font.pixelSize: 11; font.variableAxes: ({ "opsz": font.pixelSize >= 20 ? 36 : font.pixelSize > 12 ? 10.5 : 8 }); color: raiz.tinta }
            MouseArea { id: zf; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.pasar(modelData[1]) }
          }
        }
      }
    }
    Row {
      Repeater { model: 7; Texto { width: me.lado; horizontalAlignment: Text.AlignHCenter; text: raiz.nombreDia(index).toUpperCase(); color: raiz.tenue; font.pixelSize: 11; font.variableAxes: ({ "opsz": font.pixelSize >= 20 ? 36 : font.pixelSize > 12 ? 10.5 : 8 }) } }
    }
    Grid {
      columns: 7
      Repeater { model: raiz.dias; Dia { d: modelData; lado: me.lado } }
      WheelHandler { onWheel: function(w) { raiz.pasar(w.angleDelta.y > 0 ? -1 : 1) } }
    }
  }

  Column {
    id: cuerpo
    x: 14; y: 14
    width: raiz.width - 28
    spacing: 10

    // ===== cabecera: la hora grande (tarjeta y hoy) o compacta (hora) =====
    Column {
      visible: raiz.estilo !== "hora"
      Texto { text: Qt.formatTime(raiz.ahora, raiz.t.reloj || "HH:mm"); font.pixelSize: 34; font.variableAxes: ({ "opsz": font.pixelSize >= 20 ? 36 : font.pixelSize > 12 ? 10.5 : 8 }); font.bold: true }
      Texto { text: raiz.ahora.toLocaleDateString(Qt.locale(), Locale.LongFormat); color: raiz.tenue }
    }
    Item {
      visible: raiz.estilo === "hora"
      width: parent.width; height: 30
      Texto { anchors.verticalCenter: parent.verticalCenter; text: Qt.formatTime(raiz.ahora, raiz.t.reloj || "HH:mm"); font.pixelSize: 20; font.variableAxes: ({ "opsz": font.pixelSize >= 20 ? 36 : font.pixelSize > 12 ? 10.5 : 8 }); font.bold: true }
      Texto { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; color: raiz.tenue; font.pixelSize: 12; font.variableAxes: ({ "opsz": font.pixelSize >= 20 ? 36 : font.pixelSize > 12 ? 10.5 : 8 })
              text: raiz.ahora.toLocaleDateString(Qt.locale(), "ddd d MMM") }
    }

    // ===== «hora»: la semana, y el mes al desplegarlo =====
    Column {
      visible: raiz.estilo === "hora" && !raiz.mesAbierto
      Row { Repeater { model: 7; Texto { width: 34; horizontalAlignment: Text.AlignHCenter; text: raiz.nombreDia(index).toUpperCase(); color: raiz.tenue; font.pixelSize: 11; font.variableAxes: ({ "opsz": font.pixelSize >= 20 ? 36 : font.pixelSize > 12 ? 10.5 : 8 }) } } }
      Row { Repeater { model: raiz.semana; Dia { d: modelData; lado: 34 } } }
    }
    Mes { visible: raiz.estilo === "hora" && raiz.mesAbierto; lado: 34 }
    Chip {
      visible: raiz.estilo === "hora"
      anchors.horizontalCenter: parent.horizontalCenter
      texto: raiz.mesAbierto ? "Ver solo la semana" : "Ver el mes"
      onPulsar: raiz.mesAbierto = !raiz.mesAbierto
    }

    // ===== «tarjeta»: el mes y los temporizadores =====
    Mes { visible: raiz.estilo === "tarjeta"; lado: (cuerpo.width) / 7 }

    // ===== «hoy»: el mes a la izquierda y lo del día a la derecha =====
    Row {
      visible: raiz.estilo === "hoy"
      spacing: 18
      Mes { id: mesHoy; lado: 38 }
      Rectangle { width: 1; height: mesHoy.height; color: raiz.velo(0.1) }
      Column {
        id: colHoy
        width: cuerpo.width - mesHoy.width - 37
        spacing: 8
        readonly property var delDia: { barra.historial.sinVer; return barra.historial.del_dia(raiz.iso(raiz.elegido)) }
        readonly property int tomates: { var n = 0; for (var i = 0; i < delDia.length; i++) if (delDia[i].titulo.indexOf("Pomodoro hecho") === 0) n++; return n }
        Item {
          width: parent.width; height: 26
          Texto { anchors.verticalCenter: parent.verticalCenter; font.bold: true; font.pixelSize: 14; font.variableAxes: ({ "opsz": font.pixelSize >= 20 ? 36 : font.pixelSize > 12 ? 10.5 : 8 })
                  text: raiz.mismoDia(raiz.elegido, raiz.ahora) ? "Hoy" : raiz.elegido.toLocaleDateString(Qt.locale(), "dddd d") }
          Texto { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; color: raiz.tenue; font.pixelSize: 12; font.variableAxes: ({ "opsz": font.pixelSize >= 20 ? 36 : font.pixelSize > 12 ? 10.5 : 8 })
                  text: colHoy.tomates > 0 ? "🍅 × " + colHoy.tomates : "" }
        }
        Flickable {
          width: parent.width; height: Math.min(contentHeight, 250)
          contentHeight: listaDia.height
          clip: true
          boundsBehavior: Flickable.StopAtBounds
          ListaAvisos { id: listaDia; width: parent.width; avisos: colHoy.delDia; c: raiz.c; letra: raiz.letra; r2: raiz.r2; acento: raiz.acento }
        }
        Texto {
          visible: colHoy.delDia.length > 0
          text: "Borrar lo de este día"; color: raiz.acento; font.pixelSize: 12; font.variableAxes: ({ "opsz": font.pixelSize >= 20 ? 36 : font.pixelSize > 12 ? 10.5 : 8 })
          MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: barra.historial.vaciar(raiz.iso(raiz.elegido)) }
        }
      }
    }

    // ===== pie =====
    Rectangle { visible: raiz.estilo !== "hora"; width: parent.width; height: 1; color: raiz.velo(0.1) }
    Item {
      visible: raiz.estilo !== "hora"
      width: parent.width; height: 32
      Row {
        spacing: 6
        Chip { texto: "5 min"; onPulsar: { barra.temporizador(5, false); ventana.cerrar() } }
        Chip { texto: "15 min"; onPulsar: { barra.temporizador(15, false); ventana.cerrar() } }
        Chip { texto: "🍅 " + barra.minutosPomodoro; fuerte: true; onPulsar: { barra.temporizador(barra.minutosPomodoro, true); ventana.cerrar() } }
      }
      Row {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        spacing: 12
        Texto {
          visible: barra.historial.sinVer > 0 && raiz.estilo !== "hoy"
          text: "Avisos (" + barra.historial.sinVer + ") ›"; color: raiz.acento; font.pixelSize: 12; font.variableAxes: ({ "opsz": font.pixelSize >= 20 ? 36 : font.pixelSize > 12 ? 10.5 : 8 }); font.bold: true
          MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: barra.abrir_avisos() }
        }
        Texto {           // con avisos sin ver, ellos; si no, las notificaciones de Windows (no caben los dos)
          visible: !(barra.historial.sinVer > 0 && raiz.estilo !== "hoy")
          text: "Notificaciones ›"; color: raiz.acento; font.pixelSize: 12; font.variableAxes: ({ "opsz": font.pixelSize >= 20 ? 36 : font.pixelSize > 12 ? 10.5 : 8 })
          MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: { ventana.cerrar(); barra.accion("avisos") } }
        }
      }
    }
  }
}

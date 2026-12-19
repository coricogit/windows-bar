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
  // 2.3, Fluent: las esquinas de Windows 11 (12 el menú, 6 lo de dentro).
  readonly property real radio: t.pixelado ? 0 : 12
  readonly property real r2: t.pixelado ? 0 : 6
  readonly property color pieColor: t.clara ? Qt.rgba(0, 0, 0, 0.04) : Qt.rgba(0, 0, 0, 0.16)
  // 2.3: en «tarjeta», los últimos avisos en su propia tarjeta, encima del calendario (como Windows 11).
  readonly property var ultimos: estilo === "tarjeta" ? barra.historial.todos.slice(0, 2) : []
  readonly property real arriba: ultimos.length > 0 ? tarjetaAvisos.height + 10 : 0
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

  width: estilo === "hoy" ? 640 : estilo === "hora" ? 268 : 360
  height: arriba + cuerpo.height + (estilo === "tarjeta" ? 14 : 32) + (pieCal.visible ? pieCal.height : 0)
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
    id: cajaCal
    y: raiz.arriba; width: parent.width; height: parent.height - y
    radius: raiz.radio
    color: "transparent"          // lo pinta VidrioMenu: el color del tema
    border.width: 1
    border.color: raiz.c.borde && Qt.lighter(raiz.c.borde, 1.0).a > 0.05 ? raiz.c.borde : raiz.velo(0.14)
    VidrioMenu { fondo: raiz.estilo === "hora" ? raiz.fondoHora : raiz.fondo; radio: raiz.radio }
  }

  // ===== 2.3: los últimos avisos, en su tarjeta =====
  Rectangle {
    id: tarjetaAvisos
    visible: raiz.ultimos.length > 0
    width: parent.width
    height: cabAv.height + listaUlt.height + 38
    radius: raiz.radio
    color: "transparent"
    border.width: 1
    border.color: raiz.c.borde && Qt.lighter(raiz.c.borde, 1.0).a > 0.05 ? raiz.c.borde : raiz.velo(0.14)
    VidrioMenu { fondo: raiz.fondo; radio: raiz.radio }
    Item {
      id: cabAv
      x: 14; y: 14; width: parent.width - 28; height: 28
      Texto { anchors.verticalCenter: parent.verticalCenter; text: "Avisos"; font.bold: true; font.pixelSize: 14 }
      // clic en el título: todos los avisos
      MouseArea { width: 60; height: parent.height; cursorShape: Qt.PointingHandCursor; onClicked: barra.abrir_avisos() }
      Rectangle {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        width: tq.implicitWidth + 20; height: 28; radius: raiz.t.pixelado ? 0 : 4
        color: zq.pressed ? raiz.velo(0.04) : zq.containsMouse ? raiz.velo(0.1) : raiz.velo(0.06)
        border.width: 1; border.color: raiz.velo(0.06)
        Accessible.role: Accessible.Button; Accessible.name: "Borrar todos los avisos"
        Texto { id: tq; anchors.centerIn: parent; text: "Borrar todo"; font.pixelSize: 12 }
        MouseArea { id: zq; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: barra.historial.vaciar("") }
      }
    }
    ListaAvisos { id: listaUlt; x: 14; y: cabAv.y + cabAv.height + 10; width: parent.width - 28; avisos: raiz.ultimos; spacing: 10
                  c: raiz.c; letra: raiz.letra; r2: raiz.t.pixelado ? 0 : 8; acento: raiz.acento }
  }

  component Texto: Text {
    color: raiz.tinta
    font.family: raiz.letra
    font.pixelSize: 13; font.variableAxes: ({ "opsz": 10.5 })
    textFormat: Text.PlainText
  }
  component Chip: Rectangle {
    id: ch
    property string texto
    property bool fuerte: false
    signal pulsar()
    width: tc.implicitWidth + 24; height: 30; radius: raiz.t.pixelado ? 0 : 15
    color: fuerte ? raiz.acento : zc.containsMouse || activeFocus ? raiz.velo(0.1) : "transparent"
    border.width: activeFocus ? 2 : 1; border.color: activeFocus ? raiz.c.texto : fuerte ? raiz.acento : raiz.velo(0.14)
    activeFocusOnTab: true
    Accessible.role: Accessible.Button; Accessible.name: texto
    Keys.onReturnPressed: ch.pulsar()
    Keys.onSpacePressed: ch.pulsar()
    Texto { id: tc; anchors.centerIn: parent; text: ch.texto; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); font.bold: ch.fuerte; color: ch.fuerte ? raiz.sobre(raiz.acento) : raiz.c.texto }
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
      width: Math.min(parent.width, parent.height) - 2; height: width
      radius: raiz.t.pixelado ? 0 : width / 2
      // 2.3, Fluent (como el calendario de Windows 11): hoy, relleno del acento; el elegido, con un aro.
      readonly property bool lleno: di.hoy
      color: di.hoy && raiz.estilo === "hora" ? (raiz.pastilla ? raiz.tinta : raiz.acento)
             : lleno ? raiz.acento : zd.containsMouse ? raiz.velo(0.1) : "transparent"
      border.width: di.elegido && !di.hoy ? 1.5 : 0
      border.color: raiz.acento
      scale: lleno || di.elegido ? 1 : 0.92
      Behavior on scale { enabled: barra.mover; NumberAnimation { duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0, 1, 1, 1] } }
      Behavior on color { ColorAnimation { duration: 150 } }
    }
    Onda { anchors.centerIn: parent; width: Math.min(parent.width, parent.height) - 6; height: width; radius: width / 2; pulsado: zd.pressed; color: raiz.tinta }
    Texto {
      anchors.centerIn: parent
      text: di.d.getDate()
      font.pixelSize: 13; font.variableAxes: ({ "opsz": 10.5 })
      font.bold: di.hoy
      color: di.hoy && raiz.estilo === "hora" ? (raiz.pastilla ? raiz.fondoHora : raiz.sobre(raiz.acento))
             : di.hoy ? raiz.sobre(raiz.acento) : raiz.tinta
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
    property real alto: lado
    property bool cabecera: true
    spacing: 0
    Item {
      visible: me.cabecera
      width: 7 * me.lado; height: 30
      Texto { anchors.verticalCenter: parent.verticalCenter; x: 4
              text: Qt.locale().standaloneMonthName(raiz.mes, Locale.LongFormat).replace(/^./, function(x) { return x.toUpperCase() }) + (raiz.anio !== raiz.ahora.getFullYear() ? " " + raiz.anio : "")
              font.bold: true; font.pixelSize: 14; font.variableAxes: ({ "opsz": 10.5 }) }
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
            Text { anchors.centerIn: parent; text: modelData[0]; font.family: "Segoe Fluent Icons"; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); color: raiz.tinta }
            MouseArea { id: zf; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.pasar(modelData[1]) }
          }
        }
      }
    }
    Row {
      Repeater { model: 7; Texto { width: me.lado; height: 24; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter; text: raiz.nombreDia(index).toUpperCase(); color: raiz.tenue; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }) } }
    }
    Grid {
      columns: 7
      Repeater { model: raiz.dias; Dia { d: modelData; lado: me.lado; height: me.alto } }
      WheelHandler { onWheel: function(w) { raiz.pasar(w.angleDelta.y > 0 ? -1 : 1) } }
    }
  }

  Column {
    id: cuerpo
    objectName: "escalon"          // 2.2: sus filas entran escalonadas (barra/emergente.py)
    x: raiz.estilo === "tarjeta" ? 12 : 14; y: raiz.arriba + (raiz.estilo === "tarjeta" ? 8 : 16)
    width: raiz.width - 2 * x
    spacing: raiz.estilo === "tarjeta" ? 4 : 10

    // ===== «tarjeta» (2.3, como la maqueta): la fecha de hoy (o el mes que se ve) y las flechas =====
    Item {
      visible: raiz.estilo === "tarjeta"
      width: parent.width; height: 40
      readonly property bool esteMes: raiz.mes === raiz.ahora.getMonth() && raiz.anio === raiz.ahora.getFullYear()
      Texto { x: 4; anchors.verticalCenter: parent.verticalCenter; font.bold: true; font.pixelSize: 14
              text: parent.esteMes ? raiz.ahora.toLocaleDateString(Qt.locale(), "dddd, d 'de' MMMM")
                                   : Qt.locale().standaloneMonthName(raiz.mes, Locale.LongFormat) + " de " + raiz.anio
              Accessible.role: Accessible.Heading; Accessible.name: text
              MouseArea { anchors.fill: parent; enabled: !parent.parent.esteMes; cursorShape: Qt.PointingHandCursor; onClicked: raiz.volverAHoy() } }
      Row {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Repeater {
          model: [["\uE70E", -1, "Mes anterior"], ["\uE70D", 1, "Mes siguiente"]]
          Rectangle {
            width: 30; height: 30; radius: raiz.t.pixelado ? 0 : 4
            color: zfl.pressed ? raiz.velo(0.05) : zfl.containsMouse || activeFocus ? raiz.velo(0.1) : "transparent"
            activeFocusOnTab: true
            Accessible.role: Accessible.Button; Accessible.name: modelData[2]
            Keys.onReturnPressed: raiz.pasar(modelData[1])
            Text { anchors.centerIn: parent; text: modelData[0]; font.family: "Segoe Fluent Icons"; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); color: raiz.tenue }
            MouseArea { id: zfl; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.pasar(modelData[1]) }
          }
        }
      }
    }
    Item {
      visible: raiz.estilo === "hoy"
      width: parent.width; height: 24
      Texto { x: 4; anchors.verticalCenter: parent.verticalCenter; font.bold: true; font.pixelSize: 14
              text: raiz.ahora.toLocaleDateString(Qt.locale(), "dddd, d 'de' MMMM") }
      Texto { anchors.right: parent.right; anchors.rightMargin: 4; anchors.verticalCenter: parent.verticalCenter; color: raiz.tenue; font.features: { "tnum": 1 }
              text: Qt.formatTime(raiz.ahora, raiz.t.reloj || "HH:mm") }
    }
    Rectangle { visible: raiz.estilo === "hoy"; width: parent.width; height: 1; color: raiz.velo(0.08) }

    // ===== «tarjeta»: el mes (el tiempo y los temporizadores, debajo) =====
    Mes { visible: raiz.estilo === "tarjeta"; lado: (cuerpo.width) / 7; alto: 40; cabecera: false }
    Item { visible: raiz.estilo === "tarjeta"; width: 1; height: 6 }

    // El tiempo, en una fila (como la maqueta): ahora, la ciudad con la máxima y la mínima, y tres horas.
    Rectangle {
      id: filaTiempo
      readonly property var ti: barra.tiempo || ({})
      readonly property var horas: (ti.horas || []).filter(function(h, i) { return i % 2 === 1 }).slice(0, 3)
      visible: raiz.estilo === "tarjeta" && !!ti.hay
      x: -cuerpo.x + 1; width: raiz.width - 2; height: 62
      color: "transparent"
      Rectangle { width: parent.width; height: 1; color: raiz.velo(0.08) }
      Text { id: iconoTi; x: 16; anchors.verticalCenter: parent.verticalCenter; text: filaTiempo.ti.icono || ""; font.family: "Segoe UI Emoji"; font.pixelSize: 22 }
      Column {
        x: iconoTi.x + iconoTi.width + 12; anchors.verticalCenter: parent.verticalCenter
        width: filaHoras.x - x - 8
        spacing: 1
        Texto { width: parent.width; elide: Text.ElideRight; font.bold: true
                text: (filaTiempo.ti.grados || "").replace("°", " °C") + (filaTiempo.ti.texto ? " · " + filaTiempo.ti.texto : "") }
        Texto { width: parent.width; elide: Text.ElideRight; color: raiz.tenue; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); visible: text !== ""
                text: (filaTiempo.ti.ciudad || "") + (filaTiempo.ti.maxima ? " · máx " + filaTiempo.ti.maxima + ", mín " + filaTiempo.ti.minima : "") }
      }
      Row {
        id: filaHoras
        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
        spacing: 14
        Repeater {
          model: filaTiempo.horas
          Column {
            spacing: 2
            Accessible.role: Accessible.StaticText
            Accessible.name: "A las " + modelData.hora + ": " + modelData.grados
            Texto { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.hora + " h"; color: raiz.tenue; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }) }
            Texto { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.grados; font.bold: true; font.pixelSize: 13 }
          }
        }
      }
    }

    // 2.2: el tiempo de las próximas horas (si hay ciudad elegida), en tarjetitas.
    Row {
      id: horas
      readonly property var lista: (barra.tiempo && barra.tiempo.horas) || []
      visible: raiz.estilo === "hoy" && lista.length > 0
      width: parent.width
      spacing: 6
      Repeater {
        model: horas.lista
        Rectangle {
          width: (horas.width - (horas.lista.length - 1) * horas.spacing) / horas.lista.length; height: 64
          radius: raiz.r2
          color: index === 0 ? raiz.velo(0.1) : raiz.velo(0.05)
          border.width: 1; border.color: raiz.velo(index === 0 ? 0.1 : 0.05)
          Accessible.role: Accessible.StaticText
          Accessible.name: "A las " + modelData.hora + ": " + modelData.grados
          Column {
            anchors.centerIn: parent
            spacing: 1
            Texto { anchors.horizontalCenter: parent.horizontalCenter; text: index === 0 ? "Ahora" : modelData.hora + " h"; color: raiz.tenue; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }) }
            Texto { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.icono; font.family: "Segoe UI Emoji"; font.pixelSize: 16 }
            Texto { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.grados; font.bold: true; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }) }
          }
        }
      }
    }
    Item {
      visible: raiz.estilo === "hora"
      width: parent.width; height: 30
      Texto { anchors.verticalCenter: parent.verticalCenter; text: Qt.formatTime(raiz.ahora, raiz.t.reloj || "HH:mm"); font.pixelSize: 20; font.variableAxes: ({ "opsz": 36 }); font.bold: true }
      Texto { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; color: raiz.tenue; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 })
              text: raiz.ahora.toLocaleDateString(Qt.locale(), "ddd d MMM") }
    }

    // ===== «hora»: la semana, y el mes al desplegarlo =====
    Column {
      visible: raiz.estilo === "hora" && !raiz.mesAbierto
      Row { Repeater { model: 7; Texto { width: 34; horizontalAlignment: Text.AlignHCenter; text: raiz.nombreDia(index).toUpperCase(); color: raiz.tenue; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }) } } }
      Row { Repeater { model: raiz.semana; Dia { d: modelData; lado: 34 } } }
    }
    Mes { visible: raiz.estilo === "hora" && raiz.mesAbierto; lado: 34 }
    Chip {
      visible: raiz.estilo === "hora"
      anchors.horizontalCenter: parent.horizontalCenter
      texto: raiz.mesAbierto ? "Ver solo la semana" : "Ver el mes"
      onPulsar: raiz.mesAbierto = !raiz.mesAbierto
    }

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
          Texto { anchors.verticalCenter: parent.verticalCenter; font.bold: true; font.pixelSize: 14; font.variableAxes: ({ "opsz": 10.5 })
                  text: raiz.mismoDia(raiz.elegido, raiz.ahora) ? "Hoy" : raiz.elegido.toLocaleDateString(Qt.locale(), "dddd d") }
          Texto { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; color: raiz.tenue; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 })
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
          text: "Borrar lo de este día"; color: raiz.acento; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 })
          MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: barra.historial.vaciar(raiz.iso(raiz.elegido)) }
        }
      }
    }

  }

  // ===== pie (2.3: una franja algo más oscura, como el de Windows 11) =====
  Rectangle {
    id: pieCal
    visible: raiz.estilo !== "hora"
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 1 }
    height: 48
    color: raiz.pieColor
    bottomLeftRadius: raiz.radio - 1; bottomRightRadius: raiz.radio - 1
    Rectangle { width: parent.width; height: 1; color: raiz.velo(0.08) }
    Item {
      x: 12; width: parent.width - 28; height: parent.height
      Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6
        Chip { texto: "5 min"; onPulsar: { barra.temporizador(5, false); ventana.cerrar() } }
        Chip { texto: "15 min"; onPulsar: { barra.temporizador(15, false); ventana.cerrar() } }
        Chip { texto: "Pomodoro"; onPulsar: { barra.temporizador(barra.minutosPomodoro, true); ventana.cerrar() }
               Accessible.name: "Pomodoro de " + barra.minutosPomodoro + " minutos" }
      }
      // Enfoque: la concentración (la isla solo avisa de lo importante); encendido, del acento.
      Texto {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        text: "Enfoque"; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 })
        color: barra.concentrado ? raiz.acento : raiz.tenue; font.bold: barra.concentrado
        Accessible.role: Accessible.CheckBox; Accessible.name: "Enfoque"; Accessible.checked: barra.concentrado
        MouseArea { anchors.fill: parent; anchors.margins: -8; cursorShape: Qt.PointingHandCursor; onClicked: barra.concentrarse(!barra.concentrado) }
      }
    }
  }
}

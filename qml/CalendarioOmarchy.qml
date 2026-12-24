import QtQuick

// El calendario de Omarchy: el mes, el tiempo y el temporizador. Rueda o flechas laterales, otro mes.
MarcoOmarchy {
  id: raiz
  property date hoy: new Date()
  property int mes: hoy.getMonth()
  property int anio: hoy.getFullYear()
  readonly property int primero: (new Date(anio, mes, 1).getDay() + 6) % 7
  readonly property int dias: new Date(anio, mes + 1, 0).getDate()
  readonly property var w: barra.tiempo
  readonly property real celda: (width - 2 * aire) / 7
  function semana(d) { var x = new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate())); x.setUTCDate(x.getUTCDate() + 4 - (x.getUTCDay() || 7)); return Math.ceil(((x - Date.UTC(x.getUTCFullYear(), 0, 1)) / 86400000 + 1) / 7) }
  function pasar(n) { var d = new Date(anio, mes + n, 1); mes = d.getMonth(); anio = d.getFullYear() }
  onAbiertaChanged: if (abierta) { hoy = barra.horaFija ? new Date(barra.horaFija) : new Date(); mes = hoy.getMonth(); anio = hoy.getFullYear() }
  titulo: Qt.locale("es").toString(new Date(anio, mes, 1), "MMMM yyyy")
  alLado: mes === hoy.getMonth() && anio === hoy.getFullYear() ? "S" + semana(hoy) : ""
  Keys.onLeftPressed: pasar(-1)
  Keys.onRightPressed: pasar(1)

  Grid {
    columns: 7
    WheelHandler { onWheel: function(e) { raiz.pasar(e.angleDelta.y > 0 ? -1 : 1) } }
    Repeater {
      model: ["l", "m", "x", "j", "v", "s", "d"]
      Texto { width: raiz.celda; height: 28; horizontalAlignment: Text.AlignHCenter; text: modelData; color: raiz.c.tenue; font.pixelSize: 12 }
    }
    Repeater {
      model: 42
      Rectangle {
        readonly property int dia: index - raiz.primero + 1
        readonly property bool es: dia === raiz.hoy.getDate() && raiz.mes === raiz.hoy.getMonth() && raiz.anio === raiz.hoy.getFullYear()
        width: raiz.celda; height: 28
        color: es ? raiz.c.acento : "transparent"
        Texto { anchors.centerIn: parent; visible: parent.dia > 0 && parent.dia <= raiz.dias; text: parent.dia; font.pixelSize: 12; font.bold: parent.es; color: parent.es ? raiz.c.fondo : raiz.c.texto }
      }
    }
  }
  Row {
    width: parent.width
    FilaOmarchy { width: parent.width / 2; height: 34; texto: "← antes"; onPulsar: raiz.pasar(-1) }
    FilaOmarchy { width: parent.width / 2; height: 34; texto: "después →"; onPulsar: raiz.pasar(1) }
  }
  Item { width: parent.width; height: 14; Rectangle { y: 6; width: parent.width; height: 1; color: raiz.c.encima } }
  Item {
    visible: !!raiz.w.hay
    width: parent.width; height: 40
    Texto { x: 10; anchors.verticalCenter: parent.verticalCenter; text: raiz.w.grados || ""; font.pixelSize: 20 }
    Texto { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } width: parent.width - 100; horizontalAlignment: Text.AlignRight; elide: Text.ElideRight
            text: (raiz.w.texto || "") + (raiz.w.ciudad ? ", " + raiz.w.ciudad : ""); color: raiz.c.tenue }
  }
  FilaOmarchy {
    readonly property bool en: !!barra.cuenta.texto
    texto: en ? "Parar el temporizador" : "Pomodoro"; derecha: en ? barra.cuenta.texto : barra.minutosPomodoro + " min"
    onPulsar: { if (en) barra.parar_cuenta(); else barra.temporizador(0, true) }
  }
}

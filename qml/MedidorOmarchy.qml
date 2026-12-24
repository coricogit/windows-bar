import QtQuick

// Un deslizador plano y recto: se arrastra, con la rueda o con las flechas.
Item {
  id: med
  property string texto: ""
  property int valor: 0
  property real ladoTexto: texto === "" ? 0 : 108
  property bool apagado: false
  readonly property var c: barra.tema.colores
  // Mientras se arrastra manda el ratón: lo leído de Windows llega un poco después.
  property int pedido: -1
  readonly property int visto: pedido >= 0 ? pedido : Math.max(0, Math.min(100, valor))
  signal mover(int v)
  function pon(v) { v = Math.max(0, Math.min(100, Math.round(v))); if (v !== visto) { if (zona.pressed) pedido = v; mover(v) } }
  width: parent ? parent.width : 300
  height: 34
  activeFocusOnTab: true
  Accessible.role: Accessible.Slider
  Accessible.name: texto || "Volumen"
  Accessible.description: visto + " %"
  Keys.onLeftPressed: pon(visto - 5)
  Keys.onRightPressed: pon(visto + 5)
  Texto { width: med.ladoTexto - 10; anchors.verticalCenter: parent.verticalCenter; visible: med.texto !== ""; text: med.texto; elide: Text.ElideRight }
  Item {
    id: via
    x: med.ladoTexto; width: med.width - x; height: parent.height
    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 8; color: med.c.encima; border.width: 1; border.color: med.activeFocus ? med.c.texto : med.c.tenue }
    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: Math.round(parent.width * med.visto / 100); height: 8; color: med.apagado ? med.c.tenue : med.c.borde }
    Rectangle { anchors.verticalCenter: parent.verticalCenter; x: Math.round((parent.width - width) * med.visto / 100); width: 6; height: 18; color: med.c.texto }
    MouseArea {
      id: zona
      anchors.fill: parent; cursorShape: Qt.PointingHandCursor; preventStealing: true
      onPressed: function(e) { med.pon(e.x / width * 100) }
      onPositionChanged: function(e) { if (pressed) med.pon(e.x / width * 100) }
      onReleased: suelta.restart()
      onCanceled: suelta.restart()
      onWheel: function(w) { med.pon(med.visto + (w.angleDelta.y > 0 ? 2 : -2)) }
    }
    Timer { id: suelta; interval: 400; onTriggered: med.pedido = -1 }
  }
}

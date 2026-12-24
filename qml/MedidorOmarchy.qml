import QtQuick

// Un deslizador plano y recto, con su nombre y su número encima: se arrastra, con la rueda o con las flechas.
Item {
  id: med
  property string texto: ""
  property int valor: 0
  property string glifo: ""
  property bool apagado: false
  readonly property var c: barra.tema.colores
  // Mientras se arrastra manda el ratón: lo leído de Windows llega un poco después.
  property int pedido: -1
  readonly property int visto: pedido >= 0 ? pedido : Math.max(0, Math.min(100, valor))
  signal mover(int v)
  function pon(v) { v = Math.max(0, Math.min(100, Math.round(v))); if (v !== visto) { if (zona.pressed) pedido = v; mover(v) } }
  width: parent ? parent.width : 300
  height: 44
  activeFocusOnTab: true
  Accessible.role: Accessible.Slider
  Accessible.name: texto || "Volumen"
  Accessible.description: visto + " %"
  Keys.onLeftPressed: pon(visto - 5)
  Keys.onRightPressed: pon(visto + 5)
  Simbolo { id: dib; visible: med.glifo !== ""; y: 2; height: 20; glifo: med.glifo; font.pixelSize: 15 }
  Texto { x: dib.visible ? 25 : 0; y: 2; width: med.width - x - 44; height: 20; text: med.texto; elide: Text.ElideRight }
  Texto { anchors.right: parent.right; y: 2; height: 20; text: med.visto + "%" }
  Item {
    id: via
    y: 22; width: med.width; height: 22
    Rectangle { visible: med.activeFocus; anchors.fill: carril; anchors.margins: -3; color: "transparent"; border.width: 1; border.color: med.c.texto }
    Rectangle { id: carril; y: 5; width: parent.width; height: 6; color: med.c.encima; border.width: 1; border.color: med.c.tenue }
    Rectangle { y: 5; width: Math.round(parent.width * med.visto / 100); height: 6; color: med.apagado ? med.c.tenue : med.c.borde }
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

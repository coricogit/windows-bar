import QtQuick

// El paisaje del tema al pie de un menú (2.1): el mismo dibujo que el dock (los pinos del bosque, el brillo
// del original...), para que el menú vaya a juego con la barra. Va detrás de todo, dentro del fondo.
Item {
  id: pie
  property var t
  property real radio: 0
  anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 1 }
  height: t ? Math.min(34, t.alto || 0) : 0
  clip: true
  Loader {
    anchors.fill: parent
    active: !!pie.t && !!pie.t.fondoUrl && pie.width > 40 && pie.height > 10
    source: active ? pie.t.fondoUrl : ""
    opacity: pie.t && pie.t.adorno !== undefined ? pie.t.adorno : 1
    onLoaded: {
      item.radio = Qt.binding(function() { return pie.radio })
      item.desde = 0
      item.total = 0
      if (item.menu !== undefined) item.menu = true
    }
  }
}

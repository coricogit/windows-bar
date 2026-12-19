import QtQuick
import BarraTemas

// Una de las islas del dock (Barra → Más → Islas): el mismo fondo que el dock entero (color del tema,
// acrílico, filo de luz, sombra y paisaje), pero alrededor de una sola zona. Barra.qml pone una por zona.
Item {
  id: pieza
  property var t
  property real radio: 0
  // Al pasar el ratón por encima, la isla sube un poco y su sombra se alarga.
  property bool alzada: false
  // El sol o la luna del paisaje, solo en una de las islas (la del final).
  property bool conAstro: true
  readonly property var c: t.colores
  readonly property bool conSombra: !t.altoContraste

  // La sombra: los mismos aros que el dock, algo más largos cuando la isla está alzada.
  Item {
    visible: pieza.conSombra
    anchors.fill: parent
    Repeater {
      model: pieza.t.pixelado ? [] : [[1, 0.32], [2, 0.17], [3, 0.08], [4, 0.04]]
      Rectangle {
        property real d: modelData[0] * (pieza.alzada ? 1.5 : 1)
        x: -d; y: -d + (pieza.alzada ? 3 : 1)
        width: pieza.width + 2 * d; height: pieza.height + 2 * d
        radius: pieza.radio + d
        color: "transparent"
        border.width: 1.4
        border.color: Qt.rgba(0, 0, 0, modelData[1] * (pieza.t.clara ? 0.6 : 1) * (index === 3 && !pieza.alzada ? 0 : 1))
        Behavior on d { enabled: barra.animar; NumberAnimation { duration: 300; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2, 0, 0, 1, 1, 1] } }
      }
    }
    Rectangle { visible: pieza.t.pixelado; x: parent.width; y: 3; width: 3; height: parent.height; color: pieza.c.borde }
    Rectangle { visible: pieza.t.pixelado; x: 3; y: parent.height; width: parent.width; height: 3; color: pieza.c.borde }
  }

  Rectangle {
    id: fondo
    anchors.fill: parent
    radius: pieza.radio
    color: pieza.t.acrilico ? "transparent" : pieza.c.isla
    border.width: pieza.t.borde
    border.color: pieza.c.borde
    Behavior on color { ColorAnimation { duration: 350 } }
    Acrilico {
      visible: !!pieza.t.acrilico
      anchors { fill: parent; margins: pieza.t.borde }
      tinte: pieza.c.isla
      fuerza: pieza.t.acrilicoFuerza || 0
      radios: [pieza.radio, pieza.radio, pieza.radio, pieza.radio]
    }
    Rectangle {
      visible: pieza.t.fondoUrl !== "" && pieza.t.dentro
      anchors { fill: parent; margins: pieza.t.borde }
      radius: Math.max(0, parent.radius - pieza.t.borde)
      gradient: Gradient {
        GradientStop { position: 0; color: pieza.c.fondo2 }
        GradientStop { position: 1; color: pieza.c.fondo }
      }
    }
    // El paisaje del tema, dentro de la isla (como en los menús: a su medida).
    Loader {
      anchors { fill: parent; margins: pieza.t.borde }
      active: pieza.t.dentro && pieza.t.fondoUrl !== "" && pieza.width > 40
      source: active ? pieza.t.fondoUrl : ""
      opacity: pieza.t.adorno === undefined ? 1 : pieza.t.adorno
      onLoaded: {
        item.radio = Qt.binding(function() { return Math.max(0, pieza.radio - pieza.t.borde) })
        item.desde = 0
        item.total = 0
        if (item.sinAstro !== undefined) item.sinAstro = Qt.binding(function() { return !pieza.conAstro || !!pieza.t.maqueta })
      }
    }
    // El filo de luz por dentro, como el dock.
    Rectangle {
      visible: !pieza.t.pixelado && !pieza.t.altoContraste
      anchors { fill: parent; margins: pieza.t.borde }
      radius: Math.max(0, pieza.radio - pieza.t.borde)
      color: "transparent"
      border.width: 1
      border.color: Qt.rgba(1, 1, 1, pieza.t.clara ? 0.35 : 0.07)
    }
    Rectangle {
      visible: !pieza.t.pixelado && !pieza.t.altoContraste
      x: pieza.radio; width: Math.max(0, pieza.width - 2 * pieza.radio)
      y: pieza.t.borde; height: 1
      color: Qt.rgba(1, 1, 1, pieza.t.clara ? 0.6 : 0.13)
    }
  }
}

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
  readonly property var m3: (t && t.m3) ? t.m3 : ({})
  readonly property bool conSombra: !t.altoContraste && !transparente
  // Opacidad 0 %: el mismo velo que el dock y la píldora del centro (sin él, las piezas no se veían).
  readonly property bool transparente: t.opacidad === 0 && !t.altoContraste

  // Sombra ambiental suave por aros (sin halo oscuro marcado) o dura 4 px en Píxel
  Item {
    visible: pieza.conSombra
    anchors.fill: parent
    Repeater {
      model: pieza.t.pixelado ? [] : [[1, 0.16], [2, 0.08], [3, 0.04], [4, 0.02]]
      Rectangle {
        property real d: modelData[0] * (pieza.alzada ? 1.5 : 1)
        x: -d; y: -d + (pieza.alzada ? 3 : 1)
        width: pieza.width + 2 * d; height: pieza.height + 2 * d
        radius: pieza.radio + d
        color: "transparent"
        border.width: 1.2
        border.color: Qt.rgba(0, 0, 0, modelData[1] * (pieza.t.clara ? 0.55 : 1) * (index === 3 && !pieza.alzada ? 0 : 1))
        Behavior on d { enabled: typeof barra === "undefined" || !barra || barra.animar; NumberAnimation { duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0, 1, 1, 1] } }
      }
    }
    Rectangle { visible: pieza.t.pixelado; x: parent.width; y: 4; width: 4; height: parent.height; color: pieza.c.borde }
    Rectangle { visible: pieza.t.pixelado; x: 4; y: parent.height; width: parent.width; height: 4; color: pieza.c.borde }
  }

  Rectangle {
    id: fondo
    anchors.fill: parent
    radius: pieza.radio
    color: pieza.t.acrilico ? "transparent"
           : pieza.transparente ? pieza.t.velo || (pieza.t.clara ? Qt.rgba(1, 1, 1, 0.28) : Qt.rgba(0.05, 0.06, 0.09, 0.32)) : pieza.c.isla
    border.width: pieza.t.pixelado ? Math.max(2, pieza.t.borde) : (pieza.t.altoContraste ? Math.max(1, pieza.t.borde) : 1)
    border.color: pieza.t.altoContraste ? pieza.c.borde : (pieza.t.linea || (pieza.t.pixelado ? pieza.c.borde : "") || pieza.m3.outline || pieza.c.borde)
    Behavior on color { ColorAnimation { duration: 350 } }
    Acrilico {
      visible: !!pieza.t.acrilico
      anchors { fill: parent; margins: parent.border.width }
      tinte: pieza.c.isla
      fuerza: pieza.t.acrilicoFuerza || 0
      radios: [pieza.radio, pieza.radio, pieza.radio, pieza.radio]
    }
    Rectangle {
      visible: pieza.t.fondoUrl !== "" && pieza.t.dentro && !pieza.transparente
      anchors { fill: parent; margins: parent.border.width }
      radius: Math.max(0, parent.radius - parent.border.width)
      gradient: Gradient {
        GradientStop { position: 0; color: pieza.c.fondo2 }
        GradientStop { position: 1; color: pieza.c.fondo }
      }
    }
    // El paisaje del tema, dentro de la isla (como en los menús: a su medida).
    Loader {
      anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: parent.border.width }
      height: Math.round((parent.height - 2 * parent.border.width) * (pieza.t.pie || 1))
      active: pieza.t.dentro && pieza.t.fondoUrl !== "" && pieza.width > 40
      source: active ? pieza.t.fondoUrl : ""
      opacity: pieza.t.adorno === undefined ? 1 : pieza.t.adorno
      onLoaded: {
        item.radio = Qt.binding(function() { return Math.max(0, pieza.radio - fondo.border.width) })
        if (item.pie !== undefined) item.pie = Qt.binding(function() { return (pieza.t.pie || 1) < 1 })
        item.desde = 0
        item.total = 0
        if (item.sinAstro !== undefined) item.sinAstro = Qt.binding(function() { return !pieza.conAstro || !!pieza.t.maqueta })
      }
    }
  }
}

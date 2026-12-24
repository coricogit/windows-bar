import QtQuick

// Globo flotante de música v4.0 Fluent Studio (modo clásico):
// Mini reproductor sin robo de foco con filo especular superior, sombra dura 4 px en Píxel Studio y
// controles de rueda para el volumen de la app que suena.
Item {
  id: raiz
  property bool abierta: false
  readonly property var b: (typeof barra !== "undefined" && barra) ? barra : null
  readonly property var t: b ? b.tema : ({})
  readonly property var c: (t && t.colores) ? t.colores : ({ fondo: "#202020", texto: "#FFFFFF", tenue: "#A0A0A0",
                                                             borde: "#40FFFFFF", acento: "#4CC2FF" })
  readonly property var cancion: b ? (b.cancion || ({})) : ({})
  readonly property bool pixelado: !!(t && t.pixelado)
  readonly property bool altoContraste: !!(t && t.altoContraste)
  readonly property real sombraPx: pixelado && !altoContraste && !(t && t.omarchy) ? 4 : 0
  readonly property real radio: pixelado ? 0 : 12
  function velo(a) { var k = Qt.lighter(c.texto, 1.0); return Qt.rgba(k.r, k.g, k.b, a) }
  readonly property color fondo: { var k = Qt.lighter(c.fondo || "#202020", 1.0); return Qt.rgba(k.r, k.g, k.b, 1) }
  readonly property color acento: c.acento_grafico || c.acento || "#4CC2FF"
  width: 256 + sombraPx
  height: col.implicitHeight + 22 + sombraPx
  Accessible.role: Accessible.Dialog
  Accessible.name: "Música: " + (cancion.titulo || "") + ", " + (cancion.artista || "")

  HoverHandler { onHoveredChanged: if (raiz.b) raiz.b.globo_encima(hovered) }

  property real parte: 0
  Timer {
    interval: 500; repeat: true; triggeredOnStart: true; running: raiz.abierta
    onTriggered: {
      var s = raiz.cancion, d = s.duracion || 0
      var p = Math.min(d, (s.posicion || 0) + (s.sonando && s.leido ? Date.now() / 1000 - s.leido : 0))
      raiz.parte = d > 0 ? p / d : 0
    }
  }

  // Sombra dura 4 px en Píxel Studio
  Rectangle {
    visible: raiz.sombraPx > 0
    x: raiz.sombraPx; y: raiz.sombraPx
    width: parent.width - raiz.sombraPx; height: parent.height - raiz.sombraPx
    color: raiz.c.borde || "#120D24"
  }

  Rectangle {
    id: marco
    x: 0; y: 0
    width: parent.width - raiz.sombraPx; height: parent.height - raiz.sombraPx
    radius: raiz.radio
    color: "transparent"
    border.width: raiz.pixelado ? 2 : 1
    border.color: raiz.c.borde && Qt.lighter(raiz.c.borde, 1.0).a > 0.06 ? raiz.c.borde : raiz.velo(0.16)
    VidrioMenu { fondo: raiz.fondo; radio: raiz.radio }
    Rectangle {
      visible: !raiz.pixelado && !raiz.altoContraste
      x: raiz.radio; width: Math.max(0, parent.width - 2 * raiz.radio); y: 1; height: 1
      color: Qt.rgba(1, 1, 1, raiz.t && raiz.t.clara ? 0.55 : 0.14)
    }
  }

  Column {
    id: col
    x: 11; y: 11
    width: marco.width - 22
    spacing: 8
    Row {
      spacing: 10
      width: parent.width
      Rectangle {
        width: 40; height: 40
        radius: raiz.pixelado ? 0 : 8
        color: raiz.velo(0.08)
        clip: true
        Image {
          id: portada
          anchors.fill: parent
          visible: status === Image.Ready
          source: raiz.cancion.portada || ""
          sourceSize: Qt.size(Math.round(40 * Screen.devicePixelRatio), Math.round(40 * Screen.devicePixelRatio))
          fillMode: Image.PreserveAspectCrop
          smooth: !raiz.pixelado || !!raiz.t.omarchy
        }
        Texto {
          visible: !portada.visible
          anchors.centerIn: parent
          text: "\uEC4F"
          font.family: "Segoe Fluent Icons"; font.pixelSize: 16; _opsz: 10.5; font.bold: false
          color: raiz.acento
        }
      }
      Column {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 50
        spacing: 1
        Texto {
          width: parent.width
          text: raiz.cancion.titulo || "Sin título"
          elide: Text.ElideRight
          font.pixelSize: 13; _opsz: 10.5; font.bold: true
          color: raiz.c.texto
        }
        Texto {
          width: parent.width
          text: raiz.cancion.artista || ""
          visible: text !== ""
          elide: Text.ElideRight
          font.pixelSize: 12; _opsz: 8; font.bold: false
          color: raiz.c.tenue
        }
      }
    }
    Row {
      width: parent.width
      spacing: 2
      Item {
        width: parent.width - 3 * 32 - 6
        height: 30
        Rectangle {
          anchors.verticalCenter: parent.verticalCenter
          width: parent.width - 8; height: 3; radius: raiz.pixelado ? 0 : 1.5
          color: raiz.velo(0.16)
          Rectangle {
            width: parent.width * Math.max(0, Math.min(1, raiz.parte)); height: parent.height; radius: parent.radius
            color: raiz.acento
            Behavior on width { enabled: !!raiz.b && raiz.b.mover; NumberAnimation { duration: 500 } }
          }
        }
      }
      Repeater {
        model: [["anterior", "\uE892", "Anterior"], ["pausa", raiz.cancion.sonando ? "\uE769" : "\uE768", "Pausa o seguir"],
                ["siguiente", "\uE893", "Siguiente"]]
        Rectangle {
          width: 32; height: 30
          radius: raiz.pixelado ? 0 : 6
          color: zb.pressed ? raiz.velo(0.06) : zb.containsMouse ? raiz.velo(0.12) : "transparent"
          Behavior on color { ColorAnimation { duration: 120 } }
          Accessible.role: Accessible.Button
          Accessible.name: modelData[2]
          Accessible.onPressAction: if (raiz.b) raiz.b.accion(modelData[0])
          Texto {
            anchors.centerIn: parent
            text: modelData[1]
            font.family: "Segoe Fluent Icons"; font.pixelSize: 12; _opsz: 8; font.bold: false
            color: raiz.c.texto
          }
          MouseArea { id: zb; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (raiz.b) raiz.b.accion(modelData[0]) }
        }
      }
    }
  }
  MouseArea {
    anchors.fill: parent
    z: -1
    acceptedButtons: Qt.NoButton
    onWheel: function(w) { if (raiz.b) raiz.b.volumen_musica(w.angleDelta.y > 0 ? 5 : -5) }
  }
}

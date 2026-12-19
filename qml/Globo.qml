import QtQuick

// 2.3: el globo de la música. Al dejar el ratón sobre el círculo de la música (la barra no crece), un mini
// reproductor flota encima: portada, título y artista, lo que lleva la canción y anterior, pausa y siguiente.
// No se lleva el foco (barra/emergente.py, foco=False); se va al apartar el ratón de los dos.
Item {
  id: raiz
  property bool abierta: false
  readonly property var t: barra.tema
  readonly property var c: t.colores
  readonly property real radio: t.pixelado ? 0 : 8
  function velo(a) { var k = Qt.lighter(c.texto, 1.0); return Qt.rgba(k.r, k.g, k.b, a) }
  readonly property color fondo: { var k = Qt.lighter(c.fondo, 1.0); return Qt.rgba(k.r, k.g, k.b, 1) }
  readonly property color acento: c.acento_grafico || c.acento
  width: 248
  height: col.implicitHeight + 20
  Accessible.role: Accessible.Dialog
  Accessible.name: "Música: " + (barra.cancion.titulo || "") + ", " + (barra.cancion.artista || "")

  HoverHandler { onHoveredChanged: barra.globo_encima(hovered) }

  property real parte: 0
  Timer {
    interval: 500; repeat: true; triggeredOnStart: true; running: raiz.abierta
    onTriggered: {
      var s = barra.cancion, d = s.duracion || 0
      var p = Math.min(d, (s.posicion || 0) + (s.sonando && s.leido ? Date.now() / 1000 - s.leido : 0))
      raiz.parte = d > 0 ? p / d : 0
    }
  }

  Rectangle {
    anchors.fill: parent
    radius: raiz.radio
    color: "transparent"
    border.width: 1
    border.color: raiz.c.borde && Qt.lighter(raiz.c.borde, 1.0).a > 0.05 ? raiz.c.borde : raiz.velo(0.14)
    VidrioMenu { fondo: raiz.fondo; radio: raiz.radio }
  }

  Column {
    id: col
    x: 10; y: 10
    width: parent.width - 20
    spacing: 8
    Row {
      spacing: 10
      width: parent.width
      Rectangle {
        width: 40; height: 40
        radius: raiz.t.pixelado ? 0 : 6
        color: raiz.velo(0.08)
        clip: true
        Image {
          id: portada
          anchors.fill: parent
          visible: status === Image.Ready
          source: barra.cancion.portada || ""
          sourceSize: Qt.size(Math.round(40 * Screen.devicePixelRatio), Math.round(40 * Screen.devicePixelRatio))
          fillMode: Image.PreserveAspectCrop
          smooth: true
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
          text: barra.cancion.titulo || "Sin título"
          elide: Text.ElideRight
          font.pixelSize: 13; _opsz: 10.5; font.bold: true
          color: raiz.c.texto
        }
        Texto {
          width: parent.width
          text: barra.cancion.artista || ""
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
      Item {           // lo que lleva la canción, una raya fina
        width: parent.width - 3 * 32 - 6
        height: 30
        Rectangle {
          anchors.verticalCenter: parent.verticalCenter
          width: parent.width - 8; height: 3; radius: 1.5
          color: raiz.velo(0.16)
          Rectangle {
            width: parent.width * Math.max(0, Math.min(1, raiz.parte)); height: parent.height; radius: 1.5
            color: raiz.acento
            Behavior on width { enabled: barra.mover; NumberAnimation { duration: 500 } }
          }
        }
      }
      Repeater {
        model: [["anterior", "\uE892", "Anterior"], ["pausa", barra.cancion.sonando ? "\uE769" : "\uE768", "Pausa o seguir"],
                ["siguiente", "\uE893", "Siguiente"]]
        Rectangle {
          width: 32; height: 30
          radius: raiz.t.pixelado ? 0 : 4
          color: zb.pressed ? raiz.velo(0.06) : zb.containsMouse ? raiz.velo(0.1) : "transparent"
          Behavior on color { ColorAnimation { duration: 120 } }
          Accessible.role: Accessible.Button
          Accessible.name: modelData[2]
          Accessible.onPressAction: barra.accion(modelData[0])
          Texto {
            anchors.centerIn: parent
            text: modelData[1]
            font.family: "Segoe Fluent Icons"; font.pixelSize: 12; _opsz: 8; font.bold: false
            color: raiz.c.texto
          }
          MouseArea { id: zb; anchors.fill: parent; hoverEnabled: true; onClicked: barra.accion(modelData[0]) }
        }
      }
    }
  }
  MouseArea {             // la rueda: volumen de la música, como sobre el círculo
    anchors.fill: parent
    z: -1
    acceptedButtons: Qt.NoButton
    onWheel: function(w) { barra.volumen_musica(w.angleDelta.y > 0 ? 5 : -5) }
  }
}

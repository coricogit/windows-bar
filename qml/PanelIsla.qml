import QtQuick

// El panel de la isla dinámica (formato Isla): al pulsar la pastilla, todo lo que está en marcha
// (barra/actividades.py), lo más importante arriba, cada cosa con sus botones. 2.3: la música, arriba y como
// en la maqueta (la portada, el título, el artista, la salida, lo que lleva y sus tres botones).
FocusScope {
  id: raiz
  property bool abierta: false
  readonly property var t: barra.tema
  readonly property var c: t.colores
  readonly property var todas: barra.actividades || []
  readonly property var musica: { for (var i = 0; i < todas.length; i++) if (todas[i].id === "musica") return todas[i]; return null }
  readonly property var otras: todas.filter(function(a) { return a.id !== "musica" })
  readonly property real radio: t.pixelado ? 0 : 12          // 2.3, Fluent: las esquinas de Windows 11
  readonly property real r2: t.pixelado ? 0 : 8
  function velo(a) { var k = Qt.lighter(c.texto, 1.0); return Qt.rgba(k.r, k.g, k.b, a) }
  function tinta(tono) {
    return tono === "aviso" ? (c.atencion || "#E8912D") : tono === "alerta" ? (c.alerta || "#E5484D")
           : tono === "acento2" ? c.acento2 : (c.acento_grafico || c.acento)
  }
  function sobre(col) { return Qt.lighter(col, 1.0).hslLightness > 0.6 ? "#000000" : "#FFFFFF" }
  readonly property color fondo: { var k = Qt.lighter(c.fondo, 1.0); return Qt.rgba(k.r, k.g, k.b, Math.max(t.translucida ? 0.88 : 0.97, k.a)) }
  // Los botones de cada actividad: [lo que pide, texto o glifo, nombre para el lector, ¿glifo?]
  function botones(a) {
    if (a.id === "musica")
      return [["anterior", "", "Anterior", true], ["pausa", barra.cancion.sonando ? "" : "", "Pausa o seguir", true],
              ["siguiente", "", "Siguiente", true]]
    if (a.id === "microfono" && a.mudo)          // silenciado mientras alguien graba: activarlo, lo primero
      return [["activar", "Activar", "Activar el micrófono", false], ["ajustes", "Privacidad", "Abrir la privacidad del micrófono", false]]
    return ({ cuenta: [["parar", "Parar", "Parar el temporizador", false]],
              foco: [["salir", "Salir", "Salir de la concentración", false]],
              descarga: [["ir", "Ir", "Ir al programa", false]],
              microfono: [["ajustes", "Privacidad", "Abrir la privacidad del micrófono", false]],
              turbo: [["quitar", "Quitar", "Quitar Turbo", false]],
              modo: [["salir", "Salir", "Volver al modo estándar", false]] })[a.id] || []
  }
  width: otras.length > 0 ? 380 : 320
  height: (musica ? reproductor.height + 28 : cabeza.height + 18) + (otras.length > 0 || !musica ? lista.height + (musica ? 0 : 22) : 0)
          + (musica && otras.length > 0 ? 10 : 0)
  focus: true
  Keys.onEscapePressed: ventana.cerrar()
  Accessible.role: Accessible.Dialog
  Accessible.name: "Isla dinámica: lo que está en marcha"
  // Lo que lleva sonando la canción: se calcula aquí desde la última lectura.
  property real posicion: 0
  readonly property real duracion: barra.cancion.duracion || 0
  function minutos(s) { s = Math.max(0, Math.round(s)); return Math.floor(s / 60) + ":" + ("0" + s % 60).slice(-2) }
  Timer {
    interval: 1000; repeat: true; triggeredOnStart: true; running: raiz.abierta
    onTriggered: {
      var s = barra.cancion
      raiz.posicion = Math.min(raiz.duracion, (s.posicion || 0) + (s.sonando && s.leido ? Date.now() / 1000 - s.leido : 0))
    }
  }
  Rectangle {
    anchors.fill: parent
    radius: raiz.radio
    color: "transparent"          // lo pinta VidrioMenu: el escritorio difuminado y el color encima
    border.width: 1
    border.color: raiz.c.borde && Qt.lighter(raiz.c.borde, 1.0).a > 0.05 ? raiz.c.borde : raiz.velo(0.14)
    VidrioMenu { fondo: raiz.fondo; radio: raiz.radio }
  }
  // ===== la música (2.3, como la maqueta) =====
  Column {
    id: reproductor
    visible: !!raiz.musica
    x: 14; y: 14; width: parent.width - 28
    spacing: 12
    Row {
      width: parent.width
      spacing: 12
      Item {
        id: tapa
        width: 64; height: 64
        Rectangle {        // sin portada: un degradado del acento (como en la maqueta)
          visible: !tapaImg.visible
          anchors.fill: parent; radius: raiz.r2
          gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: raiz.c.acento_grafico || raiz.c.acento }
            GradientStop { position: 1; color: raiz.c.acento2 || raiz.c.acento }
          }
          Text { anchors.centerIn: parent; text: "\uE8D6"; font.family: "Segoe Fluent Icons"; font.pixelSize: 22; font.variableAxes: ({ "opsz": 36 })
                 color: raiz.sobre(raiz.c.acento_grafico || raiz.c.acento) }
        }
        Image {
          id: tapaImg
          anchors.fill: parent
          visible: source != "" && status === Image.Ready
          source: barra.cancion.portada || ""
          sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
          fillMode: Image.PreserveAspectCrop
          smooth: true
        }
      }
      Column {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - tapa.width - 12
        spacing: 2
        Text { width: parent.width; elide: Text.ElideRight; text: barra.cancion.titulo || (raiz.musica ? raiz.musica.titulo : "")
               color: raiz.c.texto; font.family: raiz.t.fuente; font.pixelSize: 14; font.variableAxes: ({ "opsz": 10.5 }); font.bold: true }
        Text { width: parent.width; elide: Text.ElideRight; visible: text !== ""; text: barra.cancion.artista || ""
               color: raiz.c.tenue; font.family: raiz.t.fuente; font.pixelSize: 13; font.variableAxes: ({ "opsz": 10.5 }) }
        Row {
          visible: barra.salidaSonido !== ""
          spacing: 6
          Text { anchors.verticalCenter: parent.verticalCenter; text: "\uE7F6"; font.family: "Segoe Fluent Icons"; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); color: raiz.c.tenue }
          Text { anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, reproductor.width - 100); elide: Text.ElideRight
                 text: barra.salidaSonido; color: raiz.c.tenue; font.family: raiz.t.fuente; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }) }
        }
      }
    }
    Row {                  // lo que lleva: 1:12 ━━━━──── 3:08
      visible: raiz.duracion > 0
      width: parent.width
      spacing: 8
      Text { id: va; anchors.verticalCenter: parent.verticalCenter; text: raiz.minutos(raiz.posicion); color: raiz.c.tenue
             font.family: raiz.t.fuente; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); font.features: { "tnum": 1 } }
      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - va.width - total.width - 16; height: 4; radius: raiz.t.pixelado ? 0 : 2
        color: raiz.velo(0.2)
        Rectangle { width: parent.width * Math.max(0, Math.min(1, raiz.posicion / Math.max(1, raiz.duracion))); height: parent.height; radius: parent.radius
                    color: raiz.c.acento_grafico || raiz.c.acento
                    Behavior on width { enabled: barra.mover; NumberAnimation { duration: 900; easing.type: Easing.Linear } } }
      }
      Text { id: total; anchors.verticalCenter: parent.verticalCenter; text: raiz.minutos(raiz.duracion); color: raiz.c.tenue
             font.family: raiz.t.fuente; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); font.features: { "tnum": 1 } }
    }
    Row {
      anchors.horizontalCenter: parent.horizontalCenter
      spacing: 8
      Repeater {
        model: [["anterior", "\uE892", "Anterior"], ["pausa", barra.cancion.sonando ? "\uE769" : "\uE768", "Reproducir o pausar"], ["siguiente", "\uE893", "Siguiente"]]
        Rectangle {
          readonly property bool play: modelData[0] === "pausa"
          readonly property color acento: raiz.c.acento_grafico || raiz.c.acento
          width: play ? 48 : 40; height: 40; radius: raiz.t.pixelado ? 0 : 6
          color: play ? (zr.pressed ? Qt.darker(acento, 1.08) : zr.containsMouse ? Qt.lighter(acento, 1.08) : acento)
                 : zr.pressed ? raiz.velo(0.05) : zr.containsMouse || activeFocus ? raiz.velo(0.1) : "transparent"
          border.width: activeFocus ? 2 : 0; border.color: raiz.c.texto
          activeFocusOnTab: true
          Accessible.role: Accessible.Button; Accessible.name: modelData[2]
          Accessible.onPressAction: barra.hacer_actividad("musica", modelData[0])
          Keys.onReturnPressed: barra.hacer_actividad("musica", modelData[0])
          Keys.onSpacePressed: barra.hacer_actividad("musica", modelData[0])
          Text { anchors.centerIn: parent; text: modelData[1]; font.family: "Segoe Fluent Icons"; font.pixelSize: 16; font.variableAxes: ({ "opsz": 10.5 })
                 color: parent.play ? raiz.sobre(parent.acento) : raiz.c.texto }
          MouseArea { id: zr; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: barra.hacer_actividad("musica", modelData[0]) }
        }
      }
    }
  }
  Rectangle {             // entre la música y lo demás
    visible: !!raiz.musica && raiz.otras.length > 0
    x: 1; width: parent.width - 2; y: reproductor.y + reproductor.height + 14; height: 1
    color: raiz.velo(0.08)
  }

  Item {
    id: cabeza
    visible: !raiz.musica
    x: 18; y: 12; width: parent.width - 36; height: 28
    Text { anchors.verticalCenter: parent.verticalCenter; text: "En marcha"; color: raiz.c.texto
           font.family: raiz.t.fuente; font.pixelSize: 14; font.variableAxes: ({ "opsz": 10.5 }); font.bold: true }
  }
  Column {
    id: lista
    objectName: "escalon"
    x: 12; y: raiz.musica ? reproductor.y + reproductor.height + 24 : cabeza.y + cabeza.height + 6
    width: parent.width - 24
    spacing: 6
    visible: raiz.otras.length > 0 || !raiz.musica
    Text {
      visible: raiz.todas.length === 0
      width: lista.width
      padding: 8
      wrapMode: Text.Wrap
      text: "Nada en marcha. Aquí salen la música, el temporizador, las descargas, el micrófono, Turbo y los modos."
      color: raiz.c.tenue
      font.family: raiz.t.fuente; font.pixelSize: 13; font.variableAxes: ({ "opsz": 10.5 })
    }
    Repeater {
      model: raiz.otras
      Rectangle {
        id: tarjeta
        readonly property var a: modelData
        readonly property color marca: raiz.tinta(a.tono)
        readonly property bool medida: (a.parte === undefined ? -1 : a.parte) >= 0
        readonly property bool musica: a.id === "musica"
        readonly property bool primera: index === 0
        width: lista.width
        height: Math.max(musica ? 96 : primera ? 76 : 60, textos.height + 22)
        radius: raiz.r2
        color: raiz.velo(primera ? 0.08 : 0.05)
        border.width: a.tono === "aviso" || a.tono === "alerta" ? 1 : 0
        border.color: marca
        Accessible.role: Accessible.ListItem
        Accessible.name: a.titulo + (a.detalle ? ". " + a.detalle : "")
        Item {               // la carátula, el icono del programa o el glifo; con medida, dentro de un aro
          id: cara
          x: 12; anchors.verticalCenter: parent.verticalCenter
          width: tarjeta.musica ? 72 : tarjeta.primera ? 52 : 40; height: width
          // 2.2: con música sonando, la portada «respira» despacio.
          SequentialAnimation on scale {
            running: tarjeta.musica && !!barra.cancion.sonando && raiz.abierta && barra.animar
            loops: Animation.Infinite
            onRunningChanged: if (!running) cara.scale = 1
            NumberAnimation { to: 1.04; duration: 1400; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1.0; duration: 1400; easing.type: Easing.InOutSine }
          }
          Rectangle {
            visible: !img.visible
            anchors.fill: parent
            radius: tarjeta.musica ? raiz.r2 : width / 2
            color: Qt.rgba(tarjeta.marca.r, tarjeta.marca.g, tarjeta.marca.b, 0.16)
          }
          Canvas {
            visible: tarjeta.medida
            anchors.fill: parent
            renderStrategy: Canvas.Cooperative
            readonly property real parte: Math.max(0, Math.min(1, tarjeta.a.parte || 0))
            readonly property color tinta: tarjeta.marca
            onParteChanged: requestPaint()
            onTintaChanged: requestPaint()
            onWidthChanged: requestPaint()
            onPaint: {
              var x = getContext("2d"), m = width / 2
              x.reset()
              x.lineWidth = 3
              x.lineCap = "round"
              x.strokeStyle = tinta
              x.beginPath(); x.arc(m, m, m - 2, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * parte); x.stroke()
            }
          }
          Image {
            id: img
            visible: (tarjeta.a.imagen || "") !== "" && status === Image.Ready
            anchors.centerIn: parent
            width: tarjeta.medida ? parent.width * 0.5 : parent.width; height: width
            sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
            source: tarjeta.a.imagen || ""
            fillMode: Image.PreserveAspectCrop
            smooth: true
          }
          Text {
            visible: !img.visible
            anchors.centerIn: parent
            text: tarjeta.a.icono || ""
            font.family: "Segoe Fluent Icons"; font.pixelSize: tarjeta.primera ? 20 : 16; font.variableAxes: ({ "opsz": (tarjeta.primera ? 20 : 16) >= 20 ? 36 : (tarjeta.primera ? 20 : 16) > 12 ? 10.5 : 8 })
            color: tarjeta.marca
          }
        }
        Column {
          id: textos
          anchors.left: cara.right; anchors.leftMargin: 12
          anchors.right: botonera.left; anchors.rightMargin: 8
          anchors.verticalCenter: parent.verticalCenter
          spacing: 3
          Text {
            width: parent.width
            text: tarjeta.a.titulo || ""
            elide: Text.ElideRight
            color: raiz.c.texto
            font.family: raiz.t.fuente; font.pixelSize: tarjeta.primera ? 14 : 13; font.variableAxes: ({ "opsz": (tarjeta.primera ? 14 : 13) >= 20 ? 36 : (tarjeta.primera ? 14 : 13) > 12 ? 10.5 : 8 }); font.bold: true
          }
          Text {
            visible: text !== ""
            width: parent.width
            text: tarjeta.a.detalle || ""
            wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
            color: raiz.c.tenue
            font.family: raiz.t.fuente; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 })
          }
          Rectangle {         // la barra: lo que lleva (o lo que lleva sonando la canción)
            readonly property real llena: tarjeta.musica ? (raiz.duracion > 0 ? raiz.posicion / raiz.duracion : -1)
                                                          : tarjeta.medida ? tarjeta.a.parte : -1
            visible: llena >= 0 && tarjeta.a.id !== "cuenta"
            width: parent.width; height: tarjeta.musica ? 6 : 4; radius: height / 2
            color: raiz.velo(0.16)
            Rectangle { id: hecho; width: parent.width * Math.max(0, Math.min(1, parent.llena)); height: parent.height; radius: height / 2; color: tarjeta.marca
                        Behavior on width { enabled: barra.mover; NumberAnimation { duration: 900; easing.type: Easing.Linear } } }
            Rectangle { visible: tarjeta.musica; x: hecho.width - width / 2; anchors.verticalCenter: parent.verticalCenter
                        width: 12; height: 12; radius: 6; color: tarjeta.marca }
          }
          Text {
            visible: tarjeta.musica && raiz.duracion > 0
            text: raiz.minutos(raiz.posicion) + " / " + raiz.minutos(raiz.duracion)
            color: raiz.c.tenue
            font.family: raiz.t.fuente; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 })
          }
        }
        Row {
          id: botonera
          anchors.right: parent.right; anchors.rightMargin: 10
          anchors.verticalCenter: parent.verticalCenter
          spacing: 4
          Repeater {
            model: raiz.botones(tarjeta.a)
            Rectangle {
              readonly property bool glifo: modelData[3]
              // 2.2: en la música, pausa va rellena y cambia de forma (cuadrada sonando, redonda parada).
              readonly property bool play: tarjeta.musica && modelData[0] === "pausa"
              readonly property bool principal: (!glifo && index === 0) || play
              width: play ? 44 : glifo ? 32 : tb.implicitWidth + 22; height: play ? 44 : 32
              radius: raiz.t.pixelado ? 0 : play ? (barra.cancion.sonando ? 12 : 22) : 16
              Behavior on radius { enabled: barra.mover; NumberAnimation { duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0, 1, 1, 1] } }
              anchors.verticalCenter: parent.verticalCenter
              color: principal ? (zb.containsMouse ? Qt.lighter(tarjeta.marca, 1.1) : tarjeta.marca)
                     : zb.containsMouse || activeFocus ? raiz.velo(0.16) : glifo ? "transparent" : raiz.velo(0.09)
              border.width: activeFocus ? 2 : 0
              border.color: raiz.c.texto
              activeFocusOnTab: true
              Accessible.role: Accessible.Button
              Accessible.name: modelData[2]
              Accessible.onPressAction: barra.hacer_actividad(tarjeta.a.id, modelData[0])
              Keys.onReturnPressed: barra.hacer_actividad(tarjeta.a.id, modelData[0])
              Keys.onSpacePressed: barra.hacer_actividad(tarjeta.a.id, modelData[0])
              Text {
                id: tb
                anchors.centerIn: parent
                text: modelData[1]
                color: parent.principal ? raiz.sobre(tarjeta.marca) : raiz.c.texto
                font.family: parent.glifo ? "Segoe Fluent Icons" : raiz.t.fuente
                font.pixelSize: parent.play ? 16 : parent.glifo ? 13 : 12; font.variableAxes: ({ "opsz": (parent.glifo ? 13 : 12) >= 20 ? 36 : (parent.glifo ? 13 : 12) > 12 ? 10.5 : 8 })
                font.bold: !parent.glifo
              }
              MouseArea { id: zb; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                          onClicked: barra.hacer_actividad(tarjeta.a.id, modelData[0]) }
            }
          }
        }
      }
    }
  }
}

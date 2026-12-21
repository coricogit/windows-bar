import QtQuick

// Panel de la Isla Dinámica v5.0 — Dank Material Edition (barra/actividades.py):
// Superficie Material 3 Expressive (26 px), reproductor con carátula que hace morphing,
// barra ondulada animada, botón Play/Pause expresivo y tarjetas tonales de actividades en vivo.
FocusScope {
  id: raiz
  property bool abierta: false
  readonly property var t: barra.tema
  readonly property var c: t.colores
  readonly property var m3: t.m3 || ({})
  readonly property var todas: barra.actividades || []
  readonly property var musica: { for (var i = 0; i < todas.length; i++) if (todas[i].id === "musica") return todas[i]; return null }
  readonly property var otras: todas.filter(function(a) { return a.id !== "musica" })
  readonly property bool pixelado: !!t.pixelado
  readonly property bool altoContraste: !!t.altoContraste
  readonly property real sombraPx: pixelado && !altoContraste ? 4 : 0
  readonly property real radio: pixelado ? 0 : 26
  readonly property real r2: pixelado ? 0 : 18
  function velo(a) { var k = Qt.lighter(c.texto, 1.0); return Qt.rgba(k.r, k.g, k.b, a) }
  function tinta(tono) {
    return tono === "aviso" ? (c.atencion || "#E8912D") : tono === "alerta" ? (m3.error || c.alerta || "#E5484D")
           : tono === "acento2" ? (m3.tertiary || c.acento2) : (m3.primary || c.acento_grafico || c.acento)
  }
  function sobre(col) { return Qt.lighter(col, 1.0).hslLightness > 0.6 ? "#000000" : "#FFFFFF" }
  readonly property color fondo: {
    var base = m3.surface || c.fondo
    var k = Qt.lighter(base, 1.0)
    return Qt.rgba(k.r, k.g, k.b, altoContraste ? 1.0 : Math.max(t.translucida ? 0.90 : 0.97, k.a))
  }
  readonly property color acento: m3.primary || c.acento_grafico || c.acento
  function botones(a) {
    if (a.id === "musica")
      return [["anterior", "\uE892", "Anterior", true], ["pausa", barra.cancion.sonando ? "\uE769" : "\uE768", "Pausa o seguir", true],
              ["siguiente", "\uE893", "Siguiente", true]]
    if (a.id === "microfono" && a.mudo)
      return [["activar", "Activar", "Activar el micrófono", false], ["ajustes", "Privacidad", "Abrir la privacidad del micrófono", false]]
    return ({ cuenta: [["parar", "Parar", "Parar el temporizador", false]],
              foco: [["salir", "Salir", "Salir de la concentración", false]],
              descarga: [["ir", "Ir", "Ir al programa", false]],
              microfono: [["ajustes", "Privacidad", "Abrir la privacidad del micrófono", false]],
              turbo: [["quitar", "Quitar", "Quitar Turbo", false]],
              modo: [["salir", "Salir", "Volver al modo estándar", false]] })[a.id] || []
  }
  width: (otras.length > 0 ? 404 : 360) + sombraPx
  height: (musica ? reproductor.height + 32 : cabeza.height + 22) + (otras.length > 0 || !musica ? lista.height + (musica ? 0 : 24) : 0)
          + (musica && otras.length > 0 ? 12 : 0) + sombraPx
  focus: true
  Keys.onEscapePressed: ventana.cerrar()
  Accessible.role: Accessible.Dialog
  Accessible.name: "Isla dinámica: lo que está en marcha"

  property real posicion: 0
  readonly property real duracion: barra.cancion.duracion || 0
  property real faseOnda: 0
  function minutos(s) { s = Math.max(0, Math.round(s)); return Math.floor(s / 60) + ":" + ("0" + s % 60).slice(-2) }
  Timer {
    interval: 1000; repeat: true; triggeredOnStart: true; running: raiz.abierta
    onTriggered: {
      var s = barra.cancion
      raiz.posicion = Math.min(raiz.duracion, (s.posicion || 0) + (s.sonando && s.leido ? Date.now() / 1000 - s.leido : 0))
    }
  }
  NumberAnimation on faseOnda {
    running: raiz.abierta && !!raiz.musica && !!barra.cancion.sonando && barra.animar && barra.mover && !raiz.pixelado
    from: 0; to: Math.PI * 2; duration: 1800; loops: Animation.Infinite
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
    border.color: raiz.pixelado ? (raiz.c.borde || raiz.acento) : (raiz.m3.outline || raiz.velo(0.16))
    clip: true
    VidrioMenu { fondo: raiz.fondo; radio: raiz.radio }
    Rectangle {
      visible: !!raiz.musica && !raiz.pixelado && !raiz.altoContraste
      anchors { left: parent.left; right: parent.right; top: parent.top; margins: 1 }
      height: 92
      radius: Math.max(0, raiz.radio - 1)
      opacity: 0.18
      gradient: Gradient {
        GradientStop { position: 0.0; color: raiz.acento }
        GradientStop { position: 1.0; color: "transparent" }
      }
    }
    Rectangle {
      visible: !raiz.pixelado && !raiz.altoContraste
      x: raiz.radio; width: parent.width - 2 * raiz.radio; y: 1; height: 1
      color: raiz.m3.spec || Qt.rgba(1, 1, 1, raiz.t.clara ? 0.55 : 0.16)
    }
  }

  // ===== Reproductor Dank Material =====
  Column {
    id: reproductor
    visible: !!raiz.musica
    x: 18; y: 16; width: marco.width - 36
    spacing: 14
    Row {
      width: parent.width
      spacing: 14
      Rectangle {
        id: tapa
        width: 68; height: 68
        radius: raiz.pixelado ? 0 : (barra.cancion.sonando ? 24 : 16)
        Behavior on radius { enabled: barra.animar; SpringAnimation { spring: 4.5; damping: 0.34 } }
        clip: true
        color: raiz.m3.primaryCont || raiz.acento
        Rectangle {
          visible: !tapaImg.visible
          anchors.fill: parent; radius: parent.radius
          gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: raiz.acento }
            GradientStop { position: 1; color: raiz.m3.tertiary || raiz.c.acento2 || raiz.acento }
          }
          Text { anchors.centerIn: parent; text: "\uE8D6"; font.family: "Segoe Fluent Icons"; font.pixelSize: 24; font.variableAxes: ({ "opsz": 36 })
                 color: raiz.m3.onPrimary || raiz.sobre(raiz.acento) }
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
        width: parent.width - tapa.width - 14
        spacing: 3
        Text { width: parent.width; elide: Text.ElideRight; text: barra.cancion.titulo || (raiz.musica ? raiz.musica.titulo : "")
               color: raiz.c.texto; font.family: raiz.t.fuente; font.pixelSize: 15; font.variableAxes: ({ "opsz": 10.5 }); font.bold: true }
        Text { width: parent.width; elide: Text.ElideRight; visible: text !== ""; text: barra.cancion.artista || ""
               color: raiz.c.tenue; font.family: raiz.t.fuente; font.pixelSize: 13; font.variableAxes: ({ "opsz": 10.5 }) }
        Row {
          visible: barra.salidaSonido !== "" || barra.cancion.sonando
          spacing: 6
          Row {
            visible: !!barra.cancion.sonando
            anchors.verticalCenter: parent.verticalCenter
            height: 11; spacing: 2.5
            Repeater {
              model: 4
              Rectangle {
                id: eqPanel
                anchors.bottom: parent.bottom
                width: raiz.pixelado ? 3 : 2.5; height: 4
                radius: raiz.pixelado ? 0 : 1.25
                color: index % 2 === 0 ? raiz.acento : (raiz.m3.tertiary || raiz.c.acento2 || raiz.acento)
                SequentialAnimation {
                  running: eqPanel.visible && raiz.abierta && barra.animar && barra.mover
                  loops: Animation.Infinite
                  onRunningChanged: if (!running) eqPanel.height = 5
                  PauseAnimation { duration: index * 100 }
                  NumberAnimation { target: eqPanel; property: "height"; to: 11 - (index % 2) * 2; duration: 320 + index * 45; easing.type: Easing.InOutSine }
                  NumberAnimation { target: eqPanel; property: "height"; to: 3; duration: 300 + index * 35; easing.type: Easing.InOutSine }
                }
              }
            }
          }
          Text { visible: barra.salidaSonido !== ""; anchors.verticalCenter: parent.verticalCenter; text: "\uE7F6"; font.family: "Segoe Fluent Icons"; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); color: raiz.c.tenue }
          Text { visible: barra.salidaSonido !== ""; anchors.verticalCenter: parent.verticalCenter; width: Math.min(implicitWidth, reproductor.width - 134); elide: Text.ElideRight
                 text: barra.salidaSonido; color: raiz.c.tenue; font.family: raiz.t.fuente; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }) }
        }
      }
    }

    // Progreso M3 Wavy (Canvas ondulado cuando suena)
    Row {
      visible: raiz.duracion > 0
      width: parent.width
      spacing: 8
      Text { id: va; anchors.verticalCenter: parent.verticalCenter; text: raiz.minutos(raiz.posicion); color: raiz.c.tenue
             font.family: raiz.t.fuente; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); font.features: { "tnum": 1 } }
      Canvas {
        id: ondaProgreso
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - va.width - total.width - 16; height: 14
        renderStrategy: Canvas.Cooperative
        readonly property real parte: Math.max(0, Math.min(1, raiz.posicion / Math.max(1, raiz.duracion)))
        readonly property real fase: raiz.faseOnda
        readonly property bool sonando: !!barra.cancion.sonando
        onParteChanged: requestPaint()
        onFaseChanged: requestPaint()
        onWidthChanged: requestPaint()
        onSonandoChanged: requestPaint()
        onPaint: {
          var ctx = getContext("2d")
          ctx.reset()
          var w = width, mid = height / 2, xFin = w * parte
          ctx.lineCap = "round"
          // Pista restante
          ctx.strokeStyle = raiz.m3.outline || raiz.velo(0.22)
          ctx.lineWidth = 3
          ctx.beginPath(); ctx.moveTo(Math.max(2, xFin), mid); ctx.lineTo(w - 2, mid); ctx.stroke()
          // Pista activa (ondulada M3 Expressive si suena)
          ctx.strokeStyle = raiz.acento
          ctx.lineWidth = 3.2
          ctx.beginPath()
          if (sonando && !raiz.pixelado && xFin > 6) {
            for (var x = 2; x <= xFin; x += 2) {
              var yy = mid + Math.sin(x * 0.24 - fase) * 2.6
              if (x === 2) ctx.moveTo(x, yy); else ctx.lineTo(x, yy)
            }
          } else {
            ctx.moveTo(2, mid); ctx.lineTo(Math.max(2, xFin), mid)
          }
          ctx.stroke()
        }
      }
      Text { id: total; anchors.verticalCenter: parent.verticalCenter; text: raiz.minutos(raiz.duracion); color: raiz.c.tenue
             font.family: raiz.t.fuente; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); font.features: { "tnum": 1 } }
    }

    // Controles expresivos (Play/Pause squircle <-> circle morph)
    Row {
      anchors.horizontalCenter: parent.horizontalCenter
      spacing: 10
      Repeater {
        model: [["anterior", "\uE892", "Anterior"], ["pausa", barra.cancion.sonando ? "\uE769" : "\uE768", "Reproducir o pausar"], ["siguiente", "\uE893", "Siguiente"]]
        Rectangle {
          readonly property bool play: modelData[0] === "pausa"
          width: play ? 52 : 42; height: 42
          radius: raiz.t.pixelado ? 0 : (play ? (barra.cancion.sonando ? 21 : 13) : 21)
          Behavior on radius { enabled: barra.animar; SpringAnimation { spring: 4.5; damping: 0.34 } }
          color: play ? (zr.pressed ? Qt.darker(raiz.acento, 1.08) : zr.containsMouse ? Qt.lighter(raiz.acento, 1.08) : raiz.acento)
                 : zr.pressed ? raiz.velo(0.06) : zr.containsMouse || activeFocus ? (raiz.m3.secondaryCont || raiz.velo(0.14)) : (raiz.m3.surfaceHigh || raiz.velo(0.08))
          border.width: activeFocus ? 2 : 0; border.color: raiz.c.texto
          Behavior on color { ColorAnimation { duration: 140 } }
          activeFocusOnTab: true
          Accessible.role: Accessible.Button; Accessible.name: modelData[2]
          Accessible.onPressAction: barra.hacer_actividad("musica", modelData[0])
          Keys.onReturnPressed: barra.hacer_actividad("musica", modelData[0])
          Keys.onSpacePressed: barra.hacer_actividad("musica", modelData[0])
          Text { anchors.centerIn: parent; text: modelData[1]; font.family: "Segoe Fluent Icons"; font.pixelSize: 16; font.variableAxes: ({ "opsz": 10.5 })
                 color: parent.play ? (raiz.m3.onPrimary || raiz.sobre(raiz.acento)) : raiz.c.texto }
          MouseArea { id: zr; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: barra.hacer_actividad("musica", modelData[0]) }
        }
      }
    }
  }
  Rectangle {
    visible: !!raiz.musica && raiz.otras.length > 0
    x: 16; width: marco.width - 32; y: reproductor.y + reproductor.height + 16; height: 1
    color: raiz.m3.outlineSubtle || raiz.velo(0.06)
  }

  Item {
    id: cabeza
    visible: !raiz.musica
    x: 18; y: 14; width: marco.width - 36; height: 32
    Row {
      anchors.verticalCenter: parent.verticalCenter; spacing: 8
      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 28; height: 28; radius: raiz.pixelado ? 0 : 10
        color: raiz.m3.primaryCont || Qt.rgba(raiz.acento.r, raiz.acento.g, raiz.acento.b, 0.2)
        Text { anchors.centerIn: parent; text: "\uE7C3"; font.family: "Segoe Fluent Icons"; font.pixelSize: 13; font.variableAxes: ({ "opsz": 10.5 }); color: raiz.m3.onPrimaryCont || raiz.acento }
      }
      Text { anchors.verticalCenter: parent.verticalCenter; text: "Actividades en vivo"; color: raiz.c.texto
             font.family: raiz.t.fuente; font.pixelSize: 14; font.variableAxes: ({ "opsz": 10.5 }); font.bold: true }
    }
  }

  Column {
    id: lista
    objectName: "escalon"
    x: 16; y: raiz.musica ? reproductor.y + reproductor.height + 26 : cabeza.y + cabeza.height + 8
    width: marco.width - 32
    spacing: 8
    visible: raiz.otras.length > 0 || !raiz.musica

    // Estado en reposo: acciones rápidas en píldora
    Column {
      visible: raiz.todas.length === 0
      width: lista.width
      spacing: 12
      Text {
        width: parent.width
        wrapMode: Text.Wrap
        text: "Todo tranquilo. Aquí aparecen música, temporizadores, descargas, micrófono y modos en vivo."
        color: raiz.c.tenue
        font.family: raiz.t.fuente; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 })
      }
      Row {
        spacing: 6
        Repeater {
          model: [["pomodoro", "\uE916", "Pomodoro"], ["15", "\uE916", "15 min"], ["foco", "\uE708", barra.concentrado ? "Salir foco" : "Enfoque"]]
          Rectangle {
            width: rowQuick.implicitWidth + 22; height: 32; radius: raiz.pixelado ? 0 : 16
            readonly property bool enc: modelData[0] === "foco" && barra.concentrado
            color: enc ? raiz.acento : zqIsla.containsMouse ? (raiz.m3.secondaryCont || raiz.velo(0.14)) : (raiz.m3.surfaceHigh || raiz.velo(0.08))
            border.width: raiz.pixelado ? 1 : 0; border.color: enc ? raiz.acento : (raiz.m3.outlineSubtle || raiz.velo(0.08))
            Behavior on color { ColorAnimation { duration: 140 } }
            Row {
              id: rowQuick
              anchors.centerIn: parent; spacing: 6
              Text { anchors.verticalCenter: parent.verticalCenter; text: modelData[1]; font.family: "Segoe Fluent Icons"; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 })
                     color: parent.parent.enc ? (raiz.m3.onPrimary || raiz.sobre(raiz.acento)) : raiz.acento }
              Text { anchors.verticalCenter: parent.verticalCenter; text: modelData[2]; font.family: raiz.t.fuente; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); font.bold: true
                     color: parent.parent.enc ? (raiz.m3.onPrimary || raiz.sobre(raiz.acento)) : raiz.c.texto }
            }
            MouseArea {
              id: zqIsla; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
              onClicked: {
                if (modelData[0] === "pomodoro") barra.temporizador(barra.minutosPomodoro, true)
                else if (modelData[0] === "15") barra.temporizador(15, false)
                else barra.concentrarse(!barra.concentrado)
                ventana.cerrar()
              }
            }
          }
        }
      }
    }

    Repeater {
      model: raiz.otras
      Rectangle {
        id: tarjeta
        readonly property var a: modelData
        readonly property color marca: raiz.tinta(a.tono)
        readonly property bool medida: (a.parte === undefined ? -1 : a.parte) >= 0
        readonly property bool primera: index === 0
        width: lista.width
        height: Math.max(primera ? 74 : 62, textos.height + 22)
        radius: raiz.r2
        color: primera ? (raiz.m3.surfaceHigh || raiz.velo(0.08)) : (raiz.m3.surfaceLow || raiz.velo(0.05))
        border.width: raiz.pixelado ? 1 : (a.tono === "aviso" || a.tono === "alerta" ? 1 : 0)
        border.color: a.tono === "aviso" || a.tono === "alerta" ? Qt.rgba(marca.r, marca.g, marca.b, 0.45) : (raiz.m3.outlineSubtle || raiz.velo(0.06))
        Accessible.role: Accessible.ListItem
        Accessible.name: a.titulo + (a.detalle ? ". " + a.detalle : "")
        Item {
          id: cara
          x: 12; anchors.verticalCenter: parent.verticalCenter
          width: tarjeta.primera ? 46 : 38; height: width
          Rectangle {
            visible: !img.visible
            anchors.fill: parent
            radius: raiz.pixelado ? 0 : (tarjeta.medida ? width / 2 : 14)
            color: Qt.rgba(tarjeta.marca.r, tarjeta.marca.g, tarjeta.marca.b, 0.18)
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
            font.family: "Segoe Fluent Icons"; font.pixelSize: tarjeta.primera ? 18 : 15; font.variableAxes: ({ "opsz": 10.5 })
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
            font.family: raiz.t.fuente; font.pixelSize: tarjeta.primera ? 14 : 13; font.variableAxes: ({ "opsz": 10.5 }); font.bold: true
          }
          Text {
            visible: text !== ""
            width: parent.width
            text: tarjeta.a.detalle || ""
            wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
            color: raiz.c.tenue
            font.family: raiz.t.fuente; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 })
          }
          Rectangle {
            readonly property real llena: tarjeta.medida ? tarjeta.a.parte : -1
            visible: llena >= 0 && tarjeta.a.id !== "cuenta"
            width: parent.width; height: 5; radius: height / 2
            color: raiz.velo(0.16)
            Rectangle { id: hecho; width: parent.width * Math.max(0, Math.min(1, parent.llena)); height: parent.height; radius: height / 2; color: tarjeta.marca
                        Behavior on width { enabled: barra.mover; NumberAnimation { duration: 900; easing.type: Easing.Linear } } }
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
              readonly property bool principal: !glifo && index === 0
              width: glifo ? 34 : tb.implicitWidth + 24; height: 32
              radius: raiz.t.pixelado ? 0 : 16
              anchors.verticalCenter: parent.verticalCenter
              color: principal ? (zb.containsMouse ? Qt.lighter(tarjeta.marca, 1.1) : tarjeta.marca)
                     : zb.containsMouse || activeFocus ? (raiz.m3.secondaryCont || raiz.velo(0.16)) : glifo ? "transparent" : (raiz.m3.surface || raiz.velo(0.09))
              border.width: activeFocus ? 2 : 0
              border.color: raiz.c.texto
              Behavior on color { ColorAnimation { duration: 130 } }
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
                font.pixelSize: parent.glifo ? 13 : 12; font.variableAxes: ({ "opsz": parent.glifo ? 10.5 : 8 })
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

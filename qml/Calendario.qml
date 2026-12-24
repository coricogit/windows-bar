import QtQuick

// DankDash v5.0 — Dank Material Edition (reemplaza el antiguo calendario simple):
// Panel unificado Material 3 Expressive con:
//  - Tarjeta Hero de Música (portada morphing, barra de progreso ondulada animada, controles morphing)
//  - Calendario M3 Expressive con navegación completa por teclado y marcas de Pomodoro
//  - Tarjeta de Clima actual + pronóstico por horas
//  - Tarjeta de Enfoque & Pomodoro de 1 clic
//  - Pestaña integrada de Alertas recientes con filtros en vivo
FocusScope {
  id: raiz
  readonly property var b: (typeof barra !== "undefined" && barra) ? barra : null
  readonly property var t: b ? b.tema : ({})
  readonly property var c: (t && t.colores) ? t.colores : ({ fondo: "#161926", texto: "#DCE4FF", tenue: "#9CA8D6",
                                                             borde: "#407AA2F7", acento: "#7AA2F7", acento2: "#BB9AF7", alerta: "#F7768E" })
  readonly property var m3: (t && t.m3) ? t.m3 : ({
    surface: "#161926", surfaceLow: "#1C2033", surfaceMed: "#232840", surfaceHigh: "#2C3350", surfaceHighest: "#374063",
    primary: "#7AA2F7", onPrimary: "#081736", primaryCont: "#233763", onPrimaryCont: "#D9E6FF",
    secondary: "#BB9AF7", secondaryCont: "#362759", onSecondaryCont: "#EEDFFF",
    tertiary: "#5EEAD4", tertiaryCont: "#143F3C", onTertiaryCont: "#C5FFF5",
    error: "#F7768E", errorCont: "#541B29", onErrorCont: "#FFD8E0",
    onSurface: "#DCE4FF", onSurfaceVar: "#9BA7D6", outline: "#407AA2F7", spec: "#24FFFFFF"
  })
  readonly property bool pixelado: !!(t && t.pixelado)
  readonly property bool altoContraste: !!(t && t.altoContraste)
  readonly property real sombraPx: pixelado && !altoContraste && !(t && t.omarchy) ? 4 : 0
  readonly property real radio: pixelado ? 0 : 26
  readonly property real rCard: pixelado ? 0 : 20
  readonly property real rPill: pixelado ? 0 : 99
  readonly property string letra: (t && t.fuente) ? t.fuente : "Segoe UI Variable"
  readonly property var cancion: b ? (b.cancion || ({})) : ({})
  readonly property bool hayMusica: !!(cancion && cancion.titulo)
  readonly property bool sonando: !!(cancion && cancion.sonando)

  property bool abierta: false
  property string vistaDash: "resumen"     // "resumen" | "alertas"
  property string filtroAvisos: "todas"
  property date ahora: new Date()
  property int anio: ahora.getFullYear()
  property int mes: ahora.getMonth()
  property date elegido: ahora
  property var pomodoros: b ? b.historial.dias_con_pomodoro() : []

  // Posición de canción + fase de la onda animada M3 Expressive
  property real posicion: (b && b.cancion && b.cancion.posicion) ? b.cancion.posicion : 0
  readonly property real duracion: cancion.duracion || 0
  property real faseOnda: 0

  Timer {
    interval: 1000; running: raiz.abierta; repeat: true; triggeredOnStart: true
    onTriggered: {
      raiz.ahora = new Date()
      var s = raiz.cancion
      raiz.posicion = Math.min(raiz.duracion, (s.posicion || 0) + (s.sonando && s.leido ? Date.now() / 1000 - s.leido : 0))
    }
  }
  Timer {
    interval: 55; running: raiz.abierta && raiz.sonando && !!raiz.b && raiz.b.mover; repeat: true
    onTriggered: { raiz.faseOnda = (raiz.faseOnda + 0.28) % (Math.PI * 2); ondaCanvas.requestPaint() }
  }

  Connections { target: raiz.b ? raiz.b.historial : null; function onCambio() { if (raiz.b) raiz.pomodoros = raiz.b.historial.dias_con_pomodoro() } }

  function volverAHoy() { var h = new Date(); anio = h.getFullYear(); mes = h.getMonth(); elegido = h }
  Component.onCompleted: volverAHoy()
  onAbiertaChanged: if (abierta) { ahora = new Date(); volverAHoy(); vistaDash = "resumen" }
  function pasar(n) { var m = mes + n; anio += Math.floor(m / 12); mes = ((m % 12) + 12) % 12 }
  function iso(d) { return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2) }
  function mismoDia(a, b) { return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate() }
  function minutos(s) { s = Math.max(0, Math.round(s)); return Math.floor(s / 60) + ":" + ("0" + s % 60).slice(-2) }
  function nombreDia(i) { return Qt.locale().standaloneDayName((primero + i) % 7, Locale.NarrowFormat) }
  function mover(dias) { var e = new Date(elegido.getFullYear(), elegido.getMonth(), elegido.getDate() + dias); elegido = e; anio = e.getFullYear(); mes = e.getMonth() }

  readonly property int primero: Qt.locale().firstDayOfWeek
  readonly property var dias: {
    var uno = new Date(anio, mes, 1), atras = (uno.getDay() - primero + 7) % 7, out = []
    for (var i = 0; i < 42; i++) out.push(new Date(anio, mes, 1 - atras + i))
    return out
  }
  readonly property var todosAvisos: b ? (b.historial.todos || []) : []
  readonly property int nSinVer: b ? (b.historial.sinVer || 0) : 0
  readonly property var avisosFiltrados: {
    if (filtroAvisos === "sinver") return todosAvisos.filter(function(x) { return !x.visto })
    if (filtroAvisos === "importantes") return todosAvisos.filter(function(x) { return x.tipo === "error" || x.tipo === "aviso" })
    return todosAvisos
  }

  width: 672 + sombraPx
  height: cuerpo.y + cuerpo.height + 20 + sombraPx
  focus: true
  Keys.onEscapePressed: ventana.cerrar()
  Keys.onLeftPressed: mover(-1)
  Keys.onRightPressed: mover(1)
  Keys.onUpPressed: mover(-7)
  Keys.onDownPressed: mover(7)
  Keys.onPressed: function(e) {
    if (e.key === Qt.Key_PageUp) { pasar(-1); e.accepted = true }
    else if (e.key === Qt.Key_PageDown) { pasar(1); e.accepted = true }
    else if (e.key === Qt.Key_Home) { volverAHoy(); e.accepted = true }
  }
  Accessible.role: Accessible.Dialog
  Accessible.name: "DankDash. " + ahora.toLocaleDateString(Qt.locale(), Locale.LongFormat)

  // Sombra dura 4 px en Píxel Studio
  Rectangle {
    visible: raiz.sombraPx > 0
    x: raiz.sombraPx; y: raiz.sombraPx
    width: parent.width - raiz.sombraPx; height: parent.height - raiz.sombraPx
    color: raiz.c.borde || "#120D24"
  }

  // Contenedor M3 Expressive
  Rectangle {
    id: marco
    x: 0; y: 0
    width: parent.width - raiz.sombraPx; height: parent.height - raiz.sombraPx
    radius: raiz.radio
    color: raiz.m3.surface
    border.width: raiz.pixelado ? 2 : 1
    border.color: raiz.m3.outline
    clip: true
    Rectangle {
      visible: !raiz.pixelado && !raiz.altoContraste
      x: raiz.radio; width: Math.max(0, parent.width - 2 * raiz.radio); y: 1; height: 1
      color: raiz.m3.spec
    }
  }

  component Texto: Text {
    color: raiz.m3.onSurface
    font.family: raiz.letra
    font.pixelSize: 13; font.variableAxes: ({ "opsz": 10.5 })
    textFormat: Text.PlainText
    elide: Text.ElideRight
  }
  component ChipM3: Rectangle {
    id: ch
    property string texto
    property bool activo: false
    signal pulsar()
    width: tc.implicitWidth + 22; height: 30
    radius: raiz.pixelado ? 0 : (activo ? 11 : 15)
    color: activo ? raiz.m3.primary : zch.containsMouse ? raiz.m3.surfaceHigh : raiz.m3.surfaceMed
    border.width: raiz.pixelado && !activo ? 1 : 0; border.color: raiz.m3.outlineSubtle || raiz.m3.outline
    Behavior on radius { enabled: !!raiz.b && raiz.b.animar; SpringAnimation { spring: 5.5; damping: 0.5; epsilon: 0.3 } }
    Behavior on color { ColorAnimation { duration: 160 } }
    Accessible.role: Accessible.Button; Accessible.name: texto
    Texto { id: tc; anchors.centerIn: parent; text: ch.texto; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); font.bold: ch.activo
            color: ch.activo ? raiz.m3.onPrimary : raiz.m3.onSurface }
    MouseArea { id: zch; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ch.pulsar() }
  }

  Column {
    id: cuerpo
    objectName: "escalon"
    x: 18; y: 18
    width: marco.width - 36
    spacing: 14

    // ===== CABECERA DANKDASH =====
    Item {
      width: parent.width; height: 34
      Row {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10
        Texto {
          anchors.verticalCenter: parent.verticalCenter
          text: "DankDash"; font.pixelSize: 16; font.variableAxes: ({ "opsz": 10.5 }); font.bold: true
        }
        Texto {
          anchors.verticalCenter: parent.verticalCenter
          text: raiz.ahora.toLocaleDateString(Qt.locale(), "dddd, d 'de' MMMM")
          font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); color: raiz.m3.onSurfaceVar
        }
      }
      // Control segmentado M3 (Resumen / Alertas)
      Rectangle {
        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
        width: segRow.implicitWidth + 8; height: 34
        radius: raiz.pixelado ? 0 : 17
        color: raiz.m3.surfaceLow
        border.width: raiz.pixelado ? 1 : 0; border.color: raiz.m3.outlineSubtle || raiz.m3.outline
        Row {
          id: segRow
          anchors.centerIn: parent; spacing: 2
          Repeater {
            model: [["resumen", "Resumen"], ["alertas", "Alertas" + (raiz.todosAvisos.length > 0 ? " (" + raiz.todosAvisos.length + ")" : "")]]
            Rectangle {
              readonly property bool act: raiz.vistaDash === modelData[0]
              width: tSeg.implicitWidth + 22; height: 26
              radius: raiz.pixelado ? 0 : 13
              color: act ? raiz.m3.primaryCont : zSeg.containsMouse ? raiz.m3.surfaceHigh : "transparent"
              Behavior on color { ColorAnimation { duration: 150 } }
              Texto { id: tSeg; anchors.centerIn: parent; text: modelData[1]; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); font.bold: parent.act
                      color: parent.act ? raiz.m3.onPrimaryCont : raiz.m3.onSurfaceVar }
              MouseArea { id: zSeg; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.vistaDash = modelData[0] }
            }
          }
        }
      }
    }

    // ===== VISTA 1: RESUMEN (MÚSICA + CALENDARIO + CLIMA + FOCO) =====
    Row {
      visible: raiz.vistaDash === "resumen"
      width: parent.width
      spacing: 14

      // --- Tarjeta Hero de Música con barra ondulada M3 Expressive ---
      Rectangle {
        id: cardMusica
        width: Math.round((parent.width - 14) * 0.52)
        height: 278
        radius: raiz.rCard
        border.width: raiz.pixelado ? 1 : 0; border.color: raiz.m3.outlineSubtle || raiz.m3.outline
        gradient: Gradient {
          GradientStop { position: 0.0; color: raiz.m3.primaryCont }
          GradientStop { position: 0.55; color: raiz.m3.surfaceLow }
          GradientStop { position: 1.0; color: raiz.m3.surfaceLow }
        }
        WheelHandler {
          enabled: raiz.hayMusica
          onWheel: function(w) { if (raiz.b) raiz.b.volumen_musica(w.angleDelta.y > 0 ? 5 : -5) }
        }
        Column {
          anchors { fill: parent; margins: 16 }
          spacing: 16

          Row {
            width: parent.width; spacing: 14
            // Portada morphing (18 px -> 26 px mientras suena)
            Rectangle {
              width: 72; height: 72
              radius: raiz.pixelado ? 0 : (raiz.sonando ? 26 : 18)
              Behavior on radius { enabled: !!raiz.b && raiz.b.animar; SpringAnimation { spring: 4.5; damping: 0.5; epsilon: 0.3 } }
              clip: true
              gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: raiz.m3.primary }
                GradientStop { position: 1.0; color: raiz.m3.secondary }
              }
              Image {
                id: portadaDash
                anchors.fill: parent
                visible: source != "" && status === Image.Ready
                source: raiz.cancion.portada || ""
                sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
                fillMode: Image.PreserveAspectCrop; smooth: !raiz.pixelado || !!raiz.t.omarchy
              }
              Text {
                visible: !portadaDash.visible
                anchors.centerIn: parent; text: "\uE8D6"
                font.family: "Segoe Fluent Icons"; font.pixelSize: 26; font.variableAxes: ({ "opsz": 36 })
                color: raiz.m3.onPrimary
              }
            }
            Column {
              anchors.verticalCenter: parent.verticalCenter
              width: parent.width - 86
              spacing: 3
              Row {
                spacing: 6
                Rectangle {
                  visible: raiz.sonando; anchors.verticalCenter: parent.verticalCenter
                  width: 7; height: 7; radius: 3.5; color: "#3DD68C"
                }
                Texto {
                  width: Math.min(implicitWidth, 180)
                  text: raiz.b && raiz.b.salidaSonido ? raiz.b.salidaSonido : (raiz.sonando ? "Reproduciendo" : "Multimedia")
                  font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); font.bold: true
                  color: raiz.m3.tertiary
                }
              }
              Texto {
                width: parent.width
                text: raiz.hayMusica ? (raiz.cancion.titulo || "") : "Sin música en curso"
                font.pixelSize: 15; font.variableAxes: ({ "opsz": 10.5 }); font.bold: true
              }
              Texto {
                width: parent.width
                text: raiz.hayMusica ? (raiz.cancion.artista || "") : "Abre Spotify o tu reproductor favorito"
                font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); color: raiz.m3.onSurfaceVar
              }
            }
          }

          // Barra de progreso ondulada M3 Expressive
          Row {
            width: parent.width; spacing: 10
            Texto {
              anchors.verticalCenter: parent.verticalCenter
              text: raiz.minutos(raiz.posicion)
              font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); font.features: { "tnum": 1 }; color: raiz.m3.onSurfaceVar
            }
            Canvas {
              id: ondaCanvas
              anchors.verticalCenter: parent.verticalCenter
              width: parent.width - 78; height: 18
              renderStrategy: Canvas.Cooperative
              readonly property real parte: raiz.duracion > 0 ? Math.max(0, Math.min(1, raiz.posicion / raiz.duracion)) : (raiz.sonando ? 0.45 : 0)
              onParteChanged: requestPaint()
              onWidthChanged: requestPaint()
              onPaint: {
                var ctx = getContext("2d")
                ctx.reset()
                var cy = height / 2, w = width - 10, x0 = 5, xSplit = x0 + w * parte
                // Pista restante
                ctx.strokeStyle = String(raiz.m3.surfaceHighest)
                ctx.lineWidth = 3; ctx.lineCap = "round"
                ctx.beginPath(); ctx.moveTo(xSplit, cy); ctx.lineTo(x0 + w, cy); ctx.stroke()
                // Tramo recorrido ondulado M3 Expressive
                if (xSplit > x0 + 2) {
                  ctx.strokeStyle = String(raiz.m3.primary)
                  ctx.lineWidth = 3; ctx.lineCap = "round"
                  ctx.beginPath()
                  var amp = raiz.sonando ? 3.2 : 0.0
                  for (var x = x0; x <= xSplit; x += 2) {
                    var y = cy + Math.sin((x - x0) * 0.24 - raiz.faseOnda) * amp
                    if (x === x0) ctx.moveTo(x, y); else ctx.lineTo(x, y)
                  }
                  ctx.stroke()
                }
                // Pulgar circular
                ctx.fillStyle = String(raiz.m3.primary)
                ctx.beginPath(); ctx.arc(xSplit, cy, 4.5, 0, Math.PI * 2); ctx.fill()
              }
            }
            Texto {
              anchors.verticalCenter: parent.verticalCenter
              text: raiz.duracion > 0 ? raiz.minutos(raiz.duracion) : "–:––"
              font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); font.features: { "tnum": 1 }; color: raiz.m3.onSurfaceVar
            }
          }

          // Controles de música (botón Play con Shape Morphing M3: squircle <-> círculo)
          Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 12
            Repeater {
              model: [["anterior", "\uE892", "Anterior"], ["pausa", raiz.sonando ? "\uE769" : "\uE768", "Pausa o reproducir"], ["siguiente", "\uE893", "Siguiente"]]
              Rectangle {
                readonly property bool esPlay: modelData[0] === "pausa"
                width: esPlay ? 56 : 42; height: 42
                radius: raiz.pixelado ? 0 : (esPlay ? (raiz.sonando ? 14 : 21) : 21)
                Behavior on radius { enabled: !!raiz.b && raiz.b.animar; SpringAnimation { spring: 5.5; damping: 0.48; epsilon: 0.3 } }
                color: esPlay ? raiz.m3.primary : (zMc.containsMouse ? raiz.m3.surfaceHighest : raiz.m3.surfaceHigh)
                scale: zMc.pressed ? 0.92 : (zMc.containsMouse ? 1.06 : 1.0)
                Behavior on scale { enabled: !!raiz.b && raiz.b.animar; SpringAnimation { spring: 6.0; damping: 0.5; epsilon: 0.005 } }
                Accessible.role: Accessible.Button; Accessible.name: modelData[2]
                Text {
                  anchors.centerIn: parent; text: modelData[1]
                  font.family: "Segoe Fluent Icons"; font.pixelSize: parent.esPlay ? 17 : 14; font.variableAxes: ({ "opsz": 10.5 })
                  color: parent.esPlay ? raiz.m3.onPrimary : raiz.m3.onSurface
                }
                MouseArea { id: zMc; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (raiz.b) raiz.b.accion(modelData[0]) }
              }
            }
          }

          // Píldora de actividad extra interactiva (temporizador/descarga/micrófono activo)
          Rectangle {
            id: pildoraExtra
            readonly property var extraAct: {
              var l = raiz.b ? (raiz.b.actividades || []) : []
              for (var i = 0; i < l.length; i++) if (l[i].id !== "musica") return l[i]
              return null
            }
            visible: extraAct !== null
            width: parent.width; height: 36; radius: raiz.pixelado ? 0 : 14
            color: zExtra.containsMouse ? raiz.m3.primaryCont : raiz.m3.secondaryCont
            Behavior on color { ColorAnimation { duration: 140 } }
            Row {
              anchors { left: parent.left; leftMargin: 12; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
              spacing: 8
              Text { text: pildoraExtra.extraAct ? (pildoraExtra.extraAct.icono || "") : ""; font.family: "Segoe Fluent Icons"; font.pixelSize: 13; font.variableAxes: ({ "opsz": 10.5 }); color: raiz.m3.onSecondaryCont }
              Texto { width: parent.width - 28; text: pildoraExtra.extraAct ? (pildoraExtra.extraAct.titulo + " · " + pildoraExtra.extraAct.texto) : ""; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); font.bold: true; color: raiz.m3.onSecondaryCont }
            }
            MouseArea {
              id: zExtra; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
              onClicked: {
                if (!raiz.b || !pildoraExtra.extraAct) return
                var a = pildoraExtra.extraAct
                var accion = a.id === "cuenta" ? "parar" : a.id === "foco" ? "salir" : a.id === "descarga" ? "ir" : a.id === "turbo" ? "quitar" : "salir"
                raiz.b.hacer_actividad(a.id, accion)
              }
            }
          }
        }
      }

      // --- Tarjeta de Calendario M3 Expressive ---
      Rectangle {
        width: parent.width - cardMusica.width - 14
        height: 278
        radius: raiz.rCard
        color: raiz.m3.surfaceLow
        border.width: raiz.pixelado ? 1 : 0; border.color: raiz.m3.outlineSubtle || raiz.m3.outline
        Column {
          anchors { fill: parent; margins: 14 }
          spacing: 6
          Item {
            width: parent.width; height: 28
            Texto {
              anchors.verticalCenter: parent.verticalCenter
              text: Qt.locale().standaloneMonthName(raiz.mes, Locale.LongFormat).replace(/^./, function(x) { return x.toUpperCase() }) + " " + raiz.anio
              font.bold: true; font.pixelSize: 14
              MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: raiz.volverAHoy() }
            }
            Row {
              anchors { right: parent.right; verticalCenter: parent.verticalCenter }
              spacing: 4
              Repeater {
                model: [["\uE76B", -1, "Mes anterior"], ["\uE76C", 1, "Mes siguiente"]]
                Rectangle {
                  width: 26; height: 26; radius: raiz.pixelado ? 0 : 13
                  color: zNav.containsMouse ? raiz.m3.surfaceHigh : raiz.m3.surfaceMed
                  Accessible.role: Accessible.Button; Accessible.name: modelData[2]
                  Text { anchors.centerIn: parent; text: modelData[0]; font.family: "Segoe Fluent Icons"; font.pixelSize: 10; font.variableAxes: ({ "opsz": 8 }); color: raiz.m3.onSurface }
                  MouseArea { id: zNav; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.pasar(modelData[1]) }
                }
              }
            }
          }
          Row {
            width: parent.width
            Repeater {
              model: 7
              Texto {
                width: parent.width / 7; height: 20
                horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                text: raiz.nombreDia(index).toUpperCase()
                font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); font.bold: true; color: raiz.m3.onSurfaceVar
              }
            }
          }
          Grid {
            width: parent.width
            columns: 7
            Repeater {
              model: raiz.dias
              Item {
                id: celDia
                readonly property date d: modelData
                readonly property bool hoy: raiz.mismoDia(d, raiz.ahora)
                readonly property bool sel: raiz.mismoDia(d, raiz.elegido)
                readonly property bool fuera: d.getMonth() !== raiz.mes
                width: parent.width / 7; height: 32
                Rectangle {
                  anchors.centerIn: parent
                  width: 30; height: 30
                  radius: raiz.pixelado ? 0 : (celDia.hoy ? 10 : 15)
                  color: celDia.hoy ? raiz.m3.primary : celDia.sel ? raiz.m3.primaryCont : zD.containsMouse ? raiz.m3.surfaceHigh : "transparent"
                  Behavior on color { ColorAnimation { duration: 140 } }
                  Texto {
                    anchors.centerIn: parent
                    text: celDia.d.getDate()
                    font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); font.bold: celDia.hoy || celDia.sel
                    color: celDia.hoy ? raiz.m3.onPrimary : celDia.sel ? raiz.m3.onPrimaryCont : raiz.m3.onSurface
                    opacity: celDia.fuera ? 0.35 : 1.0
                  }
                  Rectangle {
                    visible: raiz.pomodoros.indexOf(raiz.iso(celDia.d)) >= 0
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 2 }
                    width: 4; height: 4; radius: 2
                    color: celDia.hoy ? raiz.m3.onPrimary : raiz.m3.tertiary
                  }
                }
                MouseArea { id: zD; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.elegido = celDia.d }
              }
            }
            WheelHandler { onWheel: function(w) { raiz.pasar(w.angleDelta.y > 0 ? -1 : 1) } }
          }
        }
      }
    }

    // ===== FILA INFERIOR: CLIMA + ENFOQUE/POMODORO =====
    Row {
      visible: raiz.vistaDash === "resumen"
      width: parent.width
      spacing: 14

      // Tarjeta Clima
      Rectangle {
        id: cardClima
        readonly property var ti: raiz.b ? (raiz.b.tiempo || ({})) : ({})
        readonly property var horas: (ti.horas || []).filter(function(h, i) { return i % 2 === 1 }).slice(0, 3)
        width: (parent.width - 14) / 2; height: 74
        radius: raiz.rCard; color: raiz.m3.surfaceLow
        border.width: raiz.pixelado ? 1 : 0; border.color: raiz.m3.outlineSubtle || raiz.m3.outline
        Row {
          visible: !!cardClima.ti.hay
          anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
          spacing: 10
          Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 38; height: 38; radius: raiz.pixelado ? 0 : 12
            color: raiz.m3.primaryCont
            Clima {
              anchors.centerIn: parent
              tema: raiz.t
              tipo: cardClima.ti.tipo || "despejado"
              noche: !!cardClima.ti.noche
            }
          }
          Column {
            anchors.verticalCenter: parent.verticalCenter; spacing: 1
            Texto { width: 145; text: (cardClima.ti.grados || "").replace("°", " °C") + (cardClima.ti.texto ? " · " + cardClima.ti.texto : ""); font.bold: true; font.pixelSize: 13 }
            Texto { width: 145; text: (cardClima.ti.ciudad || "") + (cardClima.ti.maxima ? " · " + cardClima.ti.maxima + "/" + cardClima.ti.minima : ""); font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); color: raiz.m3.onSurfaceVar }
          }
        }
        Row {
          visible: !!cardClima.ti.hay
          anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
          spacing: 10
          Repeater {
            model: cardClima.horas
            Column {
              spacing: 1
              Texto { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.hora + "h"; font.pixelSize: 10; font.variableAxes: ({ "opsz": 8 }); color: raiz.m3.onSurfaceVar }
              Texto { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.grados; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); font.bold: true }
            }
          }
        }
        Texto {
          visible: !cardClima.ti.hay
          anchors.centerIn: parent; text: "Configura tu ciudad en Ajustes → Barra y Dock"
          font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); color: raiz.m3.onSurfaceVar
        }
      }

      // Tarjeta Enfoque & Pomodoro
      Rectangle {
        width: (parent.width - 14) / 2; height: 74
        radius: raiz.rCard; color: raiz.m3.surfaceLow
        border.width: raiz.pixelado ? 1 : 0; border.color: raiz.m3.outlineSubtle || raiz.m3.outline
        Column {
          anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
          spacing: 2
          Texto { text: raiz.b && raiz.b.cuenta && raiz.b.cuenta.texto ? "⏱ " + raiz.b.cuenta.texto : "Enfoque y Pomodoro"; font.bold: true; font.pixelSize: 13 }
          Texto { text: raiz.b && raiz.b.concentrado ? "No molestar activo" : "Inicia una sesión rápida"; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); color: raiz.m3.onSurfaceVar }
        }
        Row {
          anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
          spacing: 5
          ChipM3 { texto: "15m"; onPulsar: { if (raiz.b) raiz.b.temporizador(15, false); ventana.cerrar() } }
          ChipM3 { texto: "25m"; activo: !!(raiz.b && raiz.b.cuenta && raiz.b.cuenta.pomodoro); onPulsar: { if (raiz.b) raiz.b.temporizador(raiz.b.minutosPomodoro, true); ventana.cerrar() } }
          ChipM3 { texto: "Foco"; activo: !!(raiz.b && raiz.b.concentrado); onPulsar: if (raiz.b) raiz.b.concentrarse(!raiz.b.concentrado) }
        }
      }
    }

    // ===== VISTA 2: ALERTAS INTEGRADAS EN DANKDASH =====
    Column {
      visible: raiz.vistaDash === "alertas"
      width: parent.width
      spacing: 10
      Item {
        width: parent.width; height: 30
        Row {
          anchors.verticalCenter: parent.verticalCenter; spacing: 6
          Repeater {
            model: [["todas", "Todas"], ["sinver", "Sin ver"], ["importantes", "Importantes"]]
            ChipM3 { texto: modelData[1]; activo: raiz.filtroAvisos === modelData[0]; onPulsar: raiz.filtroAvisos = modelData[0] }
          }
        }
        ChipM3 {
          visible: raiz.todosAvisos.length > 0
          anchors { right: parent.right; verticalCenter: parent.verticalCenter }
          texto: "Limpiar todo"
          onPulsar: if (raiz.b) raiz.b.historial.vaciar("")
        }
      }
      Flickable {
        width: parent.width; height: 310
        contentHeight: listaDash.height
        clip: true; boundsBehavior: Flickable.StopAtBounds
        ListaAvisos {
          id: listaDash; width: parent.width
          avisos: raiz.avisosFiltrados
          c: raiz.c; letra: raiz.letra; acento: raiz.m3.primary
          r2: raiz.pixelado ? 0 : 16
        }
      }
    }
  }
}

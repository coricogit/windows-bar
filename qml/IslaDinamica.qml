import QtQuick

// Píldora Dinámica Central v5.0 — Dank Material Edition:
// En la barra superior une el visualizador Cava, la música/actividad en vivo y el Reloj + Fecha
// en una sola píldora Material 3 Expressive (clic -> DankDash; clic en burbuja satélite -> PanelIsla).
// Soporta los 7 temas (incluye sombra dura 4 px y radio 0 en Píxel Studio).
Item {
  id: isla
  property var tema
  property real altoMaximo: 36
  property bool apretado: false      // texto muy grande o pantalla estrecha: solo la hora y la fecha
  readonly property var b: (typeof barra !== "undefined" && barra) ? barra : null
  readonly property var t: tema || (b ? b.tema : ({}))
  readonly property var c: (t && t.colores) ? t.colores : ({ fondo: "#161926", isla: "#161926", borde: "#407AA2F7",
                                                             texto: "#DCE4FF", tenue: "#9CA8D6", acento: "#7AA2F7",
                                                             acento2: "#BB9AF7", alerta: "#F7768E", encima: "#22FFFFFF" })
  readonly property var m3: (t && t.m3) ? t.m3 : ({ surface: "#161926", surfaceLow: "#1C2033", surfaceMed: "#232840",
                                                    primary: "#7AA2F7", primaryCont: "#233763", tertiary: "#5EEAD4",
                                                    error: "#F7768E", onSurface: "#DCE4FF", onSurfaceVar: "#9CA8D6",
                                                    outline: "#407AA2F7", spec: "#24FFFFFF" })
  readonly property string tid: (t && t.id) ? t.id : "original"
  readonly property bool pixelado: !!(t && t.pixelado)
  readonly property bool altoContraste: !!(t && t.altoContraste)
  readonly property bool transparente: !!(t && t.opacidad === 0)
  readonly property bool animar: !!(b && b.animar)
  readonly property bool mover: !!(b && b.mover)
  readonly property bool clara: !!(t && t.clara)
  readonly property bool esIslas: !!(t && t.islasSuperior)
  readonly property color acento: m3.primary || c.acento_grafico || c.acento
  readonly property color acento2: m3.secondary || c.acento2 || acento
  readonly property color terciario: m3.tertiary || acento2

  readonly property var todas: b ? (b.actividades || []) : []
  readonly property var aviso: b ? (b.avisoReloj || ({})) : ({})
  readonly property bool hayAviso: !!(aviso && aviso.titulo)
  readonly property var principal: todas.length > 0 ? todas[0] : null
  readonly property var satelite: (!hayAviso && todas.length > 1) ? todas[1] : null
  readonly property bool hayActividad: principal !== null
  readonly property bool esMusica: !hayAviso && !!principal && principal.id === "musica"
  readonly property bool sonando: !!(b && b.cancion && b.cancion.sonando)
  readonly property bool dashAbierto: !!(b && (b.abiertos || []).indexOf("calendario") >= 0)

  // Reloj vivo sincronizado para la píldora central DMS
  property date ahora: b && b.horaFija ? new Date(b.horaFija) : new Date()
  Timer {
    interval: 1000; running: !(isla.b && isla.b.horaFija); repeat: true
    onTriggered: isla.ahora = new Date()
  }

  function velo(a) { var k = Qt.lighter(c.texto, 1.0); return Qt.rgba(k.r, k.g, k.b, a) }
  function tinta(tono) {
    return tono === "aviso" ? (c.atencion || "#E8912D")
         : tono === "alerta" ? (m3.error || "#F7768E")
         : tono === "acento2" ? acento2 : acento
  }
  function abrirDash() {
    if (!b) return
    var p = pildora.mapToGlobal(pildora.width / 2, pildora.height)
    b.calendario(p.x, p.y)
  }
  function abrirPanel() {
    if (!b) return
    var p = pildora.mapToGlobal(pildora.width / 2, pildora.height)
    b.abrir_isla(p.x, p.y)
  }

  // Superficie tonal M3 de la píldora central
  readonly property color fondoPildora: {
    if (altoContraste) return c.fondo
    if (dashAbierto) return m3.primaryCont
    if (transparente) return t.velo ? t.velo : clara ? Qt.rgba(1, 1, 1, 0.28) : Qt.rgba(0.05, 0.06, 0.09, 0.32)
    if (esIslas) return c.isla
    return m3.surfaceMed || m3.surface || c.isla      // sobre la barra de una pieza: un tono más, para que se despegue
  }
  readonly property color bordePildora: {
    if (altoContraste) return c.texto
    if (hayAviso) return Qt.rgba((aviso.color || acento).r, (aviso.color || acento).g, (aviso.color || acento).b, 0.55)
    if (dashAbierto) return Qt.rgba(acento.r, acento.g, acento.b, 0.45)
    if (hayActividad && (principal.tono === "aviso" || principal.tono === "alerta")) return Qt.rgba(tinta(principal.tono).r, tinta(principal.tono).g, tinta(principal.tono).b, 0.55)
    if (pixelado) return t.linea || c.borde || c.texto
    return sobreIsla.hovered ? Qt.rgba(acento.r, acento.g, acento.b, 0.35) : (t.linea || m3.outline || velo(0.11))
  }

  // Ancho dinámico elástico con física de muelle DMS
  readonly property real anchoPrincipal: {
    if (hayAviso) return Math.max(190, Math.min(340, filaAviso.implicitWidth + 28))
    return Math.max(apretado ? 120 : 150, Math.min(390, filaCentro.implicitWidth + 28))
  }
  readonly property real anchoSatelite: satelite ? Math.max(36, Math.min(110, filaSatelite.implicitWidth + 16)) : 0
  readonly property real altoPildora: Math.max(30, altoMaximo)

  width: pildora.width + burbuja.anchoAnim + (burbuja.despliegue > 0.05 ? 8 * burbuja.despliegue : 0)
  height: altoMaximo

  HoverHandler {
    id: sobreIsla
    onHoveredChanged: {
      if (!isla.b) return
      if (isla.hayAviso) {
        isla.b.aviso_reloj_encima(hovered)
        if (hovered) gastaAviso.pause(); else gastaAviso.resume()
      }
    }
  }

  // ===== Píldora Principal DMS (SpringAnimation) =====
  Item {
    id: pildora
    anchors.verticalCenter: parent.verticalCenter
    x: 0
    width: 2 * Math.round(isla.anchoPrincipal / 2)      // par y entero: a medio píxel, el filo de un lado se perdía
    height: isla.altoPildora
    scale: zonaPildora.pressed ? 0.96 : (sobreIsla.hovered && !isla.pixelado ? 1.025 : 1.0)
    Behavior on width { enabled: isla.animar; SpringAnimation { spring: 4.8; damping: 0.50; epsilon: 0.4 } }
    Behavior on scale { enabled: isla.animar; SpringAnimation { spring: 6.2; damping: 0.52; epsilon: 0.005 } }

    // Sombra dura 4 px en Píxel Studio
    Rectangle {
      visible: isla.pixelado && !isla.altoContraste && isla.esIslas
      x: 4; y: 4; width: parent.width; height: parent.height
      color: isla.c.borde || "#120D24"
    }

    Rectangle {
      id: cuerpoPildora
      anchors.fill: parent
      radius: isla.pixelado ? 0 : height / 2
      color: isla.fondoPildora
      border.width: isla.pixelado ? 2 : 1
      border.color: isla.bordePildora
      clip: true
      Behavior on color { enabled: isla.animar; ColorAnimation { duration: 220 } }
      Behavior on border.color { enabled: isla.animar; ColorAnimation { duration: 180 } }

      // El mismo degradado que las píldoras de los lados (PiezaDock.qml): las tres, del mismo color.
      Rectangle {
        visible: isla.esIslas && !isla.dashAbierto && !isla.transparente && !isla.altoContraste && !!isla.t.fondoUrl && !isla.t.acrilico
        anchors { fill: parent; margins: parent.border.width }
        radius: Math.max(0, cuerpoPildora.radius - parent.border.width)
        gradient: Gradient {
          GradientStop { position: 0; color: isla.c.fondo2 || isla.c.fondo }
          GradientStop { position: 1; color: isla.c.fondo }
        }
      }

      // El paisaje del tema, al pie, como en las piezas de los lados.
      Loader {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: parent.border.width }
        height: Math.round((parent.height - 2 * parent.border.width) * (isla.t.pie || 1))
        active: isla.esIslas && !isla.altoContraste && !!isla.t.fondoUrl && isla.t.fondoUrl !== ""
        visible: !isla.dashAbierto
        source: active ? isla.t.fondoUrl : ""
        opacity: isla.t.adorno === undefined ? 1 : isla.t.adorno
        onLoaded: {
          item.radio = Qt.binding(function() { return Math.max(0, cuerpoPildora.radius - cuerpoPildora.border.width) })
          if (item.pie !== undefined) item.pie = Qt.binding(function() { return (isla.t.pie || 1) < 1 })
          if (item.sinAstro !== undefined) item.sinAstro = true
        }
      }

      // Barra de duración para alertas activas
      Rectangle {
        id: barraTiempoAviso
        visible: isla.hayAviso && (isla.aviso.dura || 0) > 0
        x: isla.pixelado ? 2 : cuerpoPildora.radius
        anchors.bottom: parent.bottom
        height: 2.5
        property real parte: 1
        width: Math.max(0, (parent.width - 2 * x) * parte)
        color: isla.aviso.color || isla.acento
        NumberAnimation on parte {
          id: gastaAviso
          running: false
          from: 1; to: 0
          duration: Math.max(1, isla.aviso.dura || 1)
        }
      }
      readonly property int avisoN: (isla.aviso && isla.aviso.n) ? isla.aviso.n : 0
      onAvisoNChanged: {
        if (isla.hayAviso && (isla.aviso.dura || 0) > 0) gastaAviso.restart()
        else gastaAviso.stop()
      }

      // ===== MODO NORMAL / ACTIVO: CAVA + ACTIVIDAD + RELOJ + FECHA =====
      Row {
        id: filaCentro
        visible: !isla.hayAviso
        anchors.centerIn: parent
        spacing: 9

        Rectangle {
          visible: isla.esMusica && !isla.apretado
          anchors.verticalCenter: parent.verticalCenter
          width: 28; height: 28; radius: isla.pixelado ? 0 : 14
          color: zPausa.containsMouse ? isla.velo(0.20) : "transparent"
          Accessible.role: Accessible.Button; Accessible.name: isla.sonando ? "Pausar" : "Seguir"
          Accessible.onPressAction: if (isla.b) isla.b.accion("pausa")
          Texto { anchors.centerIn: parent; text: isla.sonando ? "\uE769" : "\uE768"; font.family: "Segoe Fluent Icons"; font.pixelSize: 13; _opsz: 10.5; font.bold: false; color: isla.c.texto }
          MouseArea { id: zPausa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (isla.b) isla.b.accion("pausa") }
        }
        // 1. El icono de lo que está en marcha
        Texto {
          visible: isla.hayActividad && !isla.esMusica && !isla.apretado
          anchors.verticalCenter: parent.verticalCenter
          text: isla.principal ? (isla.principal.icono || "\uE8D6") : ""
          font.family: "Segoe Fluent Icons"; font.pixelSize: 12; _opsz: 8; font.bold: false
          color: isla.principal ? isla.tinta(isla.principal.tono) : isla.acento
        }
        // 2. Título breve de la música o actividad en marcha
        Texto {
          visible: isla.hayActividad && !isla.apretado
          anchors.verticalCenter: parent.verticalCenter
          text: isla.principal ? (isla.principal.texto || "") : ""
          width: Math.min(implicitWidth, sobreIsla.hovered && isla.esMusica ? 105 : 138)
          elide: Text.ElideRight
          font.pixelSize: 12; _opsz: 8; font.bold: true
          color: isla.dashAbierto ? (isla.m3.onPrimaryCont || isla.c.texto) : isla.c.texto
        }

        // Controles rápidos de música al pasar el ratón
        Row {
          visible: isla.esMusica && sobreIsla.hovered && !isla.apretado
          anchors.verticalCenter: parent.verticalCenter
          spacing: 2
          Repeater {
            model: [["siguiente", "\uE893", "Siguiente"]]
            Rectangle {
              width: 24; height: 24; radius: isla.pixelado ? 0 : 12      // 24 px: el mínimo de WCAG 2.5.8
              color: zq.containsMouse ? isla.velo(0.20) : "transparent"
              Accessible.role: Accessible.Button; Accessible.name: modelData[2]
              Accessible.onPressAction: if (isla.b) isla.b.accion(modelData[0])
              Texto { anchors.centerIn: parent; text: modelData[1]; font.family: "Segoe Fluent Icons"; font.pixelSize: 10; _opsz: 8; font.bold: false; color: isla.c.texto }
              MouseArea { id: zq; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (isla.b) isla.b.accion(modelData[0]) }
            }
          }
        }

        // Separador
        Rectangle {
          visible: isla.hayActividad && !isla.apretado
          anchors.verticalCenter: parent.verticalCenter
          width: 1; height: 20
          color: isla.t.linea || isla.c.tenue
        }

        // 3. Reloj y fecha DMS (siempre claros en el centro)
        Row {
          anchors.verticalCenter: parent.verticalCenter
          spacing: 7
          Texto {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatTime(isla.ahora, "HH:mm")
            font.pixelSize: 13; _opsz: 10.5; font.bold: true
            font.features: { "tnum": 1 }
            color: isla.dashAbierto ? (isla.m3.onPrimaryCont || isla.c.texto) : isla.c.texto
          }
          Texto {
            anchors.verticalCenter: parent.verticalCenter
            text: isla.ahora.toLocaleDateString(Qt.locale(), "ddd d MMM")
            font.pixelSize: 12; _opsz: 8; font.bold: false
            color: isla.dashAbierto ? (isla.m3.onPrimaryCont || isla.c.texto) : isla.c.tenue
            opacity: isla.dashAbierto ? 0.85 : 1.0
          }
        }
      }

      // ===== FARO DE ALERTA ACTIVA =====
      Row {
        id: filaAviso
        visible: isla.hayAviso
        anchors.centerIn: parent
        spacing: 7
        Rectangle {
          anchors.verticalCenter: parent.verticalCenter
          width: 7; height: 7; radius: isla.pixelado ? 0 : 3.5
          color: isla.aviso.color || isla.acento
          SequentialAnimation on opacity {
            running: isla.hayAviso && isla.mover
            loops: Animation.Infinite
            NumberAnimation { to: 0.35; duration: 550; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1.0; duration: 550; easing.type: Easing.InOutSine }
          }
        }
        Texto {
          visible: (isla.aviso.icono || "") !== ""
          anchors.verticalCenter: parent.verticalCenter
          text: isla.aviso.icono || ""
          font.family: "Segoe Fluent Icons"; font.pixelSize: 12; _opsz: 8; font.bold: false
          color: isla.aviso.color || isla.acento
        }
        Texto {
          anchors.verticalCenter: parent.verticalCenter
          text: isla.aviso.titulo || ""
          width: Math.min(implicitWidth, 195)
          elide: Text.ElideRight
          font.pixelSize: 12; _opsz: 8; font.bold: true
          color: isla.c.texto
        }
        Rectangle {
          visible: sobreIsla.hovered
          anchors.verticalCenter: parent.verticalCenter
          width: 24; height: 24; radius: isla.pixelado ? 0 : 12
          Accessible.role: Accessible.Button; Accessible.name: "Cerrar aviso"
          Accessible.onPressAction: if (isla.b) isla.b.cerrar_aviso_reloj()
          color: zCerrarIsla.containsMouse ? isla.velo(0.22) : "transparent"
          Texto { anchors.centerIn: parent; text: "\uE711"; font.family: "Segoe Fluent Icons"; font.pixelSize: 9; _opsz: 8; font.bold: false; color: isla.c.tenue }
          MouseArea { id: zCerrarIsla; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (isla.b) isla.b.cerrar_aviso_reloj() }
        }
      }

      Accessible.role: isla.hayAviso ? Accessible.AlertMessage : Accessible.Button
      Accessible.name: isla.hayAviso ? (isla.aviso.titulo || "Alerta") : Qt.formatTime(isla.ahora, "HH:mm") + ", " + isla.ahora.toLocaleDateString(Qt.locale(), "dddd d MMMM") + ". Abrir calendario y música"
      Accessible.onPressAction: isla.hayAviso ? (isla.b && isla.b.pulsar_aviso_reloj(-1)) : isla.abrirDash()

      MouseArea {
        id: zonaPildora
        z: -1
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        onWheel: function(w) { if (isla.b && isla.esMusica) isla.b.volumen_musica(w.angleDelta.y > 0 ? 5 : -5) }
        onClicked: function(e) {
          if (!isla.b) return
          if (e.button === Qt.RightButton) { isla.b.menu(); return }
          if (isla.hayAviso) {
            if (e.button === Qt.MiddleButton) isla.b.cerrar_aviso_reloj()
            else isla.b.pulsar_aviso_reloj(-1)
            return
          }
          if (e.button === Qt.MiddleButton && isla.esMusica) { isla.b.accion("pausa"); return }
          isla.abrirDash()
        }
      }
    }
  }

  // ===== Burbuja Satélite (2+ actividades simultáneas -> abre PanelIsla) =====
  Rectangle {
    id: burbuja
    property real despliegue: isla.satelite !== null ? 1.0 : 0.0
    Behavior on despliegue { enabled: isla.animar; SpringAnimation { spring: 4.2; damping: 0.46; epsilon: 0.01 } }
    property real anchoAnim: isla.satelite !== null ? isla.anchoSatelite : 0
    Behavior on anchoAnim { enabled: isla.animar; SpringAnimation { spring: 4.5; damping: 0.48; epsilon: 0.4 } }
    visible: despliegue > 0.02 && anchoAnim > 2
    anchors.verticalCenter: parent.verticalCenter
    x: pildora.width + 8 * despliegue - (1 - despliegue) * 14
    width: Math.max(1, anchoAnim)
    height: isla.altoPildora
    opacity: Math.max(0, Math.min(1, despliegue * 1.15))
    scale: (0.62 + 0.38 * despliegue) * (zSat.pressed ? 0.94 : zSat.containsMouse ? 1.05 : 1.0)
    Behavior on scale { enabled: isla.animar; SpringAnimation { spring: 5.5; damping: 0.5; epsilon: 0.005 } }
    radius: isla.pixelado ? 0 : height / 2
    color: isla.fondoPildora
    border.width: isla.pixelado ? 2 : 1
    border.color: isla.satelite && (isla.satelite.tono === "aviso" || isla.satelite.tono === "alerta")
                  ? isla.tinta(isla.satelite.tono) : isla.bordePildora
    clip: true
    Accessible.role: Accessible.Button
    Accessible.name: isla.satelite ? (isla.satelite.texto || "Otra actividad") : ""
    Accessible.onPressAction: isla.abrirPanel()

    Row {
      id: filaSatelite
      anchors.centerIn: parent
      spacing: 5
      readonly property color marcaSat: isla.satelite ? isla.tinta(isla.satelite.tono) : isla.acento
      Texto {
        anchors.verticalCenter: parent.verticalCenter
        text: isla.satelite ? (isla.satelite.icono || "") : ""
        font.family: "Segoe Fluent Icons"; font.pixelSize: 12; _opsz: 8; font.bold: false
        color: parent.marcaSat
      }
      Texto {
        visible: text !== ""
        anchors.verticalCenter: parent.verticalCenter
        text: {
          if (!isla.satelite) return ""
          if (isla.satelite.id === "cuenta" || isla.satelite.id === "descarga") {
            var p = (isla.satelite.texto || "").split(" ")
            return p[p.length - 1]
          }
          return ""
        }
        font.pixelSize: 11; _opsz: 8; font.bold: true
        font.features: { "tnum": 1 }
        color: isla.c.texto
      }
      Rectangle {
        visible: isla.todas.length > 2
        anchors.verticalCenter: parent.verticalCenter
        width: 5; height: 5; radius: isla.pixelado ? 0 : 2.5
        color: isla.acento2
      }
    }

    MouseArea {
      id: zSat
      anchors.fill: parent
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: isla.abrirPanel()
    }
  }
}

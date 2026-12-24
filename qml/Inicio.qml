import QtQuick
import "Tono.js" as Tono

// Dank Spotlight Launcher v5.0 — Dank Material Edition (barra/inicio.py):
// Superficie Material 3 Expressive (26 px), buscador en píldora de 48 px con comandos integrados
// e insignia ESC, tira de Espacios y Modos de 1 clic con chips que hacen morphing, cuadrícula
// squircle de apps ancladas, archivos recientes y pie con píldoras de cuenta, carpetas y energía.
// Respeta Píxel Studio (0 px + borde 2 px + sombra dura 4 px) y Alto Contraste.
FocusScope {
  id: raiz
  readonly property var t: barra.tema
  readonly property var c: t.colores
  readonly property var m3: t.m3 || ({})
  readonly property bool pixelado: !!t.pixelado
  readonly property bool altoContraste: !!t.altoContraste
  readonly property real sombraPx: pixelado && !altoContraste && !(t && t.omarchy) ? 4 : 0
  readonly property real radio: pixelado ? 0 : 26
  readonly property real r2: pixelado ? 0 : 16
  function pil(h) { return pixelado ? 0 : Math.min(18, Math.round(h * 0.36)) }
  function velo(a) { var k = Qt.lighter(c.texto, 1.0); return Qt.rgba(k.r, k.g, k.b, a) }
  readonly property color fondo: {
    var base = m3.surface || c.fondo
    var k = Qt.lighter(base, 1.0)
    return Qt.rgba(k.r, k.g, k.b, altoContraste ? 1.0 : Math.max(t.translucida ? 0.90 : 0.97, k.a))
  }
  readonly property color acento: m3.primary || c.acento_grafico || c.acento
  readonly property color sobreAcento: m3.onPrimary || (Tono.sobre(acento))
  readonly property color pieColor: m3.surfaceLow || (t.clara ? Qt.rgba(0, 0, 0, 0.045) : Qt.rgba(0, 0, 0, 0.24))
  property bool energiaAbierta: false
  property bool abierta: false
  onAbiertaChanged: if (abierta) { campo.text = ""; energiaAbierta = false; campo.forceActiveFocus() }
  property int elegido: 0
  property alias texto: campo.text
  readonly property bool buscando: campo.text.trim() !== ""
  width: 636 + sombraPx
  height: cuerpo.y + cuerpo.height + 18 + pie.height + 1 + sombraPx
  focus: true
  Keys.onEscapePressed: if (energiaAbierta) energiaAbierta = false; else ventana.cerrar()
  Keys.onPressed: function(e) {
    if (!campo.activeFocus && !(e.modifiers & (Qt.ControlModifier | Qt.AltModifier)) && e.text.length === 1 && /\S/.test(e.text)) {
      campo.forceActiveFocus(); campo.text += e.text; e.accepted = true
    }
  }
  Accessible.role: Accessible.Dialog
  Accessible.name: "Inicio"

  // Sombra dura de 4 px en Píxel Studio
  Rectangle {
    visible: raiz.sombraPx > 0
    x: raiz.sombraPx; y: raiz.sombraPx
    width: parent.width - raiz.sombraPx; height: parent.height - raiz.sombraPx
    color: raiz.c.borde || "#120D24"
  }

  // Contenedor principal Dank Material 3
  Rectangle {
    id: marco
    x: 0; y: 0
    width: parent.width - raiz.sombraPx; height: parent.height - raiz.sombraPx
    radius: raiz.radio
    color: "transparent"
    border.width: raiz.pixelado ? 2 : 1
    border.color: raiz.pixelado ? (raiz.c.borde || raiz.acento) : (raiz.m3.outline || raiz.velo(0.16))
    VidrioMenu { fondo: raiz.fondo; radio: raiz.radio }
    // Filo especular superior 1 px
    Rectangle {
      visible: !raiz.pixelado && !raiz.altoContraste
      x: raiz.radio; width: parent.width - 2 * raiz.radio; y: 1; height: 1
      color: raiz.m3.spec || Qt.rgba(1, 1, 1, raiz.t.clara ? 0.55 : 0.14)
    }
    PaisajeMenu { t: raiz.t; radio: Math.max(0, raiz.radio - 1) }
  }

  component Texto: Text {
    color: raiz.c.texto
    font.family: raiz.t.fuente
    font.pixelSize: 13; font.variableAxes: ({ "opsz": 10.5 })
    textFormat: Text.PlainText
    elide: Text.ElideRight
  }
  component Seccion: Item {
    property string texto
    property string extra
    signal pulsarExtra()
    id: secc
    width: cuerpo.width; height: 26
    Texto {
      x: 4; anchors.verticalCenter: parent.verticalCenter
      text: parent.texto; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); font.bold: true
      color: raiz.c.tenue
    }
    Rectangle {
      visible: parent.extra !== ""
      anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
      width: extraT.implicitWidth + 20; height: 26; radius: raiz.pixelado ? 0 : 13
      color: zex.pressed ? raiz.velo(0.05) : zex.containsMouse ? (raiz.m3.secondaryCont || raiz.velo(0.14)) : (raiz.m3.surfaceHigh || raiz.velo(0.07))
      border.width: raiz.pixelado ? 1 : 0; border.color: raiz.m3.outlineSubtle || raiz.velo(0.06)
      Behavior on color { ColorAnimation { duration: 140 } }
      Accessible.role: Accessible.Button; Accessible.name: secc.extra
      Texto {
        id: extraT; anchors.centerIn: parent; text: secc.extra
        font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); font.bold: true
        color: zex.containsMouse ? (raiz.m3.onSecondaryCont || raiz.c.texto) : raiz.c.texto
      }
      MouseArea { id: zex; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: secc.pulsarExtra() }
    }
  }
  component BotonPie: Rectangle {
    id: bp
    property string glifo
    property string nombre
    property bool peligro: false
    property real tam: 14
    signal pulsar()
    width: 36; height: 36; radius: raiz.pixelado ? 0 : 18
    color: peligro
           ? (zb.pressed ? raiz.m3.error : zb.containsMouse || activeFocus ? (raiz.m3.error || "#FF6B6B") : (raiz.m3.errorCont || Qt.rgba(0.95, 0.35, 0.38, 0.18)))
           : (zb.pressed ? raiz.velo(0.06) : zb.containsMouse || activeFocus ? (raiz.m3.secondaryCont || raiz.velo(0.15)) : (raiz.m3.surfaceHigh || raiz.velo(0.08)))
    border.width: activeFocus ? 2 : (raiz.pixelado ? 1 : 0)
    border.color: activeFocus ? raiz.c.texto : (raiz.m3.outlineSubtle || raiz.velo(0.06))
    Behavior on color { ColorAnimation { duration: 140 } }
    activeFocusOnTab: true
    Accessible.role: Accessible.Button; Accessible.name: nombre
    Keys.onReturnPressed: bp.pulsar()
    Keys.onSpacePressed: bp.pulsar()
    Text {
      anchors.centerIn: parent; text: bp.glifo
      font.family: "Segoe Fluent Icons"; font.pixelSize: bp.tam; font.variableAxes: ({ "opsz": 10.5 })
      color: bp.peligro
             ? (zb.containsMouse ? (raiz.m3.onError || "#FFFFFF") : (raiz.m3.onErrorCont || raiz.c.texto))
             : (zb.containsMouse ? (raiz.m3.onSecondaryCont || raiz.c.texto) : raiz.c.texto)
    }
    MouseArea { id: zb; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: bp.pulsar() }
  }
  component ChipEspacio: Rectangle {
    id: ce
    property string glifo: "\uE8A9"
    property string etiqueta
    property bool activo: false
    property bool sutil: false
    signal pulsar()
    width: rowCe.implicitWidth + 24; height: 32
    radius: raiz.pixelado ? 0 : (activo ? 11 : 16)
    color: activo ? (raiz.m3.primary || raiz.acento)
           : zce.pressed ? raiz.velo(0.05)
           : zce.containsMouse || activeFocus ? (raiz.m3.secondaryCont || raiz.velo(0.14))
           : (raiz.m3.surfaceHigh || raiz.velo(sutil ? 0.04 : 0.08))
    border.width: activeFocus ? 2 : (raiz.pixelado && !activo ? 1 : 0)
    border.color: activeFocus ? raiz.c.texto : (raiz.m3.outlineSubtle || raiz.velo(0.06))
    Behavior on color { ColorAnimation { duration: 150 } }
    Behavior on radius { enabled: barra.animar; SpringAnimation { spring: 4.5; damping: 0.34 } }
    activeFocusOnTab: true
    Accessible.role: Accessible.Button; Accessible.name: etiqueta
    Keys.onReturnPressed: ce.pulsar()
    Keys.onSpacePressed: ce.pulsar()
    Row {
      id: rowCe
      anchors.centerIn: parent
      spacing: 6
      Text {
        anchors.verticalCenter: parent.verticalCenter
        text: ce.glifo
        font.family: "Segoe Fluent Icons"; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 })
        color: ce.activo ? raiz.sobreAcento : zce.containsMouse ? (raiz.m3.onSecondaryCont || raiz.acento) : (ce.sutil ? raiz.c.tenue : raiz.acento)
      }
      Texto {
        anchors.verticalCenter: parent.verticalCenter
        text: ce.etiqueta; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); font.bold: ce.activo
        color: ce.activo ? raiz.sobreAcento : zce.containsMouse ? (raiz.m3.onSecondaryCont || raiz.c.texto) : raiz.c.texto
      }
    }
    MouseArea { id: zce; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ce.pulsar() }
  }

  Column {
    id: cuerpo
    objectName: "escalon"
    x: 24; y: 22
    width: marco.width - 48
    spacing: 14

    // ===== Buscador Dank Spotlight en píldora de 48 px =====
    Rectangle {
      id: cajaBuscar
      width: parent.width; height: 48
      radius: raiz.pixelado ? 0 : 24
      color: campo.activeFocus ? (raiz.m3.surfaceHigh || raiz.velo(0.09)) : (raiz.m3.surfaceMed || raiz.velo(0.07))
      border.width: campo.activeFocus ? 1.5 : (raiz.pixelado ? 1 : 0)
      border.color: campo.activeFocus ? Qt.rgba(raiz.acento.r, raiz.acento.g, raiz.acento.b, 0.72) : (raiz.m3.outlineSubtle || raiz.velo(0.08))
      Behavior on border.color { ColorAnimation { duration: 150 } }
      clip: true
      Rectangle {
        x: 12; anchors.verticalCenter: parent.verticalCenter
        width: 28; height: 28; radius: raiz.pixelado ? 0 : 14
        color: campo.activeFocus ? (raiz.m3.primaryCont || Qt.rgba(raiz.acento.r, raiz.acento.g, raiz.acento.b, 0.2)) : "transparent"
        Text {
          anchors.centerIn: parent; text: "\uE721"
          font.family: "Segoe Fluent Icons"; font.pixelSize: 14; font.variableAxes: ({ "opsz": 10.5 })
          color: campo.activeFocus ? (raiz.m3.onPrimaryCont || raiz.acento) : raiz.c.tenue
        }
      }
      TextInput {
        id: campo
        x: 48; width: parent.width - x - 56
        anchors.verticalCenter: parent.verticalCenter
        color: raiz.c.texto; selectionColor: raiz.acento
        font.family: raiz.t.fuente; font.pixelSize: 14; font.variableAxes: ({ "opsz": 10.5 })
        clip: true
        focus: true
        activeFocusOnTab: true
        Accessible.role: Accessible.EditableText; Accessible.name: "Buscar programas, archivos o comandos"
        Accessible.description: raiz.buscando ? inicio.resultados.length + " resultados" : ""
        onTextChanged: { raiz.elegido = 0; inicio.buscar(text) }
        Keys.onDownPressed: if (inicio.resultados.length > 0) raiz.elegido = (raiz.elegido + 1) % inicio.resultados.length
        Keys.onUpPressed: if (inicio.resultados.length > 0) raiz.elegido = (raiz.elegido - 1 + inicio.resultados.length) % inicio.resultados.length
        Keys.onReturnPressed: if (raiz.buscando) inicio.usar(raiz.elegido)
        Keys.onEnterPressed: if (raiz.buscando) inicio.usar(raiz.elegido)
        Keys.onEscapePressed: function(e) { if (text !== "") { text = ""; e.accepted = true } else ventana.cerrar() }
        Texto { visible: campo.text === ""; text: "Buscar apps, archivos o comandos (vol 50, 10 min, juego)…"; color: raiz.c.tenue; font.pixelSize: 14 }
      }
      // Insignia ESC cuando está vacío
      Rectangle {
        visible: campo.text === ""
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        width: 36; height: 22; radius: raiz.pixelado ? 0 : 11
        color: raiz.m3.surface || raiz.velo(0.09)
        border.width: raiz.pixelado ? 1 : 0; border.color: raiz.m3.outlineSubtle || raiz.velo(0.08)
        Texto { anchors.centerIn: parent; text: "ESC"; font.pixelSize: 10; font.variableAxes: ({ "opsz": 8 }); font.bold: true; color: raiz.c.tenue }
      }
      // Botón limpiar cuando hay texto
      Rectangle {
        visible: campo.text !== ""
        anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
        width: 26; height: 26; radius: raiz.pixelado ? 0 : 13
        color: zLimpiarBusq.containsMouse ? (raiz.m3.secondaryCont || raiz.velo(0.18)) : raiz.velo(0.08)
        Accessible.role: Accessible.Button; Accessible.name: "Limpiar búsqueda"
        Text { anchors.centerIn: parent; text: "\uE711"; font.family: "Segoe Fluent Icons"; font.pixelSize: 10; font.variableAxes: ({ "opsz": 8 }); color: raiz.c.texto }
        MouseArea { id: zLimpiarBusq; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { campo.text = ""; campo.forceActiveFocus() } }
      }
      MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onPressed: function(m) { m.accepted = false; campo.forceActiveFocus() } }
    }

    // ===== Resultados de búsqueda =====
    Column {
      visible: raiz.buscando
      width: parent.width
      spacing: 4
      Repeater {
        model: inicio.resultados
        Rectangle {
          width: cuerpo.width; height: 48; radius: raiz.r2
          color: index === raiz.elegido ? (raiz.m3.primaryCont || raiz.velo(0.14)) : zres.containsMouse ? (raiz.m3.surfaceHigh || raiz.velo(0.08)) : "transparent"
          border.width: index === raiz.elegido ? 1 : 0; border.color: raiz.acento
          Behavior on color { ColorAnimation { duration: 120 } }
          Accessible.role: Accessible.ListItem; Accessible.name: modelData.nombre + ", " + modelData.detalle
          Rectangle {
            x: 10; anchors.verticalCenter: parent.verticalCenter
            width: 32; height: 32; radius: raiz.pixelado ? 0 : 10
            color: index === raiz.elegido ? raiz.acento : (raiz.m3.surfaceHigh || raiz.velo(0.09))
            Image {
              id: iconoRes
              visible: (modelData.icono || "") !== ""
              anchors.centerIn: parent
              width: 22; height: 22; sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
              source: modelData.icono || ""
            }
            Text {
              visible: !iconoRes.visible
              anchors.centerIn: parent
              text: ({ ajuste: "\uE713", archivos: "\uE8B7", cuenta: "\uE8EF", temporizador: "\uE916", concentracion: "\uE708",
                       ajustes_barra: "\uE771", espacio: "\uE8A9", guardar_espacio: "\uE74E", orden: "\uE945" })[modelData.tipo] || "\uE721"
              font.family: "Segoe Fluent Icons"; font.pixelSize: 15; font.variableAxes: ({ "opsz": 10.5 })
              color: index === raiz.elegido ? raiz.sobreAcento : raiz.acento
            }
          }
          Column {
            x: 52; anchors.verticalCenter: parent.verticalCenter
            width: parent.width - x - 12
            Texto {
              width: parent.width; text: modelData.nombre; font.bold: index === raiz.elegido
              color: index === raiz.elegido ? (raiz.m3.onPrimaryCont || raiz.c.texto) : raiz.c.texto
            }
            Texto {
              width: parent.width; text: modelData.detalle; visible: text !== ""
              color: index === raiz.elegido ? (raiz.m3.onPrimaryCont || raiz.c.tenue) : raiz.c.tenue
              font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 })
            }
          }
          MouseArea { id: zres; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                      onEntered: raiz.elegido = index; onClicked: inicio.usar(index) }
        }
      }
      Texto { visible: inicio.resultados.length === 0; text: "Nada con «" + campo.text.trim() + "»."; color: raiz.c.tenue; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); leftPadding: 10 }
    }

    // ===== Tira de Espacios y Modos Expressive (1 clic) =====
    Flow {
      visible: !raiz.buscando
      width: parent.width
      spacing: 6
      Repeater {
        model: inicio.espacios
        ChipEspacio {
          glifo: "\uE8A9"
          etiqueta: modelData.nombre
          onPulsar: inicio.abrir_espacio(modelData.nombre)
        }
      }
      Repeater {
        model: [["foco", "\uE916", "Enfoque"], ["juego", "\uE7FC", "Juego"], ["relax", "\uE708", "Relax"]]
        ChipEspacio {
          glifo: modelData[1]
          etiqueta: modelData[2]
          activo: inicio.modoActivo === modelData[0]
          onPulsar: inicio.activar_modo(modelData[0])
        }
      }
      ChipEspacio {
        glifo: "\uE710"
        etiqueta: "Guardar espacio"
        sutil: true
        onPulsar: inicio.guardar_espacio()
      }
    }

    // ===== Aplicaciones Ancladas (Squircle M3 Expressive) =====
    Seccion { visible: !raiz.buscando; texto: "ANCLADO"; extra: "Todas las apps  ›"; onPulsarExtra: inicio.todas() }
    Grid {
      visible: !raiz.buscando
      width: parent.width
      columns: 6; rowSpacing: 8; columnSpacing: 6
      Repeater {
        model: inicio.apps
        Item {
          id: app
          width: (cuerpo.width - 30) / 6; height: 82
          activeFocusOnTab: true
          Accessible.role: Accessible.Button; Accessible.name: "Abrir " + modelData.nombre
          Keys.onReturnPressed: inicio.abrir(index)
          Keys.onSpacePressed: inicio.abrir(index)

          // Squircle tonal que hace morphing (14 -> 22) al pasar el ratón
          Rectangle {
            id: tileApp
            anchors.horizontalCenter: parent.horizontalCenter
            y: za.containsMouse && !raiz.pixelado ? 2 : 5
            width: 48; height: 48
            radius: raiz.pixelado ? 0 : (za.containsMouse ? 22 : 14)
            color: za.pressed ? raiz.velo(0.08) : za.containsMouse || app.activeFocus ? (raiz.m3.primaryCont || raiz.velo(0.14)) : (raiz.m3.surfaceLow || raiz.velo(0.06))
            border.width: app.activeFocus ? 2 : (raiz.pixelado ? 1 : 0)
            border.color: app.activeFocus ? raiz.c.texto : (raiz.m3.outlineSubtle || raiz.velo(0.08))
            Behavior on y { enabled: barra.animar; SpringAnimation { spring: 5.0; damping: 0.32 } }
            Behavior on radius { enabled: barra.animar; SpringAnimation { spring: 4.5; damping: 0.34 } }
            Behavior on color { ColorAnimation { duration: 150 } }
            Image {
              id: imgApp
              anchors.centerIn: parent
              width: 28; height: 28
              visible: source != "" && status === Image.Ready
              sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
              source: modelData.icono || ""
              smooth: !raiz.pixelado || !!raiz.t.omarchy; mipmap: !raiz.pixelado || !!raiz.t.omarchy
            }
            Texto {
              visible: !imgApp.visible
              anchors.centerIn: parent
              text: (modelData.nombre || "?").trim().charAt(0).toLocaleUpperCase()
              font.pixelSize: 16; font.variableAxes: ({ "opsz": 10.5 }); font.bold: true
              color: za.containsMouse ? (raiz.m3.onPrimaryCont || raiz.acento) : raiz.acento
            }
          }
          Texto {
            anchors.horizontalCenter: parent.horizontalCenter; y: 56
            width: parent.width - 4
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap; maximumLineCount: 2; lineHeight: 0.94
            text: modelData.nombre; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 })
            font.bold: za.containsMouse
          }
          MouseArea { id: za; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: inicio.abrir(index) }
          Onda { anchors.fill: tileApp; radius: tileApp.radius; pulsado: za.pressed; color: raiz.acento }
        }
      }
    }
    Texto { visible: !raiz.buscando && inicio.apps.length === 0; text: "Ancla programas a la barra (clic derecho en un botón) y saldrán aquí."; color: raiz.c.tenue; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); width: parent.width; wrapMode: Text.Wrap }

    // ===== Reciente (Tarjetas tonales M3) =====
    Seccion { visible: !raiz.buscando && inicio.archivos.length > 0; texto: "RECIENTE"; extra: "Más  ›"; onPulsarExtra: inicio.mas() }
    Grid {
      visible: !raiz.buscando && inicio.archivos.length > 0
      width: parent.width
      columns: 2; columnSpacing: 8; rowSpacing: 8
      Repeater {
        model: inicio.archivos.slice(0, 4)
        Rectangle {
          width: (cuerpo.width - 8) / 2; height: 54; radius: raiz.r2
          color: zr.pressed ? raiz.velo(0.06) : zr.containsMouse || activeFocus ? (raiz.m3.surfaceHigh || raiz.velo(0.12)) : (raiz.m3.surfaceLow || raiz.velo(0.05))
          border.width: activeFocus ? 2 : (raiz.pixelado ? 1 : 0)
          border.color: activeFocus ? raiz.c.texto : (raiz.m3.outlineSubtle || raiz.velo(0.06))
          Behavior on color { ColorAnimation { duration: 140 } }
          activeFocusOnTab: true
          Accessible.role: Accessible.Button; Accessible.name: "Abrir " + modelData.nombre + (modelData.cuando ? ", " + modelData.cuando : "")
          Keys.onReturnPressed: inicio.abrir_reciente(index)
          Rectangle {
            x: 10; anchors.verticalCenter: parent.verticalCenter
            width: 34; height: 34; radius: raiz.pixelado ? 0 : 12
            color: raiz.m3.secondaryCont || raiz.velo(0.10)
            Image {
              id: iconoRec
              visible: (modelData.icono || "") !== ""
              anchors.centerIn: parent
              width: 20; height: 20; sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
              source: modelData.icono || ""; smooth: !raiz.pixelado || !!raiz.t.omarchy; mipmap: !raiz.pixelado || !!raiz.t.omarchy
            }
            Text { visible: !iconoRec.visible; anchors.centerIn: parent; text: "\uE8A5"; font.family: "Segoe Fluent Icons"; font.pixelSize: 16
                   font.variableAxes: ({ "opsz": 10.5 }); color: raiz.m3.onSecondaryCont || raiz.acento }
          }
          Column {
            x: 54; width: parent.width - x - 10; anchors.verticalCenter: parent.verticalCenter
            spacing: 1
            Texto { width: parent.width; text: modelData.nombre; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); font.bold: true }
            Texto { width: parent.width; visible: text !== ""; text: modelData.cuando || ""; color: raiz.c.tenue; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }) }
          }
          MouseArea { id: zr; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: inicio.abrir_reciente(index) }
          Onda { anchors.fill: parent; radius: parent.radius; pulsado: zr.pressed; color: raiz.c.texto }
        }
      }
    }
  }

  // ---------- pie tonal: píldora de cuenta, accesos rápidos y energía ----------
  Rectangle {
    id: pie
    x: 1; width: marco.width - 2
    y: marco.height - height - 1
    height: 60
    color: raiz.pieColor
    bottomLeftRadius: Math.max(0, raiz.radio - 1); bottomRightRadius: bottomLeftRadius
    Rectangle { width: parent.width; height: 1; color: raiz.m3.outlineSubtle || raiz.velo(0.06) }
    Rectangle {
      id: cuentaB
      x: 18; anchors.verticalCenter: parent.verticalCenter
      width: Math.min(nombreT.implicitWidth + 60, parent.width - 210); height: 40; radius: raiz.pixelado ? 0 : 20
      color: zcu.containsMouse || activeFocus ? (raiz.m3.surfaceHigh || raiz.velo(0.12)) : "transparent"
      border.width: activeFocus ? 2 : 0; border.color: raiz.c.texto
      Behavior on color { ColorAnimation { duration: 140 } }
      activeFocusOnTab: true
      Accessible.role: Accessible.Button; Accessible.name: "Tu cuenta: " + inicio.nombreUsuario
      Keys.onReturnPressed: inicio.cuenta()
      Rectangle {
        x: 5; anchors.verticalCenter: parent.verticalCenter
        width: 30; height: 30; radius: raiz.pixelado ? 0 : 15
        color: raiz.m3.primaryCont || raiz.acento
        Text {
          anchors.centerIn: parent
          text: (inicio.nombreUsuario.trim()[0] || "").toLocaleUpperCase()
          color: raiz.m3.onPrimaryCont || raiz.sobreAcento
          font.family: raiz.t.fuente; font.pixelSize: 13; font.variableAxes: ({ "opsz": 10.5 }); font.bold: true
        }
      }
      Texto { id: nombreT; x: 44; width: parent.width - x - 12; anchors.verticalCenter: parent.verticalCenter; font.bold: true
              text: inicio.nombreUsuario.trim().split(" ")[0].replace(/^./, function(l) { return l.toLocaleUpperCase() }) }
      MouseArea { id: zcu; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: inicio.cuenta() }
    }
    Row {
      anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter }
      spacing: 6
      BotonPie { glifo: "\uE896"; nombre: "Descargas"; onPulsar: inicio.abrir_carpeta("descargas") }
      BotonPie { glifo: "\uE8A5"; nombre: "Documentos"; onPulsar: inicio.abrir_carpeta("documentos") }
      BotonPie { glifo: "\uE713"; nombre: "Ajustes de Windows Bar"; onPulsar: { ventana.cerrar(); barra.menu() } }
      Rectangle { width: 1; height: 20; anchors.verticalCenter: parent.verticalCenter; color: raiz.m3.outlineSubtle || raiz.velo(0.08) }
      BotonPie { glifo: "\uE7E8"; nombre: "Apagar, reiniciar o suspender"; peligro: true; tam: 15; onPulsar: raiz.energiaAbierta = !raiz.energiaAbierta }
    }
  }

  // Menú emergente de energía (píldora tonal M3)
  Rectangle {
    visible: raiz.energiaAbierta
    anchors { right: marco.right; rightMargin: 16; bottom: pie.top; bottomMargin: 8 }
    width: 212; height: energia.height + 16
    radius: raiz.pixelado ? 0 : 20
    color: Qt.rgba(raiz.fondo.r, raiz.fondo.g, raiz.fondo.b, 1)
    border.width: raiz.pixelado ? 2 : 1; border.color: raiz.m3.outline || raiz.velo(0.18)
    z: 10
    Column {
      id: energia
      x: 8; y: 8; width: parent.width - 16
      spacing: 3
      Repeater {
        model: [["bloquear", "\uE72E", "Bloquear"], ["suspender", "\uE708", "Suspender"], ["salir", "\uF3B1", "Cerrar sesión"],
                ["reiniciar", "\uE777", "Reiniciar"], ["apagar", "\uE7E8", "Apagar"]]
        Rectangle {
          readonly property bool esApagar: modelData[0] === "apagar"
          width: energia.width; height: 36; radius: raiz.pixelado ? 0 : 14
          color: zen.containsMouse || activeFocus
                 ? (esApagar ? (raiz.m3.errorCont || raiz.velo(0.14)) : (raiz.m3.secondaryCont || raiz.velo(0.14)))
                 : "transparent"
          Behavior on color { ColorAnimation { duration: 120 } }
          activeFocusOnTab: true
          Accessible.role: Accessible.Button; Accessible.name: modelData[2]
          Keys.onReturnPressed: inicio.energia(modelData[0])
          Text {
            x: 12; anchors.verticalCenter: parent.verticalCenter; text: modelData[1]
            font.family: "Segoe Fluent Icons"; font.pixelSize: 14; font.variableAxes: ({ "opsz": 10.5 })
            color: parent.esApagar ? (raiz.m3.error || raiz.c.alerta || "#FF6B6B") : raiz.c.texto
          }
          Texto {
            x: 38; anchors.verticalCenter: parent.verticalCenter; text: modelData[2]
            font.bold: parent.esApagar
            color: parent.esApagar && zen.containsMouse ? (raiz.m3.onErrorCont || raiz.c.texto) : raiz.c.texto
          }
          MouseArea { id: zen; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: inicio.energia(modelData[0]) }
          Onda { anchors.fill: parent; radius: parent.radius; pulsado: zen.pressed; color: raiz.c.texto }
        }
      }
    }
  }
}

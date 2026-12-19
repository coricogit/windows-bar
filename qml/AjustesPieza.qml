import QtQuick

// Una opción del menú de ajustes (qml/Ajustes.qml), en cualquiera de sus formas:
// "baldosa" (con imagen o dibujo), "opcion" (pastilla), "interruptor", "boton" o "categoria". Con teclado (Tab, flechas, Intro, Espacio), con el foco a la vista
// y con nombre, papel y estado para el lector de pantalla (WCAG 2.1.1, 2.4.7, 4.1.2).
FocusScope {
  id: pieza
  property var o: ({})               // la opción: id, texto, elegido / marcado, imagen, muestra, glifo, prueba
  property string forma: "opcion"
  property string seccion: ""        // para el lector de pantalla: «Hora y fecha: Agujas»
  property var c: ({})               // colores del menú
  property real esc: 1
  property string imagen: ""         // la miniatura (puede llegar después)
  property var muestra: o.muestra
  property int columnas: 4           // baldosas: cuántas por fila en `ancho`
  property real ancho: 0
  property bool destacado: false     // botón principal (el de confirmar)
  property bool raya: false          // interruptor: una línea fina encima (separa las filas de una tarjeta)
  property bool fondoPropio: false   // interruptor fuera de una tarjeta (lo rápido): lleva su propio fondo
  property bool verFoco: true        // 2.3: el aro del foco, solo si se llegó con el teclado (Ajustes.qml lo dice)
  readonly property bool peligro: !!o.peligro
  readonly property real anchoBaldosa: ancho > 0 ? Math.floor((ancho - (columnas - 1) * Math.round(8 * esc)) / columnas)
                                                 : Math.round(176 * esc)
  readonly property bool elegido: !!o.elegido || !!o.marcado
  readonly property bool encima: raton.containsMouse
  signal activar()
  signal probar()
  signal dejar()
  signal flecha(int paso)            // categorías: se cambia con las flechas (una sola parada de Tab)
  property bool quiereFoco: false    // al rehacer el menú tras elegir, el foco vuelve aquí (WCAG 2.4.3)
  onQuiereFocoChanged: if (quiereFoco) forceActiveFocus(Qt.OtherFocusReason)
  Component.onCompleted: if (quiereFoco) forceActiveFocus(Qt.OtherFocusReason)

  activeFocusOnTab: forma !== "categoria" || elegido
  implicitWidth: forma === "baldosa" ? anchoBaldosa
                 : forma === "categoria" ? Math.round(190 * esc)
                 : etiqueta.implicitWidth + Math.round((forma === "interruptor" ? 88 : 30) * esc)
  implicitHeight: forma === "baldosa" ? cuadro.height + Math.round(28 * esc) : forma === "categoria" ? Math.round(44 * esc)
                  : forma === "interruptor" ? Math.round(44 * esc) : Math.round(32 * esc)
  width: implicitWidth
  height: implicitHeight

  Accessible.role: forma === "interruptor" ? Accessible.CheckBox : forma === "boton" ? Accessible.Button
                   : forma === "categoria" ? Accessible.PageTab : Accessible.RadioButton
  Accessible.name: (seccion !== "" && forma !== "categoria" && forma !== "boton" ? seccion + ": " : "") + (o.texto || "")
  Accessible.checkable: forma !== "boton"
  Accessible.checked: elegido
  Accessible.focusable: true
  Accessible.onPressAction: pieza.activar()
  Accessible.onToggleAction: pieza.activar()

  Keys.onReturnPressed: pieza.activar()
  Keys.onEnterPressed: pieza.activar()
  Keys.onSpacePressed: pieza.activar()
  function mover(paso) {
    if (forma === "categoria") { pieza.flecha(paso); return }
    pieza.nextItemInFocusChain(paso > 0).forceActiveFocus(paso > 0 ? Qt.TabFocusReason : Qt.BacktabFocusReason)
  }
  // Categorías (en columna): arriba y abajo cambian; a la derecha, a las opciones.
  Keys.onRightPressed: forma === "categoria" ? pieza.nextItemInFocusChain(true).forceActiveFocus(Qt.TabFocusReason) : mover(1)
  Keys.onDownPressed: mover(1)
  Keys.onLeftPressed: forma === "categoria" ? undefined : mover(-1)
  Keys.onUpPressed: mover(-1)
  onActiveFocusChanged: if (activeFocus && o.prueba) pieza.probar()

  // ---- el foco: un anillo del color del texto, fuera de la pieza (3:1 con el fondo) ----
  Rectangle {
    visible: pieza.activeFocus && pieza.verFoco
    anchors { fill: forma === "baldosa" ? cuadro : parent; margins: -3 }
    radius: forma === "baldosa" ? Math.round(10 * esc) : Math.round(8 * esc)
    color: "transparent"
    border.width: 2
    border.color: pieza.c.foco || "#FFFFFF"
    z: 5
  }

  // ---- baldosa: la imagen (o el dibujo) y el nombre debajo ----
  Rectangle {
    id: cuadro
    visible: forma === "baldosa"
    width: parent.width; height: Math.round(parent.width * 70 / 176)
    radius: Math.round(8 * esc)
    // Un trozo de la barra (el reloj, el tiempo...) va sobre el color de la barra: sin recuadro.
    color: (o.pegada && pieza.imagen !== "" ? pieza.c.barra : pieza.c.hueco) || "#1A1A1A"
    // Sin marco salvo la elegida (o bajo el ratón): más limpio.
    border.width: pieza.elegido ? 2 : pieza.encima ? 1 : 0
    border.color: pieza.elegido ? pieza.c.acento : pieza.c.tenue
    clip: true
    Image {
      visible: pieza.imagen !== ""
      anchors.centerIn: parent
      source: pieza.imagen
      width: parent.width - Math.round(12 * esc); height: parent.height - Math.round(12 * esc)
      fillMode: Image.PreserveAspectFit
      sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
      smooth: true; mipmap: true
      asynchronous: true
    }
    // Sin imagen todavía (o «Oculto»): su icono.
    Text {
      visible: pieza.imagen === "" && pieza.muestra === undefined
      anchors.centerIn: parent
      text: o.glifo || ""
      font.family: "Segoe Fluent Icons"
      font.pixelSize: Math.round(20 * esc); font.variableAxes: ({ "opsz": (Math.round(20 * esc)) >= 20 ? 36 : (Math.round(20 * esc)) > 12 ? 10.5 : 8 })
      color: pieza.c.tenue
    }
    // Posición: la pantalla con la barra en ese lado.
    Rectangle {
      visible: typeof pieza.muestra === "string"
      anchors.centerIn: parent
      width: Math.round(96 * esc); height: Math.round(54 * esc); radius: 3
      gradient: Gradient { GradientStop { position: 0; color: "#3B5A78" } GradientStop { position: 1; color: "#7B5E8C" } }
      Rectangle {
        readonly property string l: typeof pieza.muestra === "string" ? pieza.muestra : ""
        readonly property bool lado: l === "izquierda" || l === "derecha"
        color: "#141414"; radius: 2
        border.width: 1; border.color: pieza.c.acento
        x: l === "derecha" ? parent.width - width - 2 : lado ? 2 : 10
        y: l === "abajo" ? parent.height - height - 2 : l === "arriba" ? 2 : 6
        width: lado ? Math.round(7 * esc) : parent.width - 20
        height: lado ? parent.height - 12 : Math.round(7 * esc)
      }
    }
    // Colores: tres muestras.
    Row {
      visible: Array.isArray(pieza.muestra)
      anchors.centerIn: parent
      spacing: Math.round(6 * esc)
      Repeater {
        model: Array.isArray(pieza.muestra) ? pieza.muestra : []
        Rectangle { width: Math.round(22 * esc); height: width; radius: width / 2; color: modelData; border.width: 1; border.color: "#80FFFFFF" }
      }
    }
    Rectangle {          // lo elegido no se dice solo con color (WCAG 1.4.1): una marca
      visible: pieza.elegido
      anchors { right: parent.right; top: parent.top; margins: Math.round(5 * esc) }
      width: Math.round(18 * esc); height: width; radius: width / 2
      color: pieza.c.acento
      Text { anchors.centerIn: parent; text: ""; font.family: "Segoe Fluent Icons"; font.pixelSize: Math.round(10 * esc); font.variableAxes: ({ "opsz": (Math.round(10 * esc)) >= 20 ? 36 : (Math.round(10 * esc)) > 12 ? 10.5 : 8 }); color: pieza.c.sobreAcento }
    }
  }

  // ---- pastilla (opción, botón), fila con interruptor, categoría ----
  Rectangle {
    id: fondoPieza
    visible: forma !== "baldosa"
    anchors.fill: parent
    // 2.3, Fluent (Configuración de Windows 11): botones y opciones a 4 px; categorías y filas, a 6.
    radius: forma === "opcion" || forma === "boton" ? Math.round(4 * esc) : Math.round(6 * esc)
    // Sin bordes: la opción elegida se rellena del acento (y lleva ✓); la categoría elegida, una cápsula
    // del acento suave (la de Material).
    color: forma === "categoria" ? (pieza.elegido ? "transparent" : pieza.encima ? pieza.c.tarjetaEncima : "transparent")   // la elegida: la cápsula que se desliza (Ajustes.qml)
           : forma === "interruptor" ? (pieza.encima ? pieza.c.tarjetaEncima : pieza.fondoPropio ? pieza.c.tarjeta : "transparent")
           : pieza.destacado || (forma === "opcion" && pieza.elegido) ? pieza.c.acento
           : pieza.encima ? pieza.c.tarjetaEncima : pieza.c.hueco
    border.width: pieza.peligro ? 1 : 0
    border.color: pieza.c.alerta || "#FF8A80"
    Behavior on color { ColorAnimation { duration: 220; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0, 1, 1, 1] } }
  }
  Onda { visible: forma !== "baldosa"; anchors.fill: parent; radius: fondoPieza.radius; pulsado: raton.pressed; color: pieza.c.texto || "#FFFFFF" }
  Rectangle {          // (2.2: sin la raya de Windows; la cápsula ya dice cuál es)
    visible: false
    x: 0; anchors.verticalCenter: parent.verticalCenter
    width: Math.round(3 * esc); height: Math.round(16 * esc); radius: width / 2
    color: pieza.c.acento
  }
  Rectangle {          // entre las filas de una tarjeta
    visible: forma === "interruptor" && pieza.raya
    x: Math.round(12 * esc); width: parent.width - 2 * x; height: 1
    color: pieza.c.linea; opacity: 0.45
  }
  // Interruptor: el de Windows 11, a la derecha.
  Rectangle {
    visible: forma === "interruptor"
    anchors { right: parent.right; rightMargin: Math.round(12 * esc); verticalCenter: parent.verticalCenter }
    // 2.3: el de Windows 11 (40 × 20): la bolita crece un poco bajo el ratón y se estira al pulsar.
    width: Math.round(40 * esc); height: Math.round(20 * esc); radius: height / 2
    color: pieza.elegido ? pieza.c.acento : "transparent"
    border.width: pieza.elegido ? 0 : 1; border.color: pieza.c.tenue
    Behavior on color { ColorAnimation { duration: 200 } }
    Rectangle {
      readonly property real t: Math.round((pieza.encima ? 14 : 12) * esc)
      width: raton.pressed ? t + Math.round(3 * esc) : t; height: t; radius: t / 2
      anchors.verticalCenter: parent.verticalCenter
      x: pieza.elegido ? parent.width - width - Math.round(4 * esc) : Math.round(4 * esc)
      color: pieza.elegido ? pieza.c.sobreAcento : pieza.c.tenue
      Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0, 1, 1, 1] } }
      Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0, 1, 1, 1] } }
    }
  }
  // Categoría: icono a la izquierda y el nombre al lado.
  Text {
    visible: forma === "categoria"
    x: Math.round(16 * esc)
    anchors.verticalCenter: parent.verticalCenter
    text: o.glifo || ""
    font.family: "Segoe Fluent Icons"
    font.pixelSize: Math.round(15 * esc); font.variableAxes: ({ "opsz": (Math.round(15 * esc)) >= 20 ? 36 : (Math.round(15 * esc)) > 12 ? 10.5 : 8 })
    color: pieza.c.texto
  }
  Text {
    id: etiqueta
    text: (forma === "opcion" && pieza.elegido ? "✓  " : "") + (o.texto || "")
    color: pieza.destacado || (forma === "opcion" && pieza.elegido) ? pieza.c.sobreAcento : pieza.c.texto
    font.family: pieza.c.fuente || "Segoe UI Variable"
    font.pixelSize: Math.round(13 * esc); font.variableAxes: ({ "opsz": (Math.round(13 * esc)) >= 20 ? 36 : (Math.round(13 * esc)) > 12 ? 10.5 : 8 })
    font.bold: forma === "baldosa" && pieza.elegido || pieza.destacado
    elide: Text.ElideRight
    width: forma === "baldosa" ? parent.width : forma === "interruptor" ? Math.min(implicitWidth, parent.width - x - Math.round(64 * esc)) : implicitWidth
    horizontalAlignment: forma === "categoria" || forma === "interruptor" ? Text.AlignLeft : Text.AlignHCenter
    x: forma === "interruptor" ? Math.round(14 * esc) : forma === "categoria" ? Math.round(46 * esc) : forma === "baldosa" ? 0 : (parent.width - width) / 2
    y: forma === "baldosa" ? cuadro.height + Math.round(6 * esc) : (parent.height - height) / 2
  }

  MouseArea {
    id: raton
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onEntered: if (o.prueba) pieza.probar()
    onExited: if (o.prueba) pieza.dejar()
    onClicked: { pieza.forceActiveFocus(Qt.MouseFocusReason); pieza.activar() }
  }
}

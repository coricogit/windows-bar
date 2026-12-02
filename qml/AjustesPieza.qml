import QtQuick

// Una opción del menú de ajustes (qml/Ajustes.qml), en cualquiera de sus formas:
// "baldosa" (con imagen, dibujo o muestras de color), "tarjeta" (nombre y una línea debajo: los
// preajustes), "opcion" (pastilla), "interruptor", "boton" o "categoria". Con teclado (Tab, flechas, Intro, Espacio), con el foco a la vista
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
  property var gamas: o.gamas                 // temas: los acentos de sus gamas, en bolitas
  readonly property bool conGamas: !!gamas && gamas.length > 0
  property int columnas: 4           // baldosas: cuántas por fila en `ancho`
  property real ancho: 0
  property bool destacado: false     // botón principal (el de confirmar)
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
  implicitWidth: forma === "baldosa" || forma === "tarjeta" ? anchoBaldosa
                 : forma === "categoria" ? Math.round(190 * esc)
                 : etiqueta.implicitWidth + Math.round((forma === "interruptor" ? 52 : 30) * esc)
  implicitHeight: forma === "baldosa" ? cuadro.height + Math.round(28 * esc) : forma === "categoria" ? Math.round(38 * esc)
                  : forma === "tarjeta" ? Math.round(56 * esc) : Math.round(34 * esc)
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
    visible: pieza.activeFocus
    anchors { fill: forma === "baldosa" ? cuadro : parent; margins: -3 }
    radius: (forma === "opcion" || forma === "interruptor" || forma === "categoria" ? height / 2 : Math.round(12 * esc))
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
    border.width: pieza.elegido ? 2 : 1
    border.color: pieza.elegido ? pieza.c.acento : pieza.encima ? pieza.c.tenue : pieza.c.linea
    clip: true
    Image {
      visible: pieza.imagen !== ""
      anchors.centerIn: parent
      source: pieza.imagen
      width: parent.width - Math.round(12 * esc); height: parent.height - Math.round(12 * esc)
      fillMode: Image.PreserveAspectFit
      sourceSize: Qt.size(width * 2, height * 2)
      smooth: true; mipmap: true
      asynchronous: true
    }
    // Sin imagen todavía (o «Oculto»): su icono.
    Text {
      visible: pieza.imagen === "" && pieza.muestra === undefined
      anchors.centerIn: parent
      text: o.glifo || ""
      font.family: "Segoe Fluent Icons"
      font.pixelSize: Math.round(20 * esc)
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
      Text { anchors.centerIn: parent; text: ""; font.family: "Segoe Fluent Icons"; font.pixelSize: Math.round(10 * esc); color: pieza.c.sobreAcento }
    }
  }

  // ---- tarjeta (preajustes): el nombre y, debajo, qué lleva ----
  Column {
    visible: forma === "tarjeta"
    x: Math.round(14 * esc); anchors.verticalCenter: parent.verticalCenter
    width: parent.width - 2 * x
    spacing: Math.round(2 * esc)
    z: 2
    Text {
      width: parent.width
      text: o.texto || ""
      elide: Text.ElideRight
      color: pieza.c.texto
      font.family: pieza.c.fuente || "Segoe UI"; font.pixelSize: Math.round(13 * esc); font.bold: true
    }
    Text {
      width: parent.width
      text: o.detalle || ""
      elide: Text.ElideRight
      color: pieza.c.tenue
      font.family: pieza.c.fuente || "Segoe UI"; font.pixelSize: Math.round(11 * esc)
    }
  }

  // ---- pastilla (opción, interruptor, botón, categoría) y tarjeta ----
  Rectangle {
    visible: forma !== "baldosa"
    anchors.fill: parent
    radius: forma === "boton" ? Math.round(6 * esc) : forma === "tarjeta" ? Math.round(12 * esc) : height / 2
    color: forma === "categoria" ? (pieza.elegido ? pieza.c.acento : pieza.encima ? pieza.c.tarjetaEncima : "transparent")
           : pieza.destacado ? pieza.c.acento
           : ((forma === "opcion" || forma === "tarjeta") && pieza.elegido) ? pieza.c.acentoSuave
           : pieza.encima ? pieza.c.tarjetaEncima : pieza.c.tarjeta
    border.width: forma === "categoria" ? 0 : (forma === "opcion" || forma === "interruptor" || forma === "tarjeta") && pieza.elegido || pieza.peligro ? 2 : 1
    border.color: pieza.peligro ? pieza.c.alerta || "#FF8A80"
                  : (forma === "opcion" || forma === "interruptor" || forma === "tarjeta") && pieza.elegido ? pieza.c.acento : pieza.c.linea
  }
  // Interruptor: la casilla, con marca si está puesto.
  Rectangle {
    visible: forma === "interruptor"
    x: Math.round(12 * esc); anchors.verticalCenter: parent.verticalCenter
    width: Math.round(18 * esc); height: width; radius: Math.round(4 * esc)
    color: pieza.elegido ? pieza.c.acento : "transparent"
    border.width: 2; border.color: pieza.elegido ? pieza.c.acento : pieza.c.tenue
    Text { visible: pieza.elegido; anchors.centerIn: parent; text: ""; font.family: "Segoe Fluent Icons"; font.pixelSize: Math.round(11 * esc); color: pieza.c.sobreAcento }
  }
  // Categoría: icono a la izquierda y el nombre al lado.
  Text {
    visible: forma === "categoria"
    x: Math.round(12 * esc)
    anchors.verticalCenter: parent.verticalCenter
    text: o.glifo || ""
    font.family: "Segoe Fluent Icons"
    font.pixelSize: Math.round(15 * esc)
    color: pieza.elegido ? pieza.c.sobreAcento : pieza.c.texto
  }
  // Baldosa de un tema: sus gamas de color, en bolitas a la derecha del nombre.
  Row {
    visible: forma === "baldosa" && pieza.conGamas
    anchors.right: parent.right
    y: cuadro.height + Math.round(9 * esc)
    spacing: Math.round(4 * esc)
    Repeater {
      model: pieza.conGamas ? pieza.gamas : []
      Rectangle { width: Math.round(10 * esc); height: width; radius: width / 2; color: modelData; border.width: 1; border.color: "#40FFFFFF" }
    }
  }
  Text {
    id: etiqueta
    visible: forma !== "tarjeta"
    text: (forma === "opcion" && pieza.elegido ? "✓  " : "") + (o.texto || "")
    color: (forma === "categoria" && pieza.elegido) || pieza.destacado ? pieza.c.sobreAcento : pieza.c.texto
    font.family: pieza.c.fuente || "Segoe UI"
    font.pixelSize: Math.round(13 * esc)
    font.bold: (forma === "baldosa" || forma === "categoria") && pieza.elegido || pieza.destacado
    elide: Text.ElideRight
    width: forma === "baldosa" ? parent.width - (pieza.conGamas ? pieza.gamas.length * Math.round(14 * esc) + 4 : 0) : forma === "interruptor" ? Math.min(implicitWidth, parent.width - x - Math.round(8 * esc)) : implicitWidth
    horizontalAlignment: forma === "categoria" || pieza.conGamas ? Text.AlignLeft : Text.AlignHCenter
    x: forma === "interruptor" ? Math.round(40 * esc) : forma === "categoria" ? Math.round(40 * esc) : forma === "baldosa" ? 0 : (parent.width - width) / 2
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

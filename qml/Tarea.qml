import QtQuick
import "Tono.js" as Tono

// El botón de una ventana (o de un programa anclado).
Item {
  id: tarea
  property var tema
  property real alto: 40
  property string clave
  property string titulo
  property string programa: titulo
  property string icono
  property bool activa: false
  property bool abierta: false
  property bool minimizada: false
  property bool atencion: false        // el programa pide atención (el naranja de Windows)
  // Lo que el programa pone en su botón (descargas, copias...): {estado, valor 0-100} o null.
  // estado: "normal", "pausa", "error" o "indeterminado" (sin medida).
  property var progreso: null
  readonly property bool conProgreso: !!progreso && !!progreso.estado
  // La marca que el programa pone sobre su icono (mensajes sin leer, su estado...): una imagen o "".
  property string marca: ""
  // Prisma (Funciones): el color propio de su icono ("" si es gris o está apagado).
  property string tono: ""
  property int cuenta: 0
  property int indice: 0
  // Lector de pantalla: el programa y cómo está (WCAG 4.1.2).
  Accessible.role: Accessible.Button
  Accessible.name: titulo + (cuenta > 1 ? ", " + cuenta + " ventanas" : "") + (activa ? ", activa" : "")
                   + (minimizada ? ", minimizada" : "") + (atencion ? ", pide atención" : "") + (!abierta ? ", anclado" : "")
                   + (!conProgreso ? "" : progreso.estado === "indeterminado" ? ", trabajando"
                      : ", " + progreso.valor + " %" + (progreso.estado === "pausa" ? " en pausa" : progreso.estado === "error" ? " con error" : ""))
  Accessible.focusable: true
  Accessible.onPressAction: barra.pulsar_tarea(tarea.clave, false)
  property var lista
  // Arrastre: el botón sigue al ratón y los demás se apartan.
  property bool arrastrando: false
  readonly property bool v: tema.vertical
  property real ratonX: 0          // en la lista, a lo largo de la barra
  property real agarre: 0          // dónde se cogió, dentro del botón
  z: arrastrando ? 10 : 0
  transform: Translate {
    x: tarea.arrastrando && !tarea.v ? tarea.ratonX - tarea.agarre - tarea.x : 0
    y: tarea.arrastrando && tarea.v ? tarea.ratonX - tarea.agarre - tarea.y : 0
  }
  readonly property var c: tema.colores
  // El color del texto, muy transparente: los colores del tema llegan como texto ("#RRGGBB") y sin
  // pasarlos a color no tienen .r .g .b (el velo salía negro).
  function velo(a) { var k = Qt.lighter(c.texto, 1.0); return Qt.rgba(k.r, k.g, k.b, a) }
  readonly property string estilo: tema.indicador
  readonly property bool maqueta: !!tema.maqueta
  readonly property bool dualDock: !!tema.esDockDual
  readonly property real paso: tema.omarchy ? 27 : maqueta ? (tema.pasoMq || 48) : dualDock ? tema.icono + 18 : tema.dock ? tema.icono + 16 : tema.compacto ? 32 : 42
  // Onda magnética (Wave Magnifier): cercanía 0..1 al cursor con escala y elevación suaves
  // sin mutar el ancho de la celda (evita parpadeo del vidrio DWM y desfase al arrastrar).
  readonly property real prox: {
    if (!tema.dock || !lista || lista.ratonX < -500 || tema.lupa <= 0) return 0
    var d = Math.abs((v ? y + height / 2 : x + paso / 2) - lista.ratonX)
    return Math.max(0, 1 - d / 118)
  }
  readonly property real lupa: 1 + tema.lupa * prox
  readonly property int origen: ({ abajo: Item.Bottom, arriba: Item.Top, izquierda: Item.Left, derecha: Item.Right })[tema.lado] || Item.Bottom
  // En dock dual: centrado en el squircle superior (y=6..50, centro 28 => desplazamiento -2 px)
  readonly property real hacia: maqueta ? 0 : dualDock ? -2 : tema.compactaDock ? -2 : tema.dock ? 3 : 0
  // El programa activo lleva su nombre al lado: se sabe cuál es sin mirar el color (WCAG 1.4.1).
  readonly property bool conNombre: dualDock && !v && activa && abierta && programa !== "" && !(lista && lista.ordenando)
  property real ladoNombre: conNombre ? Math.min(etNombre.implicitWidth, 150 * escalaTexto) + 14 : 0
  readonly property real escalaTexto: Math.min(2, barra.escala || 1)
  Behavior on ladoNombre { enabled: barra.mover; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
  width: v ? alto : paso + ladoNombre
  height: v ? paso : alto

  // Rebote vertical elástico al pulsar una app en el dock (launch bounce DMS)
  property real reboteY: 0
  SequentialAnimation {
    id: animRebote
    NumberAnimation { target: tarea; property: "reboteY"; to: -11; duration: 135; easing.type: Easing.OutCubic }
    NumberAnimation { target: tarea; property: "reboteY"; to: 2; duration: 115; easing.type: Easing.InOutQuad }
    NumberAnimation { target: tarea; property: "reboteY"; to: -4; duration: 95; easing.type: Easing.OutQuad }
    NumberAnimation { target: tarea; property: "reboteY"; to: 0; duration: 95; easing.type: Easing.InOutQuad }
  }

  Rectangle {
    // En el dock dual con marca deslizante, la píldora activa la dibuja pildoraActiva (deslizándose entre apps).
    readonly property bool activaDeslizante: tarea.dualDock && !!tarea.tema.marcaDesliza && !tarea.v
    anchors { fill: parent; margins: tarea.maqueta ? 0 : tarea.dualDock ? 2 : tarea.tema.compacto ? 1 : 3
              topMargin: tarea.maqueta ? (tarea.height - (tarea.tema.botonMq || 44)) / 2 : tarea.dualDock ? 6 : undefined
              bottomMargin: tarea.maqueta ? (tarea.height - (tarea.tema.botonMq || 44)) / 2 : tarea.dualDock ? 10 : undefined }
    radius: tarea.tema.pixelado ? 0 : tarea.maqueta ? tarea.tema.radioBoton : tarea.dualDock ? 14 : tarea.tema.dock ? Math.min(height / 2, 14) : Math.min(Math.max(tema.radio, tema.radioBoton), 10)
    readonly property color pildora: { var k = Qt.lighter(tarea.c.acento_grafico || tarea.c.acento, 1.0)
                                       return tarea.tema.id === "original" || tarea.tema.id === "minimo" ? tarea.velo(tarea.dualDock && tarea.tema.tinteActivo || 0.13) : Qt.rgba(k.r, k.g, k.b, tarea.dualDock ? (tarea.tema.tinteActivo || 0.22) : 0.24) }
    color: tarea.maqueta ? (raton.containsMouse || suelta.containsDrag ? tarea.velo(0.08) : "transparent")
           : tarea.activa && tarea.estilo === "relleno" ? tarea.c.acento
           : tarea.activa && tarea.tema.dock && !activaDeslizante ? pildora
           : (raton.containsMouse && (tarea.dualDock || !tarea.tema.dock)) || suelta.containsDrag ? tarea.velo(tarea.dualDock ? 0.09 : 0.12)
           : "transparent"
    border.width: tarea.elegida && !tarea.dualDock ? 2 : 0        // elegida con el teclado
    border.color: tarea.c.acento
    Behavior on color { ColorAnimation { duration: 260; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0, 1, 1, 1] } }
    // 2.2: al pasar a ser la activa, la píldora sale estirándose desde el centro (Material).
    transform: Scale { id: estira; origin.x: fondoTarea.width / 2; origin.y: fondoTarea.height / 2 }
    id: fondoTarea
    NumberAnimation { id: animEstira; target: estira; property: "xScale"; from: 0.25; to: 1; duration: 250
                      easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0, 1, 1, 1] }
    Connections {
      target: tarea
      function onActivaChanged() { if (tarea.activa && tarea.tema.dock && !tarea.maqueta && barra.animar) animEstira.restart() }
    }
  }
  Onda {
    anchors { fill: parent; margins: tarea.maqueta ? 0 : tarea.dualDock ? 2 : tarea.tema.compacto ? 1 : 3
              topMargin: tarea.maqueta ? (tarea.height - (tarea.tema.botonMq || 44)) / 2 : tarea.dualDock ? 6 : undefined
              bottomMargin: tarea.maqueta ? (tarea.height - (tarea.tema.botonMq || 44)) / 2 : tarea.dualDock ? 10 : undefined }
    radius: tarea.tema.pixelado ? 0 : tarea.maqueta ? tarea.tema.radioBoton : tarea.dualDock ? 14 : tarea.tema.dock ? Math.min(height / 2, 14) : Math.min(Math.max(tarea.tema.radio, tarea.tema.radioBoton), 10)
    pulsado: raton.pressed
    color: tarea.c.texto
  }
  // Pide atención: squircle cálido con la misma geometría que el botón (sin pisar el punto inferior).
  Rectangle {
    id: llama
    visible: tarea.atencion && !tarea.activa
    anchors { fill: parent; margins: tarea.dualDock ? 2 : tarea.tema.compacto ? 1 : 3
              topMargin: tarea.dualDock ? 6 : undefined
              bottomMargin: tarea.dualDock ? 10 : undefined }
    radius: tarea.tema.pixelado ? 0 : tarea.dualDock ? 14 : Math.min(Math.max(tarea.tema.radio, tarea.tema.radioBoton), 10)
    color: tarea.c.atencion || "#E8912D"
    opacity: 0.42
    SequentialAnimation on opacity {
      running: llama.visible && barra.animar
      loops: 4
      NumberAnimation { to: 0.72; duration: 450; easing.type: Easing.InOutSine }
      NumberAnimation { to: 0.25; duration: 450; easing.type: Easing.InOutSine }
      onFinished: llama.opacity = 0.42
    }
  }
  // Prisma (2.1.4): sin halo. El color del programa va solo en la raya de la activa (abajo y en la
  // marca que se desliza, Modulo.qml): el halo de su icono con la raya encima eran dos manchas.
  readonly property bool elegida: esPrimaria && barra.seleccion === "t:" + clave
  onElegidaChanged: {
    if (!elegida) { barra.soltar(clave); return }
    Qt.callLater(enfocar)
  }
  // Un momento después: moverla mientras la lista se recoloca (un programa que se abre o pide atención) cerraba la barra.
  function enfocar() {
    if (!elegida || !lista) return
    lista.positionViewAtIndex(indice, ListView.Contain)
    var p = tarea.mapToGlobal(tarea.width / 2, tarea.height / 2)
    barra.apuntar(clave, p.x, p.y)
  }

  // Varias ventanas del programa (Funciones → «Pilas de ventanas»): detrás del icono asoman
  // una copia (2 ventanas) o dos (3 o más), más tenues y corridas hacia arriba a la derecha.
  readonly property int pila: tarea.tema.pilas && !tarea.dualDock && tarea.abierta && tarea.icono !== "" ? Math.min(2, Math.max(0, tarea.cuenta - 1)) : 0
  Repeater {
    model: tarea.pila
    Image {
      readonly property int capa: tarea.pila - index      // la más lejana, primero: queda debajo
      readonly property real corre: Math.max(2, Math.round(tarea.tema.icono / 8)) * capa
      x: dibujo.x + corre * dibujo.scale
      y: dibujo.y - corre * 0.7 * dibujo.scale
      width: dibujo.width; height: dibujo.height
      transformOrigin: dibujo.transformOrigin
      scale: dibujo.scale * (1 - 0.07 * capa)
      opacity: capa === 1 ? 0.45 : 0.22
      sourceSize: dibujo.sourceSize
      source: dibujo.source
      smooth: dibujo.smooth
      mipmap: dibujo.mipmap
    }
  }
  Image {
    id: dibujo
    anchors.verticalCenter: parent.verticalCenter
    x: (tarea.v ? (tarea.width - width) / 2 + (tarea.tema.lado === "izquierda" ? -tarea.hacia : tarea.hacia) : (tarea.paso - width) / 2)
    anchors.verticalCenterOffset: tarea.v ? 0 : tarea.tema.lado === "arriba" ? -tarea.hacia : tarea.hacia
    transformOrigin: tarea.tema.dock ? tarea.origen : Item.Center
    width: tarea.tema.icono; height: tarea.tema.icono
    // A su tamaño exacto en pantalla (con la escala del monitor), reducido una vez con buen filtro: el
    // dibujo por software lo reduce mal, así que en reposo no se carga más grande. Mientras la lupa lo
    // agranda, al tamaño de la lupa (se reducía de ese a 34 px en reposo y quedaba blando).
    readonly property int lado: Math.ceil(tarea.tema.icono * (tarea.tema.dock && tarea.lupa > 1.01 ? 1 + tarea.tema.lupa : 1)
                                          * Screen.devicePixelRatio)
    sourceSize: Qt.size(lado, lado)
    source: tarea.icono === "" ? "" : tarea.icono + tarea.tema.estiloIconos
    smooth: !tarea.tema.pixelado || !!tarea.tema.omarchy
    mipmap: !tarea.tema.pixelado || !!tarea.tema.omarchy
    opacity: tarea.tema.omarchy && !tarea.abierta ? 0.75 : 1        // anclado sin abrir, más apagado
    scale: tarea.tema.dock ? tarea.lupa * (raton.pressed ? 0.9 : 1)
           : raton.pressed ? 0.85 : raton.containsMouse || suelta.containsDrag ? 1.1 : 1
    Behavior on scale { enabled: barra.animar; NumberAnimation { duration: tarea.tema.dock ? (raton.pressed ? 120 : 70) : 110
                                          easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0, 1, 1, 1] } }
    // Onda macOS + rebote elástico al hacer clic
    transform: Translate {
      readonly property real d: tarea.dualDock && barra.animar ? (5 * tarea.prox)
                                : tarea.tema.dock && !tarea.maqueta && raton.containsMouse && !raton.pressed && barra.animar ? 2 : 0
      x: !tarea.v ? 0 : tarea.tema.lado === "izquierda" ? d : -d
      y: tarea.v ? 0 : (tarea.tema.lado === "arriba" ? d : -d) + tarea.reboteY
      Behavior on x { enabled: barra.animar; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
      Behavior on y { enabled: barra.animar && !animRebote.running; NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
    }
  }
  // La marca del programa, dentro de la esquina de abajo a la derecha del icono como en Windows, con un
  // filo del color de la barra para que se despegue del dibujo. Sigue al icono cuando crece (la lupa del
  // dock lo agranda desde su borde de abajo, no desde el centro): se calcula esa esquina ya agrandada.
  Rectangle {
    id: marcaIcono
    visible: tarea.marca !== "" && tarea.abierta
    readonly property real s: dibujo.scale
    // El punto desde el que crece el icono, dentro de él (transformOrigin).
    readonly property real ox: dibujo.transformOrigin === Item.Left ? 0 : dibujo.transformOrigin === Item.Right ? dibujo.width : dibujo.width / 2
    readonly property real oy: dibujo.transformOrigin === Item.Top ? 0 : dibujo.transformOrigin === Item.Bottom ? dibujo.height : dibujo.height / 2
    readonly property real esquinaX: dibujo.x + ox + (dibujo.width - ox) * s
    readonly property real esquinaY: dibujo.y + oy + (dibujo.height - oy) * s
    readonly property real lado: Math.min(18, Math.round(tarea.tema.icono * 0.45)) * s
    width: lado + 2; height: lado + 2
    radius: tarea.tema.pixelado ? 0 : width / 2
    color: tarea.c.fondo
    x: esquinaX - width + 2
    y: esquinaY - height + 2
    Image {
      anchors.centerIn: parent
      width: parent.lado; height: parent.lado
      sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
      source: tarea.marca
      smooth: !tarea.tema.pixelado || !!tarea.tema.omarchy
    }
  }
  Texto {
    id: etNombre
    visible: tarea.ladoNombre > 20
    x: tarea.paso - 4
    width: Math.max(0, tarea.ladoNombre - 10)
    anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: -2
    text: tarea.programa; elide: Text.ElideRight
    font.pixelSize: Math.round(13 * tarea.escalaTexto); _opsz: 10.5; font.bold: true
    color: tarea.c.texto
  }
  // Foco del teclado (Win+T y las flechas): un anillo del color del texto, separado del botón.
  Rectangle {
    visible: tarea.elegida && tarea.dualDock
    anchors { fill: parent; margins: -2; topMargin: 2; bottomMargin: 6 }
    radius: tarea.tema.pixelado ? 0 : 18
    color: "transparent"; border.width: 2; border.color: tarea.c.texto
  }
  // Cuántas ventanas tiene, o un signo si pide atención.
  Rectangle {
    readonly property bool pide: tarea.atencion && !tarea.activa
    visible: tarea.dualDock && !tarea.v && (pide || (tarea.cuenta > 1 && !!tarea.tema.pilas))
    z: 3
    x: tarea.paso - width - 1; y: 5
    width: Math.max(18, nVent.implicitWidth + 8); height: 18
    radius: tarea.tema.pixelado ? 0 : 9
    color: pide ? "#B3261E" : tarea.c.texto
    border.width: pide ? 1 : 0; border.color: "#FFFFFF"
    Texto {
      id: nVent
      anchors.centerIn: parent
      text: parent.pide ? "!" : tarea.cuenta > 9 ? "9+" : tarea.cuenta
      font.pixelSize: 11; _opsz: 8; font.bold: true
      color: parent.pide ? "#FFFFFF" : Tono.sobre(tarea.c.texto)
    }
  }
  Text {         // sin icono: la inicial
    x: (tarea.v ? tarea.width : tarea.paso) / 2 - width / 2
    anchors.verticalCenter: parent.verticalCenter
    anchors.verticalCenterOffset: tarea.v ? 0 : (tarea.dualDock ? -2 : 0)
    visible: tarea.icono === ""
    text: tarea.titulo.charAt(0).toUpperCase()
    color: tarea.c.texto
    font.family: tarea.tema.fuente
    font.pixelSize: 17; font.variableAxes: ({ "opsz": 10.5 }); font.bold: true
  }

  // Indicador de abierta / activa, el mismo en todos los temas (como Windows 11): una raya
  // corta y tenue si está abierta, larga y del color de acento si es la activa. Con varias
  // ventanas, un segundo trazo asoma detrás.
  Item {
    id: indicador
    visible: tarea.abierta && (tarea.estilo === "linea" || tarea.estilo === "punto") && (!tarea.tema.omarchy || tarea.activa || tarea.cuenta > 1)
    readonly property bool varias: tarea.cuenta > 1 && !tarea.dualDock      // en el dock dual, el número lo dice
    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom
              bottomMargin: tarea.maqueta ? (tarea.height - (tarea.tema.botonMq || 44)) / 2 + 2 : tarea.dualDock ? 3 : tarea.tema.omarchy ? 1 : tarea.tema.compacto ? 0 : 2 }
    width: raya.width + (varias ? 4 : 0); height: raya.height
    Rectangle {        // la segunda ventana, detrás
      visible: indicador.varias
      x: 4; width: raya.width; height: raya.height
      radius: raya.radius
      color: tarea.c.tenue
      opacity: 0.45
    }
    // Con la marca que se desliza (Funciones), la raya de acento es una sola, de la lista
    // (Modulo.qml): aquí queda la corta y tenue también en la activa.
    readonly property bool resaltada: tarea.activa && !tarea.maqueta && !(tarea.tema.marcaDesliza && !tarea.v)
    Rectangle {
      id: raya
      // En el dock: un punto si está abierta y una píldora corta si es la activa.
      // En la maqueta, una rayita gris de 6 x 3 en todos los abiertos (la activa ya tiene su cápsula).
      width: tarea.maqueta ? 6 : tarea.dualDock ? (indicador.resaltada ? 16 : 5) : tarea.tema.dock ? (indicador.resaltada ? 16 : 4) : (indicador.resaltada ? (tarea.tema.omarchy ? 11 : 24) : 6)
      height: tarea.maqueta ? 3 : tarea.dualDock ? 3 : tarea.tema.dock ? 4 : tarea.tema.omarchy ? 2 : (tarea.tema.compacto ? 2 : 3) + (indicador.resaltada ? 1 : 0)
      radius: tarea.tema.pixelado ? 0 : height / 2
      // Con Prisma, la activa del color de su icono (más oscuro en los temas claros).
      readonly property string tono: tarea.tema.prisma ? tarea.tono : ""
      color: !indicador.resaltada ? tarea.c.tenue : tarea.tema.omarchy ? tarea.c.texto
             : tono !== "" ? (tarea.tema.clara ? Qt.darker(tono, 1.7) : tono)
             : (tarea.c.acento_grafico || tarea.c.acento)      // una marca, no texto: basta 3:1 (temas.con_accesible)
      Behavior on width { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
      Behavior on color { ColorAnimation { duration: 140 } }
    }
  }
  Rectangle {
    visible: tarea.abierta && !tarea.activa && tarea.estilo === "relleno"
    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 3 }
    width: 12; height: 2
    color: tarea.c.tenue
  }
  Repeater {
    model: tarea.estilo === "corchetes" && tarea.abierta ? ["[", "]"] : []
    Text {
      x: index ? tarea.width - width : 0
      height: tarea.height
      verticalAlignment: Text.AlignVCenter
      text: modelData
      color: tarea.activa ? tarea.c.acento : tarea.c.tenue
      font.family: tarea.tema.fuente
      font.pixelSize: tarea.tema.tamano + 4; font.variableAxes: ({ "opsz": (tarea.tema.tamano + 4) >= 20 ? 36 : (tarea.tema.tamano + 4) > 12 ? 10.5 : 8 })
    }
  }

  // Progreso: una barrita encima de la raya de abierta, del color de acento; ámbar en pausa
  // y del de alerta si falla. Sin medida, un trozo va y viene (quieto si no se anima nada).
  Item {
    id: barrita
    visible: tarea.conProgreso
    readonly property string estado: tarea.conProgreso ? tarea.progreso.estado : ""
    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom
              bottomMargin: tarea.dualDock ? 11 : (tarea.tema.compacto ? 0 : 2) + (indicador.visible ? raya.height + 2 : 1) }
    width: Math.max(14, tarea.width - (tarea.dualDock ? 14 : tarea.tema.compacto ? 8 : 12))
    height: tarea.tema.compacto ? 2 : 3
    // En las barras translúcidas el contraste lleva la alerta casi a blanco, como el acento: ahí
    // el error no se distinguiría del progreso normal, así que va en un rojo fijo.
    readonly property color alerta: Qt.lighter(tarea.c.alerta, 1.0).hsvSaturation < 0.25 ? "#E5484D" : tarea.c.alerta
    readonly property color color: estado === "error" ? alerta
                                 : estado === "pausa" ? (tarea.c.atencion || "#E8912D") : (tarea.c.acento_grafico || tarea.c.acento)
    Rectangle {      // el carril
      anchors.fill: parent
      radius: tarea.tema.pixelado ? 0 : height / 2
      color: tarea.c.tenue
      opacity: 0.35
    }
    Rectangle {
      id: lleno
      readonly property bool sinMedida: barrita.estado === "indeterminado"
      property real ida: 0.35          // dónde va el trozo sin medida (0-1)
      x: sinMedida ? (barrita.width - width) * ida : 0
      width: sinMedida ? barrita.width * 0.35 : barrita.width * Math.max(0, Math.min(100, tarea.conProgreso ? tarea.progreso.valor : 0)) / 100
      height: parent.height
      radius: tarea.tema.pixelado ? 0 : height / 2
      color: barrita.color
      Behavior on width { enabled: barra.mover && !lleno.sinMedida; NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
      SequentialAnimation on ida {
        running: barrita.visible && lleno.sinMedida && barra.mover
        loops: Animation.Infinite
        NumberAnimation { from: 0; to: 1; duration: 900; easing.type: Easing.InOutSine }
        NumberAnimation { from: 1; to: 0; duration: 900; easing.type: Easing.InOutSine }
      }
    }
  }

  // Archivos arrastrados desde otro programa: encima un momento, la ventana
  // pasa delante; soltados en el botón, se abren con este programa.
  DropArea {
    id: suelta
    anchors.fill: parent
    keys: ["text/uri-list"]
    onEntered: function(d) {
      if (!d.hasUrls) { d.accepted = false; return }
      d.acceptProposedAction()
      if (tarea.abierta) espera.restart()
    }
    onExited: espera.stop()
    onDropped: function(d) {
      espera.stop()
      if (!d.hasUrls) return
      d.acceptProposedAction()
      barra.soltar_archivos(tarea.clave, d.urls)
    }
    Timer { id: espera; interval: 600; onTriggered: barra.archivo_encima(tarea.clave) }
  }

  Aviso { texto: tarea.abierta ? "" : tarea.titulo; fuente: raton }   // abierta: vista previa
  MouseArea {
    id: raton
    anchors.fill: parent
    hoverEnabled: true
    preventStealing: true
    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
    property bool movido: false
    property real inicio: 0
    function enLista(e) { var p = raton.mapToItem(tarea.lista.contentItem, e.x, e.y); return tarea.v ? p.y : p.x }
    onPressed: function(e) { movido = false; inicio = enLista(e); tarea.agarre = tarea.v ? e.y : e.x }
    onPositionChanged: function(e) {
      if (tarea.tema.dock && !tarea.arrastrando) tarea.lista.ratonX = enLista(e)
      if (!(pressedButtons & Qt.LeftButton)) return
      var x = enLista(e)
      if (!tarea.arrastrando) {
        if (Math.abs(x - inicio) < 10 || tarea.lista.count < 2) return
        tarea.ratonX = x
        movido = true
        tarea.arrastrando = true
        tarea.lista.ordenando = true; tarea.agarre = Math.min(tarea.agarre, tarea.paso - 6)
        barra.empezar_arrastre()
      }
      tarea.ratonX = x
      var destino = Math.floor((x - tarea.agarre + tarea.paso / 2) / (tarea.paso + tarea.lista.spacing))
      destino = Math.max(0, Math.min(tarea.lista.count - 1, destino))
      if (destino !== tarea.indice) tareas.mover(tarea.indice, destino)
    }
    function acabar() {
      if (!tarea.arrastrando) return
      tarea.arrastrando = false
      tarea.lista.ordenando = false
      barra.terminar_arrastre(tareas)
    }
    onReleased: acabar()
    onCanceled: acabar()
    onContainsMouseChanged: {
      if (!containsMouse && tarea.tema.dock) tarea.lista.ratonX = -1000
      if (!containsMouse) { barra.soltar(tarea.clave); return }
      var p = tarea.mapToGlobal(tarea.width / 2, tarea.height / 2)
      barra.apuntar(tarea.clave, p.x, p.y)
    }
    onWheel: function(e) {
      if (tarea.arrastrando) return
      var n = barra.rodar_tarea(tarea.clave, e.angleDelta.y > 0 ? -1 : 1, !!(e.modifiers & Qt.ShiftModifier))
      if (n >= 0) { nivel.valor = n; nivel.visible = true; nivelFin.restart() }
    }
    onClicked: function(e) {
      if (movido) return
      if (e.button === Qt.LeftButton && tarea.dualDock && barra.animar) animRebote.restart()
      if (e.button === Qt.RightButton) barra.menu_tarea(tarea.clave)
      else barra.pulsar_tarea(tarea.clave, e.button === Qt.MiddleButton)
    }
  }

  // El volumen del programa al usar la rueda encima (barra/audio.py).
  Rectangle {
    id: nivel
    property int valor: 0
    visible: false
    z: 5
    anchors.horizontalCenter: parent.horizontalCenter
    anchors.bottom: parent.bottom
    anchors.bottomMargin: 3
    width: Math.max(26, parent.width - 8); height: 14
    radius: tarea.tema.pixelado ? 0 : 4
    color: "#E6101010"
    Rectangle {
      x: 2; y: parent.height - 3
      width: Math.max(0, (parent.width - 4) * nivel.valor / 100); height: 2
      color: tarea.c.acento
    }
    Text {
      anchors.centerIn: parent
      anchors.verticalCenterOffset: -1
      text: nivel.valor + "%"
      color: "#FFFFFF"
      font.pixelSize: 9; font.variableAxes: ({ "opsz": 8 })
      font.family: tarea.tema.fuente
    }
    Timer { id: nivelFin; interval: 1200; onTriggered: nivel.visible = false }
  }
}

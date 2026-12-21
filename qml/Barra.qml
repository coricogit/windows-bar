import QtQuick
import BarraTemas

// La barra de una pantalla, en cualquiera de sus cuatro lados. Todo lo que
// cambia entre temas sale de `barra.tema`. En vertical, "izquierda" es arriba y
// "derecha" es abajo.
Item {
  id: root
  readonly property var t: barra.tema
  // En la gama pastel el fondo es claro: el dibujo del tema (pensado para fondo oscuro) se ve tenue.
  readonly property real tenueAdorno: (t.adorno === undefined ? 1 : t.adorno)
  readonly property var c: t.colores
  readonly property bool v: t.vertical
  readonly property bool islas: t.forma === "islas"
  readonly property real altoUtil: t.alto - 2 * (islas ? 0 : t.borde)
  readonly property real largo: v ? height : width

  // ---------- Módulos ----------
  function visibles(grupos) {
    var out = []
    for (var i = 0; i < grupos.length; i++) {
      var g = []
      for (var j = 0; j < grupos[i].length; j++) {
        var m = grupos[i][j]
        if (m === "widgets" && !barra.widgets) continue
        if (t.vertical && m === "titulo") continue
        if (!esPrimaria && m === "bandeja") continue
        g.push(m)
      }
      if (g.length) out.push(g)
    }
    return out
  }

  // Los iconos mandan: van en el centro exacto o al principio, y lo demás se
  // reparte lo que queda a sus lados (Zona esconde lo que no quepa).
  readonly property bool unica: t.unica
  readonly property real aire: 10 + t.aire
  readonly property real margen: t.relleno + (unica ? aire : 0)
  readonly property real sep: unica ? (separadas ? huecoIsla + 2 * aire : (t.separacionZonas || t.separacion)) : 12

  // ---------- Islas (Barra → Más → Islas) ----------
  // El dock en tres piezas sueltas, una por zona. Al acercar el ratón se juntan despacio, y la que
  // tocas sube un poco con su sombra.
  readonly property bool separadas: unica && !!t.islasDock
  // La ventana ocupa todo el borde de la pantalla: «cerca» es solo junto a las islas (con algo de margen,
  // más ancho una vez dentro, para que no tiemble cuando se juntan y el borde se mueve).
  readonly property real ratonL: cercaDock.hovered ? (v ? cercaDock.point.position.y : cercaDock.point.position.x) : -1e6
  property bool cerca: false
  onRatonLChanged: {
    var m = cerca ? 60 : 36
    cerca = ratonL >= inicio - aire - m && ratonL <= inicio + anchoIsla + aire + m
  }
  // La isla bajo el ratón (0, 1, 2) o -1.
  readonly property int islaSobre: {
    if (!separadas || !cerca) return -1
    var zs = [izquierda, centro, derecha]
    for (var i = 0; i < 3; i++) {
      var p = v ? zs[i].y : zs[i].x
      if (zs[i].mio > 0 && ratonL >= p - aire && ratonL <= p + zs[i].mio + aire) return i
    }
    return -1
  }
  property real huecoIsla: t.compactaDock ? (cerca ? 4 : 10) : (cerca ? 6 : 16)
  Behavior on huecoIsla { enabled: barra.animar; NumberAnimation { duration: 250; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0, 1, 1, 1] } }
  readonly property real radioIsla: Math.min(t.radio, t.alto / 2)
  // Hacia dónde sube una isla: lejos del borde de la pantalla.
  readonly property point alzado: t.lado === "arriba" ? Qt.point(0, 3) : t.lado === "izquierda" ? Qt.point(3, 0)
                                  : t.lado === "derecha" ? Qt.point(-3, 0) : Qt.point(0, -3)
  readonly property real total: largo - 2 * margen      // sitio para todo

  // En una isla va todo seguido y la isla entera se centra, aunque así los
  // iconos se desvíen un poco del centro exacto: hacerla simétrica dejaba un
  // hueco grande en el lado más corto.
  readonly property real seguido: izquierda.mio + (centro.mio > 0 ? sep + centro.mio : 0) + (derecha.mio > 0 ? sep + derecha.mio : 0)
  readonly property real anchoIsla: seguido
  readonly property real inicio: (largo - anchoIsla) / 2
  readonly property real pIzq: unica ? inicio : (v ? cuerpo.y : cuerpo.x) + t.relleno
  readonly property real pDer: !unica ? (v ? cuerpo.y + cuerpo.height : cuerpo.x + cuerpo.width) - derecha.mio - t.relleno
                               : inicio + anchoIsla - derecha.mio
  readonly property real pCen: {
    if (unica) return pIzq + izquierda.mio + (izquierda.mio > 0 ? sep : 0)
    if (t.centrado) return (largo - centro.mio) / 2
    var antes = pIzq + izquierda.mio + sep
    return Math.max(antes, Math.min((largo - centro.mio) / 2, pDer - centro.mio - sep))
  }

  // ---------- Vidrio de Windows (2.3, barra/cristal.py) ----------
  // Dónde va el vidrio de verdad: [x, y, ancho, alto, radio] de cada pieza, en la ventana. Escondida, nada.
  readonly property var cristal: {
    if (!t.cristal || escondida || fuera > 2) return []
    if (unica && !separadas) return [[isla.x, isla.y, isla.width, isla.height, isla.radius]]
    if (!separadas) return [[cuerpo.x, cuerpo.y, cuerpo.width, cuerpo.height, cuerpo.radius]]
    var r = [], zs = [izquierda, centro, derecha]
    for (var i = 0; i < 3; i++) {
      var zn = zs[i]
      if (zn.mio <= 0) continue
      var dx = alzado.x * zn.sube, dy = alzado.y * zn.sube
      r.push(v ? [cuerpo.x + dx, zn.y - aire + dy, cuerpo.width, zn.mio + 2 * aire, radioIsla]
               : [zn.x - aire + dx, cuerpo.y + dy, zn.mio + 2 * aire, cuerpo.height, radioIsla])
    }
    return r
  }
  onCristalChanged: barra.cristal_movido()

  // ---------- Escondida ----------
  // Todo se desliza hacia el borde; queda una rayita para saber dónde está.
  // Lo que sale de la ventana no se ve y, transparente, deja pasar los clics.
  readonly property bool escondida: typeof oculta !== "undefined" && oculta
  property real fuera: escondida ? (v ? width : height) : 0
  Behavior on fuera { enabled: barra.animar; NumberAnimation { duration: 190; easing.type: Easing.OutCubic } }
  Rectangle {
    id: raya
    opacity: root.escondida ? 0.75 : 0
    Behavior on opacity { NumberAnimation { duration: 190 } }
    visible: opacity > 0
    color: root.c.acento
    radius: 1.5
    width: root.v ? 3 : Math.min(240, root.width * 0.18)
    height: root.v ? Math.min(240, root.height * 0.18) : 3
    x: root.v ? (root.t.lado === "izquierda" ? 0 : root.width - width) : (root.width - width) / 2
    y: root.v ? (root.height - height) / 2 : (root.t.lado === "arriba" ? 0 : root.height - height)
  }

  Item {
  id: contenido
  anchors.fill: parent
  visible: root.fuera < (root.v ? root.width : root.height)
  transform: Translate {
    x: !root.v ? 0 : root.t.lado === "izquierda" ? -root.fuera : root.fuera
    y: root.v ? 0 : root.t.lado === "arriba" ? -root.fuera : root.fuera
  }
  HoverHandler { id: cercaDock; enabled: root.separadas }

  // Archivos (o un texto) arrastrados a un hueco de la barra: al estante, si está encendido (Funciones).
  // Debajo de todo: los botones de programa tienen su propia zona (abrir con ese programa).
  DropArea {
    anchors.fill: parent
    enabled: !!barra.estanteInfo.activo
    keys: ["text/uri-list", "text/plain"]
    onEntered: function(d) { d.acceptProposedAction(); barra.arrastre_archivos(true) }
    onExited: barra.arrastre_archivos(false)
    onDropped: function(d) {
      d.acceptProposedAction()
      barra.soltar_en_estante(d.hasUrls ? d.urls : [], d.hasText ? d.text : "")
    }
  }

  // ---------- Fondo ----------
  Rectangle {
    id: cuerpo
    x: root.v && root.t.lado === "derecha" ? root.width - width - root.t.margen : root.t.margen
    y: !root.v && root.t.lado === "abajo" ? root.height - height - root.t.margen : root.t.margen
    width: root.v ? root.t.alto : root.width - 2 * root.t.margen
    height: root.v ? root.height - 2 * root.t.margen : root.t.alto
    radius: root.t.radio
    clip: !root.islas      // la ciudad de Tokyo Night llega hasta el borde
    border.width: root.islas ? 0 : root.t.borde
    border.color: root.c.borde
    gradient: Gradient {
      // Con acrílico, el relleno lo pinta él (si no, el color saldría dos veces).
      GradientStop { position: 0; color: root.islas || root.t.acrilico ? "transparent" : root.c.fondo2
        Behavior on color { ColorAnimation { duration: 350 } } }
      GradientStop { position: 1; color: root.islas || root.t.acrilico ? "transparent" : root.c.fondo
        Behavior on color { ColorAnimation { duration: 350 } } }
    }
    // Translúcida: lo de detrás, muy difuminado (el relleno lo pinta el acrílico).
    Acrilico {
      visible: !!root.t.acrilico && !root.islas
      anchors { fill: parent; margins: root.t.borde }
      tinte: root.c.fondo
      fuerza: root.t.acrilicoFuerza || 0
      radios: { var r = Math.max(0, root.t.radio - root.t.borde); return [r, r, r, r] }
    }
    Loader {
      id: adorno
      anchors.fill: parent
      source: root.t.dentro ? "" : root.t.fondoUrl
      // Flotante: el paisaje no asoma por las esquinas redondeadas.
      onLoaded: {
        item.radio = Qt.binding(function() { return root.islas ? 0 : Math.max(0, root.t.radio - root.t.borde) })
        // La maqueta pone la hora en la esquina donde el paisaje dibuja el sol o la luna: sin astro (en los menús, sí).
        if (item.sinAstro !== undefined) item.sinAstro = Qt.binding(function() { return !!root.t.maqueta })
      }
      opacity: (status === Loader.Ready ? 1 : 0) * root.tenueAdorno
      Behavior on opacity { NumberAnimation { duration: 400 } }
    }
  }

  // Los huecos sin nada: clic derecho, menú; arrastrar, mover la barra de lado.
  MouseArea {
    anchors.fill: parent
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    property point inicio
    property bool lejos: false
    cursorShape: lejos ? Qt.SizeAllCursor : Qt.ArrowCursor
    onPressed: function(e) { inicio = Qt.point(e.x, e.y); lejos = false }
    onPositionChanged: function(e) {
      if (pressedButtons & Qt.LeftButton) lejos = Math.max(Math.abs(e.x - inicio.x), Math.abs(e.y - inicio.y)) > 80
    }
    onReleased: function(e) { if (lejos && e.button === Qt.LeftButton) barra.mover_al_raton(); lejos = false }
    onCanceled: lejos = false
    onClicked: function(e) { if (e.button === Qt.RightButton) barra.menu() }
  }

  // La sombra del dock, para despegarlo del fondo: unos aros que se apagan hacia fuera (solo fuera de él:
  // con el dock translúcido no lo oscurecen). En Píxel, una sombra dura de 3 px, a su estilo. Cabe en el margen (3 px).
  // Desde 2.1, más marcada y algo caída hacia abajo: el dock pesa, no flota como un velo.
  Item {
    visible: root.unica && !root.separadas && !!root.t.dock && !root.t.altoContraste
    x: isla.x; y: isla.y; width: isla.width; height: isla.height
    Repeater {
      model: root.t.pixelado ? [] : [[1, 0.32], [2, 0.17], [3, 0.08]]
      Rectangle {
        x: -modelData[0]; y: -modelData[0] + 1
        width: parent.width + 2 * modelData[0]; height: parent.height + 2 * modelData[0]
        radius: isla.radius + modelData[0]
        color: "transparent"
        border.width: 1.4
        border.color: Qt.rgba(0, 0, 0, modelData[1] * (root.t.clara ? 0.6 : 1))
      }
    }
    Rectangle { visible: root.t.pixelado; x: parent.width; y: 3; width: 3; height: parent.height; color: root.c.borde }
    Rectangle { visible: root.t.pixelado; x: 3; y: parent.height; width: parent.width; height: 3; color: root.c.borde }
  }

  Rectangle {          // el fondo de "una isla": el dock
    id: isla
    objectName: "islaDock"          // el buscador (barra/buscador.py) crece desde aquí
    // Con islas no se ve, pero sigue midiendo el dock entero (el buscador crece desde aquí).
    visible: root.unica && !root.separadas
    x: root.v ? cuerpo.x : root.inicio - root.aire
    y: root.v ? root.inicio - root.aire : cuerpo.y
    width: root.v ? cuerpo.width : root.anchoIsla + 2 * root.aire
    height: root.v ? root.anchoIsla + 2 * root.aire : cuerpo.height
    radius: Math.min(root.t.radio, root.t.alto / 2)
    color: root.t.acrilico ? "transparent" : root.c.isla      // con acrílico, lo pinta él
    border.width: root.t.borde
    border.color: root.c.borde
    Behavior on color { ColorAnimation { duration: 350 } }
    Acrilico {
      visible: !!root.t.acrilico && isla.visible
      anchors { fill: parent; margins: root.t.borde }
      tinte: root.c.isla
      fuerza: root.t.acrilicoFuerza || 0
      radios: [isla.radius, isla.radius, isla.radius, isla.radius]
    }

    // El filo de luz por dentro: arriba más claro y abajo algo más oscuro, como una pieza con
    // volumen. En Píxel y con alto contraste, no (tienen su estilo).
    Rectangle {
      visible: !root.t.pixelado && !root.t.altoContraste
      z: 2
      anchors { fill: parent; margins: root.t.borde }
      radius: Math.max(0, isla.radius - root.t.borde)
      color: "transparent"
      border.width: 1
      border.color: Qt.rgba(1, 1, 1, root.t.clara ? 0.35 : 0.07)
    }
    Rectangle {
      visible: !root.t.pixelado && !root.t.altoContraste
      z: 2
      x: isla.radius; width: isla.width - 2 * isla.radius
      y: root.t.borde; height: 1
      color: Qt.rgba(1, 1, 1, root.t.clara ? 0.6 : 0.13)
    }

    // Prisma (2.1.4): el filo de la isla ya no se tiñe con el color del programa activo: cambiaba el
    // borde de todo el dock a cada ventana. El color va solo en el programa (su raya y su halo).

    // El degradado, por dentro: en el mismo rectángulo deja huecos junto al borde.
    Rectangle {
      visible: root.t.fondoUrl !== "" && root.t.dentro
      anchors { fill: parent; margins: root.t.borde }
      radius: Math.max(0, parent.radius - root.t.borde)
      gradient: Gradient {
        GradientStop { position: 0; color: root.c.fondo2 }
        GradientStop { position: 1; color: root.c.fondo }
      }
    }
    // El paisaje del tema, dentro de la pieza.
    Loader {
      anchors { fill: parent; margins: root.t.borde }
      active: root.unica && root.t.dentro && root.t.fondoUrl !== ""
      source: active ? root.t.fondoUrl : ""
      opacity: root.tenueAdorno
      onLoaded: {
        item.radio = Qt.binding(function() { return Math.max(0, Math.min(root.t.radio, root.t.alto / 2) - root.t.borde) })
        item.desde = Qt.binding(function() { return 0 })
        item.total = Qt.binding(function() { return 0 })
        if (item.sinAstro !== undefined) item.sinAstro = Qt.binding(function() { return !!root.t.maqueta })
      }
    }
  }

  // Las islas: una pieza por zona con algo dentro. La caja de cada una no se mueve (es la que sabe si
  // el ratón está encima); lo que sube es su dibujo y su zona.
  Repeater {
    id: piezas
    model: root.separadas ? [izquierda, centro, derecha] : []
    Item {
      readonly property var zn: modelData
      readonly property bool alzada: zn.mio > 0 && root.islaSobre === index
      visible: zn.mio > 0
      x: root.v ? cuerpo.x : zn.x - root.aire
      y: root.v ? zn.y - root.aire : cuerpo.y
      width: root.v ? cuerpo.width : zn.mio + 2 * root.aire
      height: root.v ? zn.mio + 2 * root.aire : cuerpo.height
      PiezaDock {
        anchors.fill: parent
        t: root.t
        radio: root.radioIsla
        alzada: parent.alzada
        conAstro: index === 2 || (index === 1 && derecha.mio <= 0)
        transform: Translate { x: root.alzado.x * zn.sube; y: root.alzado.y * zn.sube }
      }
    }
  }

  Zona {
    id: izquierda
    tema: root.t
    // Islas: sube con su pieza cuando el ratón está encima.
    property real sube: root.islaSobre === 0 ? 1 : 0
    Behavior on sube { enabled: barra.animar; NumberAnimation { duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0, 1, 1, 1] } }
    transform: Translate { x: root.alzado.x * izquierda.sube; y: root.alzado.y * izquierda.sube }
    alto: root.altoUtil
    // Con las ventanas aquí, todas las que dejen sitio a lo imprescindible.
    limite: Math.max(80, root.total - derecha.esencial - otros - 2 * root.sep)
    // En una isla (dock...) no hay simetría: lo que dejen las ventanas y el otro lado.
    // Si ni así caben las ventanas, fuera todo lo prescindible (desborda: hay «+N»).
    hueco: root.unica && root.t.centrado ? (centro.desborda ? 0 : root.total - centro.mio - derecha.mio - 2 * root.sep)
           : root.t.centrado ? (root.total - centro.mio) / 2 - root.sep : 100000
    total: root.largo
    grupos: root.visibles(root.t.modulos.izquierda)
    x: root.v ? cuerpo.x + (cuerpo.width - width) / 2 : root.pIzq
    y: root.v ? root.pIzq : cuerpo.y + (cuerpo.height - height) / 2
  }
  Zona {
    id: derecha
    tema: root.t
    // Islas: sube con su pieza cuando el ratón está encima.
    property real sube: root.islaSobre === 2 ? 1 : 0
    Behavior on sube { enabled: barra.animar; NumberAnimation { duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0, 1, 1, 1] } }
    transform: Translate { x: root.alzado.x * derecha.sube; y: root.alzado.y * derecha.sube }
    lineaAntes: izquierda.mio > 0 || centro.mio > 0
    alto: root.altoUtil
    // En una isla, el final (bandeja, reloj) va antes que lo de arriba/izquierda: cuenta solo
    // lo imprescindible de ese lado, y así no se pisan.
    hueco: root.unica && root.t.centrado ? (centro.desborda ? 0 : root.total - centro.mio - izquierda.esencial - 2 * root.sep)
           : root.t.centrado ? (root.total - centro.mio) / 2 - root.sep : root.total - izquierda.mio - root.sep
    total: root.largo
    grupos: root.visibles(root.t.modulos.derecha)
    x: root.v ? cuerpo.x + (cuerpo.width - width) / 2 : root.pDer
    y: root.v ? root.pDer : cuerpo.y + (cuerpo.height - height) / 2
  }
  Zona {
    id: centro
    tema: root.t
    // Islas: sube con su pieza cuando el ratón está encima.
    property real sube: root.islaSobre === 1 ? 1 : 0
    Behavior on sube { enabled: barra.animar; NumberAnimation { duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0, 1, 1, 1] } }
    transform: Translate { x: root.alzado.x * centro.sube; y: root.alzado.y * centro.sube }
    lineaAntes: izquierda.mio > 0
    alto: root.altoUtil
    // Las ventanas pueden usar el sitio de todo lo que se esconde (tiempo, medidores...):
    // en una isla, todo menos lo imprescindible de los dos lados; con simetría, el doble del mayor.
    limite: Math.max(80, root.unica ? root.total - izquierda.esencial - derecha.esencial - 2 * root.sep - otros
                                    : root.total - 2 * (Math.max(izquierda.esencial, derecha.esencial) + root.sep) - otros)
    hueco: root.t.centrado ? 100000 : root.total - izquierda.mio - derecha.mio - 2 * root.sep
    total: root.largo
    grupos: root.visibles(root.t.modulos.centro)
    x: root.v ? cuerpo.x + (cuerpo.width - width) / 2 : root.pCen
    y: root.v ? root.pCen : cuerpo.y + (cuerpo.height - height) / 2
  }
  }
}

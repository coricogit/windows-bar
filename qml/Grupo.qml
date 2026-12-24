import QtQuick
import BarraTemas

// Uno o varios módulos juntos; en los temas de islas, con su propio fondo.
Rectangle {
  id: grupo
  property var modulos: []
  property var tema
  property real alto: 40
  property real limite: 600
  property real desde: 0             // dónde está y cuánto mide la barra, para el paisaje
  property real total: 0
  property bool linea: false         // «Separar zonas»: una raya fina antes del grupo
  property real hueco: 8             // lo que lo separa del anterior
  // Sin pieza propia con una isla para todo.
  readonly property bool isla: tema.forma === "islas" && !tema.unica
  // Cápsulas (2.0): fuera de las islas, los widgets, el sistema y la hora van cada grupo en su píldora;
  // en el dock también, para que se lean sobre el dibujo del tema. Inicio, el buscador y los programas no:
  // ya tienen su forma.
  readonly property bool capsula: !!tema.capsulas && !isla && (!tema.unica || !!tema.dock) && !vacio && !v
                                  && modulos.indexOf("tareas") < 0 && modulos.indexOf("inicio") < 0
                                  && modulos.indexOf("buscar") < 0 && modulos.indexOf("vista") < 0 && modulos.indexOf("isla") < 0
  readonly property real relleno: isla ? 12 : capsula ? 10 : 0
  readonly property int llenos: {        // columnas justas, como en Zona
    var n = piezas * 0
    for (var i = 0; i < rep.count; i++) { var m = rep.itemAt(i); if (m && m.width > 0) n++ }
    return n
  }
  // Sus ventanas no caben todas (Modulo.qml, tareasC: «+N»).
  readonly property bool desborda: {
    var n = piezas * 0
    for (var i = 0; i < rep.count; i++) { var m = rep.itemAt(i); if (m && m.item && m.item.sobran > 0) return true }
    return false
  }
  // Lo que ocupa todo menos las ventanas, para saber cuánto les queda.
  property int piezas: 0
  readonly property real otros: {
    var s = piezas * 0
    for (var i = 0; i < rep.count; i++) {
      var m = rep.itemAt(i)
      if (m && m.nombre !== "tareas") s += (v ? m.height : m.width) + fila.spacing
    }
    return vacio ? 0 : s + ((isla || capsula) && (s > 0 || conTareas) ? relleno : 0)
  }
  // Sobre un fondo claro, los colores oscuros del tema.
  readonly property bool clara: !!tema.clara
  readonly property var temaPieza: clara ? Object.assign({}, tema, { colores: Object.assign({}, tema.colores, tema.coloresClaros),
    // Con el logo de Windows de siempre no hay «logoClaros» (lista vacía): su azul, no un logo sin color.
    logo: tema.logoClaros && tema.logoClaros.length ? Object.assign({}, tema.logo, { colores: tema.logoClaros }) : tema.logo }) : tema

  readonly property bool v: tema.vertical
  // Al no caber se queda sin tamaño, pero sus piezas siguen midiendo lo suyo.
  property bool oculto: false
  readonly property bool conTareas: modulos.indexOf("tareas") >= 0
  readonly property bool vacio: modulos.length === 0
  readonly property real natural: vacio ? 0 : (v ? fila.height : fila.width) + relleno
  readonly property int rango: {        // lo de menos rango se esconde antes
    var orden = { titulo: 0, musica: 1, widgets: 2, sistema: 3, temas: 5 }, r = 0
    for (var i = 0; i < modulos.length; i++) r = Math.max(r, modulos[i] in orden ? orden[modulos[i]] : 99)
    return r
  }
  width: v ? alto : oculto ? 0 : natural
  height: v ? (oculto ? 0 : natural) : alto
  opacity: oculto || vacio ? 0 : 1
  enabled: opacity > 0
  radius: Math.min(tema.radio, alto / 2)
  color: isla && !tema.acrilico ? tema.colores.isla : "transparent"      // con acrílico, lo pinta él
  border.width: isla ? tema.borde : 0
  border.color: tema.colores.borde
  Behavior on color { ColorAnimation { duration: 350 } }

  // Translúcida: lo de detrás, muy difuminado (barra/vidrio.py, Acrilico).
  Acrilico {
    visible: !!grupo.tema.acrilico && grupo.isla && grupo.width > 0
    anchors { fill: parent; margins: grupo.border.width }
    tinte: grupo.tema.colores.isla
    fuerza: grupo.tema.acrilicoFuerza || 0
    radios: { var r = Math.max(0, grupo.radius - grupo.border.width); return [r, r, r, r] }
  }

  // La cápsula: un velo del color del texto, con un filo algo más claro arriba (luz que cae).
  Rectangle {
    id: capsulaFondo
    visible: grupo.capsula && grupo.width > 0
    readonly property color tinta: grupo.temaPieza.colores.texto
    anchors.centerIn: parent
    width: parent.width
    // En el dock, casi todo su alto: cabe la hora de dos líneas.
    height: grupo.tema.dock ? parent.height - 6 : Math.min(parent.height - (grupo.tema.compacto ? 4 : 8), grupo.tema.compacto ? 26 : 34)
    radius: grupo.tema.pixelado ? 0 : height / 2
    // En el dock, del color del dock y algo más clara: tapa el dibujo que tenga detrás.
    readonly property color base: grupo.temaPieza.colores.isla
    color: grupo.tema.dock ? Qt.tint(Qt.rgba(base.r, base.g, base.b, 0.96), Qt.rgba(tinta.r, tinta.g, tinta.b, 0.12))
                           : Qt.rgba(tinta.r, tinta.g, tinta.b, grupo.temaPieza.clara ? 0.06 : 0.075)
    // En el dock, sin borde: el relleno ya la separa (más limpio); fuera de él, un filo suave.
    border.width: grupo.tema.dock ? 0 : 1
    border.color: Qt.rgba(tinta.r, tinta.g, tinta.b, 0.07)
    Rectangle {
      visible: !grupo.tema.pixelado
      x: parent.radius; width: parent.width - 2 * parent.radius
      y: 1; height: 1
      color: Qt.rgba(1, 1, 1, grupo.temaPieza.clara ? 0.5 : 0.1)
    }
  }

  // El paisaje del tema, dentro de la pieza.
  Loader {
    anchors { fill: parent; margins: grupo.tema.borde }
    active: grupo.isla && grupo.tema.dentro && grupo.tema.fondoUrl !== "" && grupo.width > 20
    source: active ? grupo.tema.fondoUrl : ""
    opacity: (grupo.tema.adorno === undefined ? 1 : grupo.tema.adorno)
    onLoaded: {
      item.radio = Qt.binding(function() { return Math.max(0, grupo.radius - grupo.tema.borde) })
      item.desde = Qt.binding(function() { return grupo.desde })
      item.total = Qt.binding(function() { return grupo.total })
      // La maqueta pone la hora donde iría el sol o la luna.
      if (item.sinAstro !== undefined) item.sinAstro = Qt.binding(function() { return !!grupo.tema.maqueta })
    }
  }

  // En el dock no hay raya: las cápsulas ya separan los bloques, y una raya entre dos sobraba.
  Rectangle {          // con Prisma, un punto en vez de la raya
    // 2.2 (maqueta): en el dock, una raya fina entre los programas y lo de la derecha.
    visible: grupo.linea && (!grupo.tema.dock || !!grupo.tema.maqueta)
    readonly property bool punto: !!grupo.tema.prisma && !grupo.tema.dock && !grupo.tema.esSuperior      // en el dock, siempre la raya
    width: punto ? 4 : grupo.v ? grupo.alto * 0.5 : 1
    height: punto ? 4 : grupo.v ? 1 : grupo.tema.maqueta ? (grupo.tema.rayaMq || 26) : grupo.alto * 0.5
    radius: punto ? 2 : 0
    x: grupo.v ? (grupo.width - width) / 2 : grupo.tema.maqueta ? -(grupo.tema.separacionZonas || grupo.hueco) / 2 : -grupo.hueco / 2 - (punto ? 1.5 : 0)
    y: grupo.v ? -grupo.hueco / 2 - (punto ? 1.5 : 0) : (grupo.height - height) / 2
    color: grupo.tema.esSuperior && grupo.tema.linea ? grupo.tema.linea : grupo.tema.colores.texto
    opacity: grupo.tema.esSuperior && grupo.tema.linea ? 1 : punto ? 0.35 : grupo.tema.maqueta ? 0.12 : 0.2
  }

  // Clic derecho donde no hay botón: menú de temas.
  MouseArea { anchors.fill: parent; acceptedButtons: Qt.RightButton; onClicked: barra.menu() }

  Grid {
    id: fila
    anchors.centerIn: parent
    columns: grupo.v ? 1 : Math.max(1, grupo.llenos)
    spacing: 2 + grupo.tema.aire
    horizontalItemAlignment: Grid.AlignHCenter
    verticalItemAlignment: Grid.AlignVCenter
    Repeater {
      id: rep
      onItemAdded: grupo.piezas++
      onItemRemoved: grupo.piezas--
      model: grupo.modulos
      Modulo { nombre: modelData; tema: grupo.temaPieza; alto: grupo.alto; limite: grupo.limite }
    }
  }
}

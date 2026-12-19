import QtQuick

// El menú de ajustes (barra/menu.py): a la izquierda, el buscador y las categorías; a la
// derecha, la barra en grande (que prueba cada opción al pasar el ratón o el teclado, sobre tu
// fondo de escritorio) y las opciones de la categoría con imagen; al pie, lo rápido.
// Teclado: Tab y Mayús+Tab entre piezas, flechas dentro, Intro o Espacio para elegir,
// Esc para cerrar; Ctrl+Tab cambia de categoría, Ctrl+F (o escribir) busca, Ctrl+Z deshace.
FocusScope {
  id: raiz
  readonly property var d: menu.datos
  // Hasta que llegan los datos, unos colores de reserva (que no falte ninguno).
  readonly property var c: d.colores || ({ fondo: "#202020", tarjeta: "#2B2B2B", tarjetaEncima: "#383838", hueco: "#181818",
                                           acentoSuave: "#24384A", texto: "#FFFFFF", tenue: "#B0B0B0", acento: "#4CC2FF",
                                           sobreAcento: "#000000", foco: "#FFFFFF", linea: "#5A5A5A", fuente: "Segoe UI Variable",
                                           barra: "#202020" })
  readonly property real esc: d.escala || 1
  readonly property real m: Math.round(14 * esc)            // el margen de todo
  property int cat: 0
  property var nuevas: ({})             // miniaturas que llegan después: id -> url
  property string probando: ""
  property string focoId: ""            // la opción con el foco, para devolvérselo al rehacer el menú
  property bool restaurando: false
  width: Math.round(920 * esc)
  height: Math.min(d.maxAlto || 9999, Math.round(700 * esc))
  focus: true

  Accessible.role: Accessible.Dialog
  Accessible.name: "Ajustes de la barra"

  Connections {
    target: menu
    function onMiniaturaCambio(ident, url) { var n = Object.assign({}, raiz.nuevas); n[ident] = url; raiz.nuevas = n }
    function onDatosCambio() {
      raiz.cat = Math.min(raiz.cat, Math.max(0, (raiz.d.categorias || []).length - 1))
      raiz.restaurando = true
      Qt.callLater(function() { raiz.restaurando = false })
    }
    function onConfirmarPedido(ident, texto, boton) { confirma.abrir(ident, texto, boton) }
    function onIrPedido(ci) { raiz.elegirCategoria(ci) }
  }
  Keys.onEscapePressed: if (confirma.visible) confirma.cerrar(); else menu.cerrar()
  Keys.onPressed: function(e) {
    var ctrl = e.modifiers & Qt.ControlModifier
    if (e.key === Qt.Key_Tab && ctrl) {
      raiz.elegirCategoria((raiz.cat + ((e.modifiers & Qt.ShiftModifier) ? -1 : 1) + d.categorias.length) % d.categorias.length)
      e.accepted = true
    } else if (ctrl && e.key === Qt.Key_Z) {
      raiz.hacer(function() { menu.deshacer() }); e.accepted = true
    } else if (ctrl && e.key === Qt.Key_F) {
      campo.forceActiveFocus(Qt.ShortcutFocusReason); campo.selectAll(); e.accepted = true
    } else if (!ctrl && !(e.modifiers & Qt.AltModifier) && e.text.length === 1 && /\S/.test(e.text) && !confirma.visible) {
      // Escribir en cualquier sitio del menú busca.
      campo.forceActiveFocus(Qt.ShortcutFocusReason)
      campo.text += e.text
      campo.cursorPosition = campo.text.length
      e.accepted = true
    }
  }
  // Al elegir una opción el menú se rehace (con lo nuevo marcado) y la lista volvía arriba:
  // se guarda por dónde ibas y se vuelve ahí en cuanto la lista tiene otra vez su alto.
  property real yGuardada: 0
  property bool quieta: false
  function hacer(f) {
    yGuardada = lista.contentY
    quieta = true
    soltar.restart()
    f()
    volver()
  }
  function volver() {
    if (quieta) lista.contentY = Math.max(0, Math.min(yGuardada, lista.contentHeight - lista.height))
  }
  Timer { id: soltar; interval: 400; onTriggered: { raiz.volver(); raiz.quieta = false } }
  function elegirCategoria(i) {
    // Si la pestaña que se deja tiene el foco, pasa antes a la nueva (si no, Qt protesta).
    var antes = repCategorias.itemAt(cat)
    if (antes && antes.activeFocus && repCategorias.itemAt(i)) repCategorias.itemAt(i).forceActiveFocus(Qt.TabFocusReason)
    cat = i; lista.contentY = 0; menu.dejar(); menu.categoria(i); probando = ""
  }
  // Ir a una opción concreta (desde el buscador): su categoría, y el foco en ella.
  function irA(ci, ident) {
    if (ci !== cat) { cat = ci; lista.contentY = 0; menu.categoria(ci) }
    focoId = ident
    restaurando = true
    Qt.callLater(function() { raiz.restaurando = false })
  }

  // ---------- buscar ----------
  function sinAcentos(t) {
    var de = "áàäâéèëêíìïîóòöôúùüûñç", a = "aaaaeeeeiiiioooouuuunc", out = ""
    t = t.toLowerCase()
    for (var i = 0; i < t.length; i++) { var k = de.indexOf(t[i]); out += k >= 0 ? a[k] : t[i] }
    return out
  }
  readonly property var indice: {
    var out = [], cs = d.categorias || []
    for (var ci = 0; ci < cs.length; ci++)
      for (var si = 0; si < cs[ci].secciones.length; si++) {
        var s = cs[ci].secciones[si]
        for (var oi = 0; oi < s.opciones.length; oi++) {
          var o = s.opciones[oi]
          out.push({ ci: ci, id: o.id, texto: o.texto, donde: cs[ci].titulo + " › " + s.titulo,
                     claves: sinAcentos(o.texto + " " + s.titulo + " " + (s.ayuda || "")), titulo: sinAcentos(o.texto) })
        }
      }
    return out
  }
  readonly property var resultados: {
    var q = sinAcentos(campo.text.trim())
    if (q === "") return []
    var palabras = q.split(/\s+/), buenos = []
    for (var i = 0; i < indice.length; i++) {
      var x = indice[i], todas = true
      for (var j = 0; j < palabras.length; j++) if (x.claves.indexOf(palabras[j]) < 0) { todas = false; break }
      if (todas) buenos.push({ x: x, nota: x.titulo.indexOf(palabras[0]) === 0 ? 0 : x.titulo.indexOf(palabras[0]) > 0 ? 1 : 2 })
    }
    buenos.sort(function(a, b) { return a.nota - b.nota })
    return buenos.slice(0, 8).map(function(b) { return b.x })
  }
  property int elegidoBusqueda: 0
  onResultadosChanged: elegidoBusqueda = 0
  function abrirResultado(i) {
    var r = resultados[i]
    if (!r) return
    campo.text = ""
    irA(r.ci, r.id)
  }

  Rectangle {
    anchors.fill: parent
    radius: d.radio === 0 ? 0 : 16          // 2.2: redondeada como los menús de la barra
    color: raiz.c.fondo || "#202020"
    border.width: 1
    border.color: raiz.c.linea || "#3A3A3A"
  }

  // ---------- columna de la izquierda: buscar, categorías y lo rápido ----------
  Item {
    id: columnaIzq
    x: raiz.m; y: raiz.m
    width: Math.round(190 * esc)
    height: filaRapidos.y - raiz.m - y

    Rectangle {
      id: cajaBuscar
      width: parent.width; height: Math.round(40 * esc)
      radius: height / 2
      color: raiz.c.hueco
      border.width: campo.activeFocus ? 2 : 1
      border.color: campo.activeFocus ? raiz.c.acento : raiz.c.linea
      Text {
        x: Math.round(10 * esc); anchors.verticalCenter: parent.verticalCenter
        text: ""; font.family: "Segoe Fluent Icons"; font.pixelSize: Math.round(13 * esc); font.variableAxes: ({ "opsz": (Math.round(13 * esc)) >= 20 ? 36 : (Math.round(13 * esc)) > 12 ? 10.5 : 8 }); color: raiz.c.tenue
      }
      TextInput {
        id: campo
        x: Math.round(32 * esc); width: parent.width - x - Math.round(8 * esc)
        anchors.verticalCenter: parent.verticalCenter
        color: raiz.c.texto; selectionColor: raiz.c.acento; selectedTextColor: raiz.c.sobreAcento
        font.family: raiz.c.fuente || "Segoe UI Variable"; font.pixelSize: Math.round(13 * esc); font.variableAxes: ({ "opsz": (Math.round(13 * esc)) >= 20 ? 36 : (Math.round(13 * esc)) > 12 ? 10.5 : 8 })
        clip: true
        activeFocusOnTab: true
        Accessible.role: Accessible.EditableText
        Accessible.name: "Buscar un ajuste"
        Accessible.description: raiz.resultados.length + " resultados"
        Text {
          visible: campo.text === ""
          text: "Buscar un ajuste"; color: raiz.c.tenue
          font: campo.font
        }
        Keys.onDownPressed: raiz.elegidoBusqueda = Math.min(raiz.resultados.length - 1, raiz.elegidoBusqueda + 1)
        Keys.onUpPressed: raiz.elegidoBusqueda = Math.max(0, raiz.elegidoBusqueda - 1)
        Keys.onReturnPressed: raiz.abrirResultado(raiz.elegidoBusqueda)
        Keys.onEnterPressed: raiz.abrirResultado(raiz.elegidoBusqueda)
        Keys.onEscapePressed: function(e) {
          if (campo.text !== "") { campo.text = ""; e.accepted = true } else e.accepted = false
        }
      }
    }

    Rectangle {          // la categoría elegida: un tono suave que se desliza de una a otra, con la
                         // rayita del acento a la izquierda (2.3, como Configuración de Windows 11)
      readonly property Item hacia: repCategorias.count > 0 ? repCategorias.itemAt(Math.min(raiz.cat, repCategorias.count - 1)) : null
      visible: hacia !== null
      x: categorias.x; y: categorias.y + (hacia ? hacia.y : 0)
      width: categorias.width; height: hacia ? hacia.height : 0
      radius: Math.round(6 * raiz.esc)
      color: raiz.c.tarjetaEncima || raiz.c.tarjeta
      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.round(3 * raiz.esc); height: Math.round(16 * raiz.esc); radius: width / 2
        color: raiz.c.acento
      }
      Behavior on y { NumberAnimation { duration: 250; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0, 1, 1, 1] } }
    }
    Column {
      id: categorias
      y: cajaBuscar.height + Math.round(10 * esc)
      width: parent.width
      spacing: Math.round(3 * esc)
      Accessible.role: Accessible.PageTabList
      Repeater {
        id: repCategorias
        model: d.categorias || []
        AjustesPieza {
          forma: "categoria"
          width: categorias.width
          onFlecha: function(paso) {
            var n = (d.categorias || []).length
            var nueva = (raiz.cat + paso + n) % n
            repCategorias.itemAt(nueva).forceActiveFocus(Qt.TabFocusReason)   // primero el foco, luego la categoría
            raiz.elegirCategoria(nueva)
          }
          o: ({ texto: modelData.titulo, glifo: modelData.glifo, elegido: index === raiz.cat })
          c: raiz.c; esc: raiz.esc
          focus: index === raiz.cat
          onActivar: raiz.elegirCategoria(index)
        }
      }
    }

  }

  // ---------- lo rápido: una fila al pie, a todo lo ancho ----------
  Item {
    id: filaRapidos
    x: raiz.m
    width: raiz.width - 2 * raiz.m
    height: Math.round(64 * esc)
    y: raiz.height - raiz.m - height
    Rectangle { width: parent.width; height: 1; color: raiz.c.linea; opacity: 0.6 }
    Text {
      y: Math.round(10 * esc)
      text: "Rápido"; color: raiz.c.texto; font.bold: true
      font.family: raiz.c.fuente || "Segoe UI Variable"; font.pixelSize: Math.round(13 * esc); font.variableAxes: ({ "opsz": 10.5 })
      Accessible.role: Accessible.Heading; Accessible.name: "Rápido"
    }
    Row {
      id: rapidos
      x: Math.round(76 * esc)
      y: Math.round(18 * esc)
      width: parent.width - x
      spacing: Math.round(8 * esc)
      readonly property int n: Math.max(1, (d.rapidos || []).length)
      Repeater {
        model: d.rapidos || []
        AjustesPieza {
          forma: "interruptor"
          fondoPropio: true
          o: modelData
          width: Math.floor((rapidos.width - (rapidos.n - 1) * rapidos.spacing) / rapidos.n)
          height: Math.round(38 * esc)
          quiereFoco: raiz.restaurando && modelData.id === raiz.focoId
          onActiveFocusChanged: if (activeFocus) raiz.focoId = modelData.id
          c: raiz.c; esc: raiz.esc
          onActivar: raiz.hacer(function() { menu.pulsar(modelData.id) })
        }
      }
    }
  }

  // ---------- lado derecho ----------
  readonly property real xDer: columnaIzq.x + columnaIzq.width + raiz.m
  readonly property real anDer: raiz.width - xDer - raiz.m

  // ---------- vista previa, sobre tu fondo ----------
  Rectangle {
    id: previa
    x: raiz.xDer; y: raiz.m
    width: raiz.anDer; height: Math.round(118 * esc)
    radius: Math.round(16 * esc)
    clip: true
    gradient: Gradient { GradientStop { position: 0; color: "#2E4A66" } GradientStop { position: 0.6; color: "#5E4A72" } GradientStop { position: 1; color: "#8E5E6E" } }
    Accessible.role: Accessible.Graphic
    Accessible.name: raiz.probando !== "" ? "Vista previa probando " + raiz.probando : "Vista previa de la barra"
    Image {             // tu fondo de escritorio (la franja de abajo de la pantalla)
      anchors.fill: parent
      source: menu.fondo
      visible: menu.fondo !== ""
      fillMode: Image.PreserveAspectCrop
      verticalAlignment: Image.AlignBottom
      smooth: true
      cache: false
    }
    Rectangle {         // para que «Vista previa» se lea sobre cualquier fondo
      x: Math.round(8 * esc); y: Math.round(7 * esc)
      width: titulo.implicitWidth + Math.round(12 * esc); height: Math.round(20 * esc); radius: height / 2
      color: "#99000000"
      Text { id: titulo; anchors.centerIn: parent; text: "Vista previa"; color: "#FFFFFF"
             font.family: raiz.c.fuente || "Segoe UI Variable"; font.pixelSize: Math.round(11 * esc); font.variableAxes: ({ "opsz": (Math.round(11 * esc)) >= 20 ? 36 : (Math.round(11 * esc)) > 12 ? 10.5 : 8 }) }
    }
    Rectangle {          // deshacer, también aquí arriba (y con Ctrl+Z)
      id: deshacerArriba
      visible: menu.puedeDeshacer && raiz.probando === ""
      anchors { right: cerrar.left; top: parent.top; margins: Math.round(7 * esc) }
      width: textoDeshacerArriba.implicitWidth + Math.round(20 * esc); height: Math.round(24 * esc); radius: height / 2
      color: zDeshacer.containsMouse || activeFocus ? "#E0000000" : "#A0000000"
      border.width: activeFocus ? 2 : 0; border.color: "#FFFFFF"
      activeFocusOnTab: true
      Accessible.role: Accessible.Button
      Accessible.name: "Deshacer: " + menu.textoDeshacer
      Accessible.onPressAction: raiz.hacer(function() { menu.deshacer() })
      Keys.onReturnPressed: raiz.hacer(function() { menu.deshacer() })
      Keys.onSpacePressed: raiz.hacer(function() { menu.deshacer() })
      Text { id: textoDeshacerArriba; anchors.centerIn: parent; text: "↶  Deshacer"; color: "#FFFFFF"
             font.family: raiz.c.fuente || "Segoe UI Variable"; font.pixelSize: Math.round(11 * esc); font.variableAxes: ({ "opsz": (Math.round(11 * esc)) >= 20 ? 36 : (Math.round(11 * esc)) > 12 ? 10.5 : 8 }) }
      MouseArea { id: zDeshacer; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                  onClicked: raiz.hacer(function() { menu.deshacer() }) }
    }
    Rectangle {
      visible: raiz.probando !== ""
      anchors { right: cerrar.left; top: parent.top; margins: Math.round(7 * esc) }
      width: prueba.implicitWidth + Math.round(20 * esc); height: Math.round(22 * esc); radius: height / 2
      color: "#B0000000"
      Text { id: prueba; anchors.centerIn: parent; text: "Probando: " + raiz.probando; color: "#FFFFFF"
             font.family: raiz.c.fuente || "Segoe UI Variable"; font.pixelSize: Math.round(11 * esc); font.variableAxes: ({ "opsz": (Math.round(11 * esc)) >= 20 ? 36 : (Math.round(11 * esc)) > 12 ? 10.5 : 8 }) }
    }
    // La barra, lo más grande que quepa. Una barra larga (de lado a lado de la pantalla) entera saldría
    // diminuta: va partida en dos mitades, una encima de otra, cada una al doble de tamaño.
    Image {
      id: fotoPrevia
      visible: false
      source: menu.previa
      cache: false
    }
    Item {
      id: cajaPrevia
      readonly property real libreAn: previa.width - Math.round(20 * esc)
      readonly property real libreAl: previa.height - Math.round(40 * esc)
      readonly property real sw: Math.max(1, fotoPrevia.sourceSize.width)
      readonly property real sh: Math.max(1, fotoPrevia.sourceSize.height)
      readonly property real entera: Math.min(libreAl, sh * libreAn / sw, sh * 1.25)       // alto de la barra entera
      readonly property real gap: Math.round(8 * esc)
      readonly property bool partida: entera < Math.round(34 * esc) && 2 * Math.min(sh * 1.25, 2 * sh * libreAn / sw) + gap <= libreAl
      readonly property real altoFila: partida ? Math.min(sh * 1.25, 2 * sh * libreAn / sw) : entera
      readonly property real anchoFila: altoFila * sw / sh / (partida ? 2 : 1)
      anchors.horizontalCenter: parent.horizontalCenter
      anchors.bottom: parent.bottom; anchors.bottomMargin: Math.round(10 * esc)
      width: anchoFila
      height: partida ? 2 * altoFila + gap : altoFila
      Repeater {
        model: cajaPrevia.partida ? 2 : 1
        Item {
          y: index * (cajaPrevia.altoFila + cajaPrevia.gap)
          width: cajaPrevia.anchoFila; height: cajaPrevia.altoFila
          clip: true
          Image {
            x: -index * cajaPrevia.anchoFila
            width: cajaPrevia.anchoFila * (cajaPrevia.partida ? 2 : 1); height: cajaPrevia.altoFila
            source: menu.previa
            smooth: true; mipmap: true
            cache: false
          }
        }
      }
    }
    // Cerrar
    Rectangle {
      id: cerrar
      anchors { right: parent.right; top: parent.top; margins: Math.round(6 * esc) }
      width: Math.round(30 * esc); height: width; radius: Math.round(6 * esc)
      color: raton.containsMouse || activeFocus ? "#D0000000" : "#90000000"
      border.width: activeFocus ? 2 : 0; border.color: "#FFFFFF"
      activeFocusOnTab: true
      Accessible.role: Accessible.Button
      Accessible.name: "Cerrar ajustes"
      Accessible.onPressAction: menu.cerrar()
      Keys.onReturnPressed: menu.cerrar()
      Keys.onSpacePressed: menu.cerrar()
      Text { anchors.centerIn: parent; text: ""; font.family: "Segoe Fluent Icons"; font.pixelSize: Math.round(12 * esc); font.variableAxes: ({ "opsz": (Math.round(12 * esc)) >= 20 ? 36 : (Math.round(12 * esc)) > 12 ? 10.5 : 8 }); color: "#FFFFFF" }
      MouseArea { id: raton; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: menu.cerrar() }
    }
  }

  // ---------- saltos a cada sección (en las categorías largas que los piden) ----------
  readonly property var seccionesAhora: (d.categorias && d.categorias[raiz.cat]) ? d.categorias[raiz.cat].secciones : []
  readonly property var saltos: {
    var out = []
    for (var i = 0; i < seccionesAhora.length; i++) if (seccionesAhora[i].salto) out.push({ texto: seccionesAhora[i].salto, i: i })
    return out
  }
  Flow {
    id: filaSaltos
    x: raiz.xDer; y: previa.y + previa.height + Math.round(10 * esc)
    width: raiz.anDer
    spacing: Math.round(6 * esc)
    visible: raiz.saltos.length > 0
    height: visible ? implicitHeight : 0
    Repeater {
      model: raiz.saltos
      AjustesPieza {
        forma: "opcion"
        o: ({ texto: modelData.texto, elegido: false })
        c: raiz.c; esc: raiz.esc
        height: Math.round(28 * esc)
        Accessible.role: Accessible.Link
        Accessible.name: "Ir a " + modelData.texto
        onActivar: {
          var it = repSecciones.itemAt(modelData.i)
          if (it) lista.contentY = Math.max(0, Math.min(lista.contentHeight - lista.height, it.y))
        }
      }
    }
  }

  // ---------- opciones de la categoría ----------
  Flickable {
    id: lista
    x: raiz.xDer
    y: (filaSaltos.visible ? filaSaltos.y + filaSaltos.height : previa.y + previa.height) + Math.round(12 * esc)
    width: raiz.anDer - Math.round(10 * esc)          // a la derecha, la barra de desplazamiento
    height: filaRapidos.y - y - Math.round(8 * esc)
    contentHeight: columna.height
    onContentHeightChanged: raiz.volver()
    onContentYChanged: if (raiz.quieta && Math.abs(contentY - raiz.yGuardada) > 1) Qt.callLater(raiz.volver)
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    // Que la pieza con el foco se vea siempre (WCAG 2.4.7).
    function mostrar(it) {
      var p = it.mapToItem(columna, 0, 0)
      if (p.y < contentY) contentY = Math.max(0, p.y - 8)
      else if (p.y + it.height > contentY + height) contentY = Math.min(contentHeight - height, p.y + it.height - height + 8)
    }
    Column {
      id: columna
      width: lista.width
      spacing: Math.round(18 * esc)
      Repeater {
        id: repSecciones
        model: raiz.seccionesAhora
        Column {
          id: sec
          readonly property var s: modelData
          width: columna.width
          spacing: Math.round(6 * esc)
          Text {
            text: sec.s.titulo
            color: raiz.c.texto || "#FFFFFF"
            font.family: raiz.c.fuente || "Segoe UI Variable"; font.pixelSize: Math.round(14 * esc); font.variableAxes: ({ "opsz": (Math.round(14 * esc)) >= 20 ? 36 : (Math.round(14 * esc)) > 12 ? 10.5 : 8 }); font.bold: true
            Accessible.role: Accessible.Heading
            Accessible.name: text
          }
          Text {
            visible: !!sec.s.ayuda
            width: parent.width
            wrapMode: Text.WordWrap
            text: sec.s.ayuda || ""
            color: raiz.c.tenue || "#A0A0A0"
            font.family: raiz.c.fuente || "Segoe UI Variable"; font.pixelSize: Math.round(12 * esc); font.variableAxes: ({ "opsz": (Math.round(12 * esc)) >= 20 ? 36 : (Math.round(12 * esc)) > 12 ? 10.5 : 8 })
          }
          // Cada sección, en su tarjeta; los interruptores, una fila cada uno (como Configuración de Windows).
          Rectangle {
            id: tarjeta
            readonly property bool filas: sec.s.tipo === "interruptores"
            readonly property real pad: Math.round((filas ? 4 : 12) * esc)
            width: parent.width
            height: cont.height + 2 * pad
            radius: Math.round(16 * esc)
            color: raiz.c.tarjeta
          Flow {
            id: cont
            x: tarjeta.pad; y: tarjeta.pad
            width: parent.width - 2 * tarjeta.pad
            spacing: tarjeta.filas ? 0 : Math.round(8 * esc)
            Repeater {
              model: sec.s.opciones
              AjustesPieza {
                o: modelData
                forma: ({ imagenes: "baldosa", posicion: "baldosa", interruptores: "interruptor", botones: "boton" })[sec.s.tipo] || "opcion"
                width: tarjeta.filas ? cont.width : implicitWidth
                raya: tarjeta.filas && index > 0
                seccion: sec.s.titulo
                c: raiz.c; esc: raiz.esc
                columnas: sec.s.columnas || 4
                ancho: cont.width
                imagen: raiz.nuevas[modelData.id] || modelData.imagen || ""
                onActivar: raiz.hacer(function() { menu.pulsar(modelData.id) })
                onProbar: { raiz.probando = modelData.texto; menu.probar(modelData.id) }
                onDejar: { raiz.probando = ""; menu.dejar() }
                quiereFoco: raiz.restaurando && modelData.id === raiz.focoId
                onActiveFocusChanged: if (activeFocus) { if (!raiz.quieta) lista.mostrar(this); raiz.focoId = modelData.id }
              }
            }
          }
          }
        }
      }
      Item { width: 1; height: Math.round(10 * esc) }      // que lo último no quede pegado al borde
    }
  }
  // La barra de desplazamiento: se ve que hay más, y se puede arrastrar.
  Item {
    id: pista
    visible: lista.contentHeight > lista.height + 1
    x: lista.x + lista.width + Math.round(4 * esc); y: lista.y
    width: Math.round(6 * esc); height: lista.height
    Rectangle { anchors.fill: parent; radius: width / 2; color: raiz.c.hueco }
    Rectangle {
      width: parent.width; radius: width / 2
      color: arrastre.pressed || arrastre.containsMouse ? raiz.c.texto : raiz.c.tenue
      height: Math.max(Math.round(24 * esc), lista.visibleArea.heightRatio * parent.height)
      y: lista.visibleArea.yPosition * (parent.height - height) / Math.max(0.0001, 1 - lista.visibleArea.heightRatio)
    }
    MouseArea {
      id: arrastre
      anchors.fill: parent
      anchors.margins: -4
      hoverEnabled: true
      function ir(y) {
        var f = Math.max(0, Math.min(1, y / pista.height))
        lista.contentY = f * (lista.contentHeight - lista.height)
      }
      onPressed: function(e) { ir(e.y) }
      onPositionChanged: function(e) { if (pressed) ir(e.y) }
    }
  }

  // ---------- lo que encuentra el buscador ----------
  Rectangle {
    id: hallados
    visible: campo.activeFocus && campo.text.trim() !== ""
    x: columnaIzq.x; y: columnaIzq.y + cajaBuscar.height + Math.round(4 * esc)
    width: Math.round(380 * esc)
    height: filas.height + Math.round(12 * esc)
    radius: Math.round(16 * esc)
    color: raiz.c.tarjeta
    border.width: 1; border.color: raiz.c.linea
    z: 20
    Accessible.role: Accessible.List
    Accessible.name: "Resultados de la búsqueda"
    Column {
      id: filas
      x: Math.round(6 * esc); y: Math.round(6 * esc)
      width: parent.width - 2 * x
      spacing: Math.round(2 * esc)
      Text {
        visible: raiz.resultados.length === 0
        width: parent.width
        padding: Math.round(8 * esc)
        wrapMode: Text.WordWrap
        text: "Nada con «" + campo.text.trim() + "». Prueba con otra palabra: reloj, opacidad, iconos…"
        color: raiz.c.tenue; font.family: raiz.c.fuente || "Segoe UI Variable"; font.pixelSize: Math.round(12 * esc); font.variableAxes: ({ "opsz": (Math.round(12 * esc)) >= 20 ? 36 : (Math.round(12 * esc)) > 12 ? 10.5 : 8 })
      }
      Repeater {
        model: raiz.resultados
        Rectangle {
          width: filas.width; height: Math.round(34 * esc); radius: Math.round(5 * esc)
          color: index === raiz.elegidoBusqueda ? raiz.c.tarjetaEncima : "transparent"
          border.width: index === raiz.elegidoBusqueda ? 1 : 0; border.color: raiz.c.acento
          Accessible.role: Accessible.ListItem
          Accessible.name: modelData.texto + ", en " + modelData.donde
          Text {
            x: Math.round(10 * esc); anchors.verticalCenter: parent.verticalCenter
            width: parent.width * 0.5
            elide: Text.ElideRight
            text: modelData.texto; color: raiz.c.texto
            font.family: raiz.c.fuente || "Segoe UI Variable"; font.pixelSize: Math.round(13 * esc); font.variableAxes: ({ "opsz": (Math.round(13 * esc)) >= 20 ? 36 : (Math.round(13 * esc)) > 12 ? 10.5 : 8 })
          }
          Text {
            anchors { right: parent.right; rightMargin: Math.round(10 * esc); verticalCenter: parent.verticalCenter }
            width: parent.width * 0.45
            horizontalAlignment: Text.AlignRight
            elide: Text.ElideLeft
            text: modelData.donde; color: raiz.c.tenue
            font.family: raiz.c.fuente || "Segoe UI Variable"; font.pixelSize: Math.round(11 * esc); font.variableAxes: ({ "opsz": (Math.round(11 * esc)) >= 20 ? 36 : (Math.round(11 * esc)) > 12 ? 10.5 : 8 })
          }
          MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onEntered: raiz.elegidoBusqueda = index
            onClicked: raiz.abrirResultado(index)
          }
        }
      }
    }
  }

  // ---------- deshacer ----------
  Rectangle {
    id: avisoDeshacer
    visible: menu.puedeDeshacer
    anchors.horizontalCenter: lista.horizontalCenter
    anchors.bottom: filaRapidos.top; anchors.bottomMargin: Math.round(14 * esc)
    width: filaDeshacer.width + Math.round(28 * esc); height: Math.round(40 * esc)
    radius: Math.round(16 * esc)
    color: raiz.c.texto
    z: 15
    Accessible.role: Accessible.AlertMessage
    Accessible.name: menu.textoDeshacer + ". Deshacer con Control más Z"
    Row {
      id: filaDeshacer
      anchors.centerIn: parent
      spacing: Math.round(14 * esc)
      Text {
        anchors.verticalCenter: parent.verticalCenter
        text: menu.textoDeshacer; color: raiz.c.fondo
        font.family: raiz.c.fuente || "Segoe UI Variable"; font.pixelSize: Math.round(13 * esc); font.variableAxes: ({ "opsz": (Math.round(13 * esc)) >= 20 ? 36 : (Math.round(13 * esc)) > 12 ? 10.5 : 8 })
        elide: Text.ElideRight
        width: Math.min(implicitWidth, Math.round(340 * esc))
      }
      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: deshacerTexto.implicitWidth + Math.round(18 * esc); height: Math.round(28 * esc); radius: Math.round(5 * esc)
        color: botonDeshacer.containsMouse || activeFocus ? raiz.c.acento : "transparent"
        border.width: 1; border.color: raiz.c.fondo
        activeFocusOnTab: true
        Accessible.role: Accessible.Button
        Accessible.name: "Deshacer"
        Accessible.onPressAction: raiz.hacer(function() { menu.deshacer() })
        Keys.onReturnPressed: raiz.hacer(function() { menu.deshacer() })
        Keys.onSpacePressed: raiz.hacer(function() { menu.deshacer() })
        Text { id: deshacerTexto; anchors.centerIn: parent; text: "Deshacer"; font.bold: true
               color: botonDeshacer.containsMouse || parent.activeFocus ? raiz.c.sobreAcento : raiz.c.fondo
               font.family: raiz.c.fuente || "Segoe UI Variable"; font.pixelSize: Math.round(13 * esc); font.variableAxes: ({ "opsz": (Math.round(13 * esc)) >= 20 ? 36 : (Math.round(13 * esc)) > 12 ? 10.5 : 8 }) }
        MouseArea { id: botonDeshacer; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.hacer(function() { menu.deshacer() }) }
      }
      Text {
        anchors.verticalCenter: parent.verticalCenter
        text: "Ctrl+Z"; color: raiz.c.fondo; opacity: 0.7
        font.family: raiz.c.fuente || "Segoe UI Variable"; font.pixelSize: Math.round(11 * esc); font.variableAxes: ({ "opsz": (Math.round(11 * esc)) >= 20 ? 36 : (Math.round(11 * esc)) > 12 ? 10.5 : 8 })
      }
    }
  }

  // ---------- confirmar lo que no tiene vista previa ----------
  Rectangle {
    id: confirma
    property string ident: ""
    property string texto: ""
    property string boton: ""
    property Item antes: null
    function abrir(i, t, b) {
      ident = i; texto = t; boton = b
      antes = raiz.Window.activeFocusItem
      visible = true
      si.forceActiveFocus(Qt.OtherFocusReason)
    }
    function cerrar() {
      visible = false
      if (antes) antes.forceActiveFocus(Qt.OtherFocusReason)
    }
    visible: false
    anchors.fill: parent
    radius: d.radio === undefined ? 8 : d.radio
    color: "#99000000"
    z: 30
    MouseArea { anchors.fill: parent; onClicked: confirma.cerrar() }      // fuera del cuadro: cancelar
    Rectangle {
      anchors.centerIn: parent
      width: Math.round(420 * esc); height: cuerpo.height + Math.round(32 * esc)
      radius: Math.round(16 * esc)
      color: raiz.c.tarjeta
      border.width: 1; border.color: raiz.c.linea
      Accessible.role: Accessible.AlertMessage
      Accessible.name: confirma.texto
      MouseArea { anchors.fill: parent }                                   // dentro: nada
      Column {
        id: cuerpo
        x: Math.round(16 * esc); y: Math.round(16 * esc)
        width: parent.width - 2 * x
        spacing: Math.round(14 * esc)
        Text {
          width: parent.width
          wrapMode: Text.WordWrap
          text: confirma.texto; color: raiz.c.texto
          font.family: raiz.c.fuente || "Segoe UI Variable"; font.pixelSize: Math.round(13 * esc); font.variableAxes: ({ "opsz": (Math.round(13 * esc)) >= 20 ? 36 : (Math.round(13 * esc)) > 12 ? 10.5 : 8 })
        }
        Row {
          spacing: Math.round(8 * esc)
          AjustesPieza {
            id: si
            forma: "boton"; destacado: true
            o: ({ texto: confirma.boton })
            c: raiz.c; esc: raiz.esc
            onActivar: { var i = confirma.ident; confirma.cerrar(); raiz.hacer(function() { menu.confirmar(i) }) }
          }
          AjustesPieza {
            forma: "boton"
            o: ({ texto: "Cancelar" })
            c: raiz.c; esc: raiz.esc
            onActivar: confirma.cerrar()
          }
        }
      }
    }
  }
}

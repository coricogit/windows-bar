import QtQuick

// El menú de ajustes (barra/menu.py), 2.3: como Configuración de Windows 11. A la izquierda, el logo, el
// buscador y las categorías; a la derecha, el título y cada ajuste en su tarjeta: su icono, qué es, una
// frase de qué hace y, a la derecha, su interruptor, su lista o sus botones. El tema, en su rejilla.
// Teclado: Tab y Mayús+Tab entre piezas, Intro o Espacio para cambiar o abrir una lista, flechas en las
// listas, Esc para cerrar; Ctrl+Tab cambia de categoría, Ctrl+F (o escribir) busca, Ctrl+Z deshace.
FocusScope {
  id: raiz
  readonly property var d: menu.datos
  // Hasta que llegan los datos, unos colores de reserva (que no falte ninguno).
  readonly property var c: d.colores || ({ fondo: "#202020", tarjeta: "#2B2B2B", tarjetaEncima: "#383838", hueco: "#181818",
                                           acentoSuave: "#24384A", texto: "#FFFFFF", tenue: "#B0B0B0", acento: "#4CC2FF",
                                           sobreAcento: "#000000", foco: "#FFFFFF", linea: "#5A5A5A", fuente: "Segoe UI Variable",
                                           barra: "#202020" })
  readonly property real esc: d.escala || 1
  function px(n) { return Math.round(n * esc) }
  function opsz(n) { return n >= 20 ? 36 : n > 12 ? 10.5 : 8 }
  readonly property string letra: c.fuente || "Segoe UI Variable"
  readonly property real m: px(14)
  property int cat: 0
  property var nuevas: ({})             // miniaturas que llegan después: id -> url
  property string probando: ""
  property string focoId: ""            // la opción con el foco, para devolvérselo al rehacer el menú
  property bool restaurando: false
  // El aro del foco, solo al moverse con el teclado (como Windows 11): con el ratón no hace falta.
  property bool teclado: false
  readonly property Item focoAhora: Window.activeFocusItem
  onFocoAhoraChanged: if (focoAhora) {
    var r = focoAhora.focusReason
    if (r === Qt.TabFocusReason || r === Qt.BacktabFocusReason || r === Qt.ShortcutFocusReason) teclado = true
    else if (r === Qt.MouseFocusReason) teclado = false
  }
  width: px(880)
  height: Math.min(d.maxAlto || 9999, px(640))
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
  Keys.onEscapePressed: if (confirma.visible) confirma.cerrar(); else if (desplegable.visible) desplegable.cerrar(); else menu.cerrar()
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
    var antes = repCategorias.itemAt(cat)
    if (antes && antes.activeFocus && repCategorias.itemAt(i)) repCategorias.itemAt(i).forceActiveFocus(Qt.TabFocusReason)
    cat = i; lista.contentY = 0; menu.dejar(); menu.categoria(i); probando = ""
    desplegable.cerrar()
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

  // ---------- fondo ----------
  Rectangle {
    anchors.fill: parent
    radius: d.radio === 0 ? 0 : px(8)
    color: raiz.c.fondo || "#202020"
    border.width: 1
    border.color: raiz.c.linea || "#3A3A3A"
  }

  component Texto: Text {
    color: raiz.c.texto || "#FFFFFF"
    font.family: raiz.letra
    property real tam: raiz.px(13)
    font.pixelSize: tam; font.variableAxes: ({ "opsz": raiz.opsz(tam) })
    textFormat: Text.PlainText
    elide: Text.ElideRight
  }
  component Glifo: Text {
    font.family: "Segoe Fluent Icons"
    property real tam: raiz.px(16)
    font.pixelSize: tam; font.variableAxes: ({ "opsz": raiz.opsz(tam) })
    color: raiz.c.texto || "#FFFFFF"
  }

  // ---------- columna de la izquierda: el logo, buscar y las categorías ----------
  Rectangle {
    id: lateral
    x: 1; y: 1
    width: px(232); height: parent.height - 2
    color: Qt.rgba(0, 0, 0, 0.14)
    topLeftRadius: d.radio === 0 ? 0 : px(8) - 1; bottomLeftRadius: topLeftRadius
  }
  Item {
    id: columnaIzq
    x: px(12); y: px(16)
    width: lateral.width - px(24)
    height: parent.height - y - px(12)

    Row {                 // el logo y el nombre
      id: logo
      x: px(8); height: px(30)
      spacing: px(10)
      Grid {
        anchors.verticalCenter: parent.verticalCenter
        columns: 2; spacing: raiz.px(1)
        Repeater { model: 4; Rectangle { width: raiz.px(8); height: width; radius: 1; color: index === 3 ? "#1689D9" : "#1A9FEC" } }
      }
      Texto { anchors.verticalCenter: parent.verticalCenter; text: "Windows Bar"; font.bold: true; tam: raiz.px(14) }
    }

    Rectangle {
      id: cajaBuscar
      y: logo.height + px(12)
      width: parent.width; height: px(34)
      radius: height / 2
      color: campo.activeFocus ? raiz.c.hueco : Qt.rgba(1, 1, 1, 0.05)
      border.width: 1
      border.color: Qt.rgba(1, 1, 1, 0.08)
      clip: true
      Rectangle {          // la raya del acento abajo, como los campos de Windows 11
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: parent.radius * 0.6; rightMargin: parent.radius * 0.6 }
        height: campo.activeFocus ? 2 : 1
        color: campo.activeFocus ? raiz.c.acento : Qt.rgba(1, 1, 1, 0.25)
      }
      Glifo { x: raiz.px(12); anchors.verticalCenter: parent.verticalCenter; text: "\uE721"; tam: raiz.px(12); color: raiz.c.tenue }
      TextInput {
        id: campo
        x: raiz.px(34); width: parent.width - x - raiz.px(10)
        anchors.verticalCenter: parent.verticalCenter
        color: raiz.c.texto; selectionColor: raiz.c.acento; selectedTextColor: raiz.c.sobreAcento
        font.family: raiz.letra; font.pixelSize: raiz.px(13); font.variableAxes: ({ "opsz": 10.5 })
        clip: true
        activeFocusOnTab: true
        Accessible.role: Accessible.EditableText
        Accessible.name: "Buscar un ajuste"
        Accessible.description: raiz.resultados.length + " resultados"
        Text { visible: campo.text === ""; text: "Buscar un ajuste"; color: raiz.c.tenue; font: campo.font }
        Keys.onDownPressed: raiz.elegidoBusqueda = Math.min(raiz.resultados.length - 1, raiz.elegidoBusqueda + 1)
        Keys.onUpPressed: raiz.elegidoBusqueda = Math.max(0, raiz.elegidoBusqueda - 1)
        Keys.onReturnPressed: raiz.abrirResultado(raiz.elegidoBusqueda)
        Keys.onEnterPressed: raiz.abrirResultado(raiz.elegidoBusqueda)
        Keys.onEscapePressed: function(e) {
          if (campo.text !== "") { campo.text = ""; e.accepted = true } else e.accepted = false
        }
      }
    }

    Rectangle {          // la categoría elegida: un tono suave que se desliza, con la rayita del acento
      readonly property Item hacia: repCategorias.count > 0 ? repCategorias.itemAt(Math.min(raiz.cat, repCategorias.count - 1)) : null
      visible: hacia !== null
      x: categorias.x; y: categorias.y + (hacia ? hacia.y : 0)
      width: categorias.width; height: hacia ? hacia.height : 0
      radius: raiz.px(6)
      color: raiz.c.tarjetaEncima || raiz.c.tarjeta
      Behavior on y { NumberAnimation { duration: 250; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0, 1, 1, 1] } }
      Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: raiz.px(3); height: raiz.px(16); radius: width / 2
        color: raiz.c.acento
      }
    }
    Column {
      id: categorias
      y: cajaBuscar.y + cajaBuscar.height + px(14)
      width: parent.width
      spacing: px(2)
      Accessible.role: Accessible.PageTabList
      Repeater {
        id: repCategorias
        model: d.categorias || []
        AjustesPieza {
          forma: "categoria"
          verFoco: raiz.teclado
          width: categorias.width
          height: raiz.px(38)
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

  // ---------- lado derecho ----------
  readonly property real xDer: lateral.x + lateral.width + px(28)
  readonly property real anDer: raiz.width - xDer - px(20)
  readonly property var categoriaAhora: (d.categorias && d.categorias[raiz.cat]) ? d.categorias[raiz.cat] : ({ titulo: "", secciones: [] })
  readonly property var seccionesAhora: categoriaAhora.secciones

  Texto {
    id: tituloCat
    x: raiz.xDer; y: px(22)
    text: raiz.categoriaAhora.titulo
    tam: px(28); font.bold: true
    Accessible.role: Accessible.Heading
  }
  Rectangle {          // cerrar
    id: cerrar
    anchors { right: parent.right; top: parent.top; margins: raiz.px(10) }
    width: raiz.px(40); height: raiz.px(32); radius: raiz.px(4)
    color: zCerrar.containsMouse || (activeFocus && raiz.teclado) ? "#C42B1C" : "transparent"
    border.width: activeFocus && raiz.teclado ? 2 : 0; border.color: raiz.c.foco
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: "Cerrar ajustes"
    Accessible.onPressAction: menu.cerrar()
    Keys.onReturnPressed: menu.cerrar()
    Keys.onSpacePressed: menu.cerrar()
    Glifo { anchors.centerIn: parent; text: "\uE8BB"; tam: raiz.px(11); color: zCerrar.containsMouse || parent.activeFocus ? "#FFFFFF" : raiz.c.texto }
    MouseArea { id: zCerrar; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: menu.cerrar() }
  }

  // Un ajuste en su tarjeta (como Configuración de Windows 11).
  component Tarjeta: Rectangle {
    id: tj
    property var s: ({})
    property var o: null                 // con una opción: un interruptor
    readonly property string tipo: o ? "interruptor" : s.tipo === "botones" ? "botones" : s.tipo === "imagenes" ? "imagenes" : "lista"
    readonly property string glifo: (o && o.glifo) || s.glifo || ""
    readonly property string titulo: o ? (o.texto || "") : (s.titulo || "")
    readonly property string detalle: o ? (o.detalle || "") : (s.ayuda || "")
    readonly property var opciones: s.opciones || []
    readonly property var elegida: { for (var i = 0; i < opciones.length; i++) if (opciones[i].elegido) return opciones[i]; return null }
    readonly property bool marcado: !!o && !!o.marcado
    readonly property bool mio: { if (o) return o.id === raiz.focoId; for (var i = 0; i < opciones.length; i++) if (opciones[i].id === raiz.focoId) return true; return false }
    readonly property bool pulsable: tipo === "interruptor" || tipo === "lista"
    property alias combo: combo
    width: parent ? parent.width : 400
    height: Math.max(raiz.px(68), textos.height + raiz.px(26)) + (tipo === "imagenes" ? rejilla.height + raiz.px(16) : 0)
    radius: raiz.px(6)
    color: pulsable && zt.containsMouse ? raiz.c.tarjetaEncima : raiz.c.tarjeta
    Behavior on color { ColorAnimation { duration: 120 } }
    readonly property bool anillo: activeFocus && raiz.teclado
    border.width: anillo ? 2 : 1
    border.color: anillo ? raiz.c.foco : Qt.rgba(0, 0, 0, 0.18)
    activeFocusOnTab: pulsable
    Accessible.role: tipo === "interruptor" ? Accessible.CheckBox : tipo === "lista" ? Accessible.ComboBox : Accessible.Grouping
    Accessible.name: titulo + (detalle ? ". " + detalle : "") + (tipo === "lista" && elegida ? ": " + elegida.texto : "")
    Accessible.checkable: tipo === "interruptor"
    Accessible.checked: marcado
    Accessible.onPressAction: tj.activar()
    Accessible.onToggleAction: tj.activar()
    Keys.onReturnPressed: tj.activar()
    Keys.onSpacePressed: tj.activar()
    onActiveFocusChanged: if (activeFocus) { if (!raiz.quieta) lista.mostrar(this); raiz.focoId = o ? o.id : (elegida ? elegida.id : "") }
    Connections {
      target: raiz
      function onRestaurandoChanged() { if (raiz.restaurando && tj.mio && tj.pulsable) tj.forceActiveFocus(Qt.OtherFocusReason) }
    }
    function activar() {
      if (tipo === "interruptor") raiz.hacer(function() { menu.pulsar(tj.o.id) })
      else if (tipo === "lista") desplegable.abrir(tj)
    }
    MouseArea { id: zt; anchors.fill: parent; enabled: tj.pulsable; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onPressed: raiz.teclado = false; onClicked: tj.activar() }

    Glifo {
      x: raiz.px(20); y: raiz.px(34) - height / 2 + (textos.height > raiz.px(42) ? (textos.height - raiz.px(42)) / 2 : 0)
      text: tj.glifo; tam: raiz.px(18)
    }
    Column {
      id: textos
      x: raiz.px(58); y: Math.max(raiz.px(13), (raiz.px(68) - height) / 2)
      width: tj.width - x - derecha.width - raiz.px(36)
      spacing: raiz.px(2)
      Texto { width: parent.width; text: tj.titulo; tam: raiz.px(14) }
      Texto { width: parent.width; visible: text !== ""; text: tj.detalle; color: raiz.c.tenue; tam: raiz.px(12)
              wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight }
    }
    Item {
      id: derecha
      anchors.right: parent.right; anchors.rightMargin: raiz.px(18)
      y: Math.max(0, (raiz.px(68) - height) / 2) + (textos.height > raiz.px(42) ? (textos.height - raiz.px(42)) / 2 : 0)
      width: tj.tipo === "interruptor" ? filaSw.width : tj.tipo === "lista" ? combo.width : tj.tipo === "botones" ? filaBotones.width : 0
      height: raiz.px(34)
      // el interruptor de Windows 11, con «Activado» al lado
      Row {
        id: filaSw
        visible: tj.tipo === "interruptor"
        anchors.verticalCenter: parent.verticalCenter
        spacing: raiz.px(12)
        Texto { anchors.verticalCenter: parent.verticalCenter; text: tj.marcado ? "Activado" : "Desactivado"; color: raiz.c.tenue }
        Rectangle {
          anchors.verticalCenter: parent.verticalCenter
          width: raiz.px(40); height: raiz.px(20); radius: height / 2
          color: tj.marcado ? raiz.c.acento : "transparent"
          border.width: tj.marcado ? 0 : 1; border.color: raiz.c.tenue
          Behavior on color { ColorAnimation { duration: 150 } }
          Rectangle {
            readonly property real l: raiz.px(zt.containsMouse ? 14 : 12)
            width: zt.pressed ? l + raiz.px(3) : l; height: l; radius: l / 2
            anchors.verticalCenter: parent.verticalCenter
            x: tj.marcado ? parent.width - width - raiz.px(4) : raiz.px(4)
            color: tj.marcado ? raiz.c.sobreAcento : raiz.c.tenue
            Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0, 1, 1, 1] } }
          }
        }
      }
      // la lista: lo elegido y una flecha; al pulsar, sus opciones debajo
      Rectangle {
        id: combo
        visible: tj.tipo === "lista"
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(raiz.px(150), textoCombo.implicitWidth + raiz.px(46)); height: raiz.px(32)
        radius: raiz.px(4)
        color: zt.containsMouse ? Qt.rgba(1, 1, 1, 0.09) : Qt.rgba(1, 1, 1, 0.06)
        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.08)
        Texto { id: textoCombo; x: raiz.px(12); anchors.verticalCenter: parent.verticalCenter; text: tj.elegida ? tj.elegida.texto : "Elegir" }
        Glifo { anchors.right: parent.right; anchors.rightMargin: raiz.px(12); anchors.verticalCenter: parent.verticalCenter
                text: "\uE70D"; tam: raiz.px(10); color: raiz.c.tenue }
      }
      Row {
        id: filaBotones
        visible: tj.tipo === "botones"
        anchors.verticalCenter: parent.verticalCenter
        spacing: raiz.px(8)
        Repeater {
          model: tj.tipo === "botones" ? tj.opciones : []
          AjustesPieza {
            forma: "boton"
            o: modelData
            verFoco: raiz.teclado
            c: raiz.c; esc: raiz.esc
            onActivar: raiz.hacer(function() { menu.pulsar(modelData.id) })
            quiereFoco: raiz.restaurando && modelData.id === raiz.focoId
            onActiveFocusChanged: if (activeFocus) { if (!raiz.quieta) lista.mostrar(this); raiz.focoId = modelData.id }
          }
        }
      }
    }
    // el tema: su rejilla de miniaturas, dentro de la tarjeta
    Flow {
      id: rejilla
      visible: tj.tipo === "imagenes"
      x: raiz.px(18); y: Math.max(raiz.px(68), textos.height + raiz.px(26))
      width: tj.width - 2 * x
      height: visible ? implicitHeight : 0
      spacing: raiz.px(8)
      Repeater {
        model: tj.tipo === "imagenes" ? tj.opciones : []
        AjustesPieza {
          o: modelData
          forma: "baldosa"
          verFoco: raiz.teclado
          seccion: tj.titulo
          c: raiz.c; esc: raiz.esc
          columnas: tj.s.columnas || 3
          ancho: rejilla.width
          imagen: raiz.nuevas[modelData.id] || modelData.imagen || ""
          onActivar: raiz.hacer(function() { menu.pulsar(modelData.id) })
          quiereFoco: raiz.restaurando && modelData.id === raiz.focoId
          onActiveFocusChanged: if (activeFocus) { if (!raiz.quieta) lista.mostrar(this); raiz.focoId = modelData.id }
        }
      }
    }
  }

  // ---------- los ajustes de la categoría ----------
  Flickable {
    id: lista
    objectName: "listaAjustes"
    x: raiz.xDer
    y: tituloCat.y + tituloCat.height + px(18)
    width: raiz.anDer
    height: raiz.height - y - px(14)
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
      width: lista.width - px(14)          // a la derecha, la barra de desplazamiento
      spacing: px(4)
      Repeater {
        id: repSecciones
        model: raiz.seccionesAhora
        Column {
          id: sec
          readonly property var s: modelData
          width: columna.width
          spacing: raiz.px(4)
          Repeater {          // los interruptores: una tarjeta cada uno
            model: sec.s.tipo === "interruptores" ? sec.s.opciones : []
            Tarjeta { s: sec.s; o: modelData; width: sec.width }
          }
          Tarjeta { visible: sec.s.tipo !== "interruptores"; s: sec.s; width: sec.width }
        }
      }
      Item { width: 1; height: raiz.px(10) }      // que lo último no quede pegado al borde
    }
  }
  // La barra de desplazamiento: fina, como la de Windows 11; se ensancha al acercarse.
  Item {
    id: pista
    visible: lista.contentHeight > lista.height + 1
    x: lista.x + lista.width - width; y: lista.y
    width: arrastre.containsMouse || arrastre.pressed ? px(6) : px(3); height: lista.height
    Rectangle {
      width: parent.width; radius: width / 2
      color: raiz.c.tenue; opacity: arrastre.pressed || arrastre.containsMouse ? 0.9 : 0.5
      height: Math.max(raiz.px(24), lista.visibleArea.heightRatio * parent.height)
      y: lista.visibleArea.yPosition * (parent.height - height) / Math.max(0.0001, 1 - lista.visibleArea.heightRatio)
    }
    MouseArea {
      id: arrastre
      anchors.fill: parent
      anchors.margins: -6
      hoverEnabled: true
      function ir(y) {
        var f = Math.max(0, Math.min(1, y / pista.height))
        lista.contentY = f * (lista.contentHeight - lista.height)
      }
      onPressed: function(e) { ir(e.y) }
      onPositionChanged: function(e) { if (pressed) ir(e.y) }
    }
  }

  // ---------- la lista que se despliega de una tarjeta ----------
  Item {
    id: desplegable
    property var opciones: []
    property Item desde: null
    function abrir(tj) {
      opciones = tj.opciones; desde = tj
      var p = tj.combo.mapToItem(raiz, 0, 0)
      caja.width = Math.max(tj.combo.width, raiz.px(200))
      caja.x = p.x + tj.combo.width - caja.width
      caja.y = Math.max(raiz.px(8), Math.min(p.y + tj.combo.height + raiz.px(4), raiz.height - caja.height - raiz.px(8)))
      visible = true
      Qt.callLater(function() { var i = repDesp.itemAt(Math.max(0, desplegable.elegida())); if (i) i.forceActiveFocus(Qt.OtherFocusReason) })
    }
    function cerrar() {
      if (!visible) return
      visible = false
      if (desde) desde.forceActiveFocus(Qt.OtherFocusReason)
    }
    function elegida() { for (var i = 0; i < opciones.length; i++) if (opciones[i].elegido) return i; return -1 }
    visible: false
    anchors.fill: parent
    z: 25
    MouseArea { anchors.fill: parent; onClicked: desplegable.cerrar() }
    Rectangle {
      id: caja
      height: colDesp.height + raiz.px(8)
      radius: raiz.px(8)
      color: raiz.c.tarjeta
      border.width: 1; border.color: raiz.c.linea
      Accessible.role: Accessible.List
      Column {
        id: colDesp
        x: raiz.px(4); y: raiz.px(4)
        width: caja.width - raiz.px(8)
        Repeater {
          id: repDesp
          model: desplegable.opciones
          Rectangle {
            id: itD
            width: colDesp.width; height: raiz.px(36); radius: raiz.px(4)
            color: zd.containsMouse || activeFocus ? raiz.c.tarjetaEncima : "transparent"
            border.width: activeFocus && raiz.teclado ? 2 : 0; border.color: raiz.c.foco
            activeFocusOnTab: true
            Accessible.role: Accessible.ListItem
            Accessible.name: modelData.texto + (modelData.elegido ? ", elegido" : "")
            function elegir() { var id_ = modelData.id; desplegable.cerrar(); raiz.hacer(function() { menu.pulsar(id_) }) }
            Keys.onReturnPressed: elegir()
            Keys.onSpacePressed: elegir()
            Keys.onDownPressed: { var n = repDesp.itemAt(index + 1); if (n) n.forceActiveFocus(Qt.TabFocusReason) }
            Keys.onUpPressed: { var n = repDesp.itemAt(index - 1); if (n) n.forceActiveFocus(Qt.BacktabFocusReason) }
            Rectangle {
              visible: !!modelData.elegido
              anchors.verticalCenter: parent.verticalCenter
              width: raiz.px(3); height: raiz.px(16); radius: width / 2
              color: raiz.c.acento
            }
            Texto { x: raiz.px(14); anchors.verticalCenter: parent.verticalCenter; width: parent.width - x - raiz.px(8); text: modelData.texto }
            MouseArea { id: zd; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: itD.elegir() }
          }
        }
      }
    }
  }

  // ---------- lo que encuentra el buscador ----------
  Rectangle {
    id: hallados
    visible: campo.activeFocus && campo.text.trim() !== ""
    x: columnaIzq.x; y: columnaIzq.y + cajaBuscar.y + cajaBuscar.height + px(4)
    width: px(380)
    height: filas.height + px(12)
    radius: px(8)
    color: raiz.c.tarjeta
    border.width: 1; border.color: raiz.c.linea
    z: 20
    Accessible.role: Accessible.List
    Accessible.name: "Resultados de la búsqueda"
    Column {
      id: filas
      x: raiz.px(6); y: raiz.px(6)
      width: parent.width - 2 * x
      spacing: raiz.px(2)
      Texto {
        visible: raiz.resultados.length === 0
        width: parent.width
        padding: raiz.px(8)
        wrapMode: Text.WordWrap
        text: "Nada con «" + campo.text.trim() + "». Prueba con otra palabra: tema, opacidad, avisos…"
        color: raiz.c.tenue; tam: raiz.px(12)
      }
      Repeater {
        model: raiz.resultados
        Rectangle {
          width: filas.width; height: raiz.px(34); radius: raiz.px(4)
          color: index === raiz.elegidoBusqueda ? raiz.c.tarjetaEncima : "transparent"
          Accessible.role: Accessible.ListItem
          Accessible.name: modelData.texto + ", en " + modelData.donde
          Rectangle { visible: index === raiz.elegidoBusqueda; anchors.verticalCenter: parent.verticalCenter
                      width: raiz.px(3); height: raiz.px(16); radius: width / 2; color: raiz.c.acento }
          Texto { x: raiz.px(12); anchors.verticalCenter: parent.verticalCenter; width: parent.width * 0.5; text: modelData.texto }
          Texto {
            anchors { right: parent.right; rightMargin: raiz.px(10); verticalCenter: parent.verticalCenter }
            width: parent.width * 0.45
            horizontalAlignment: Text.AlignRight
            elide: Text.ElideLeft
            text: modelData.donde; color: raiz.c.tenue; tam: raiz.px(11)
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
    anchors.bottom: parent.bottom; anchors.bottomMargin: px(18)
    width: filaDeshacer.width + px(28); height: px(44)
    radius: px(8)
    color: raiz.c.tarjetaEncima
    border.width: 1; border.color: raiz.c.linea
    z: 15
    Accessible.role: Accessible.AlertMessage
    Accessible.name: menu.textoDeshacer + ". Deshacer con Control más Z"
    Row {
      id: filaDeshacer
      anchors.centerIn: parent
      spacing: raiz.px(14)
      Texto {
        anchors.verticalCenter: parent.verticalCenter
        text: menu.textoDeshacer
        width: Math.min(implicitWidth, raiz.px(340))
      }
      AjustesPieza {
        anchors.verticalCenter: parent.verticalCenter
        forma: "boton"; destacado: true
        o: ({ texto: "Deshacer" })
        c: raiz.c; esc: raiz.esc
        onActivar: raiz.hacer(function() { menu.deshacer() })
      }
      Texto { anchors.verticalCenter: parent.verticalCenter; text: "Ctrl+Z"; color: raiz.c.tenue; tam: raiz.px(11) }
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
      radius: Math.round(8 * esc)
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

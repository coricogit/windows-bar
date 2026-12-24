import QtQuick

// El menú de Omarchy (barra/inicio.py), en medio de la pantalla: una lista y poco más. Escribir busca en el
// menú y en los programas; flechas e Intro; Retroceso o Esc, atrás. Apagar, reiniciar y salir piden un segundo
// Intro.
FocusScope {
  id: raiz
  readonly property var c: barra.tema.colores
  property bool abierta: false
  property string sub: ""
  property int elegido: 0
  property string confirmar: ""
  readonly property string q: campo.text.trim()
  readonly property real alto: 42
  onAbiertaChanged: if (abierta) { ir(""); campo.forceActiveFocus() }
  onQChanged: { elegido = 0; confirmar = ""; inicio.buscar(sub === "" ? q : "") }
  width: 380
  height: 16 + 40 + 8 + Math.max(1, Math.min(lista.count, 9)) * alto + 16
  focus: true
  Accessible.role: Accessible.Dialog
  Accessible.name: "Inicio"

  function ir(s) { confirmar = ""; sub = s; campo.text = ""; elegido = 0; lista.positionViewAtBeginning() }
  function atras() { if (sub !== "") ir(""); else ventana.cerrar() }
  function fila(texto, glifo, hacer, dat, derecha) { return { texto: texto, glifo: glifo, hacer: hacer, dato: dat, derecha: derecha || "", app: "" } }

  function seccion(s) {
    if (s === "") return [fila("Aplicaciones", "\uE71D", "ir", "Aplicaciones"), fila("Capturar", "\uE722", "ir", "Capturar"),
                          fila("Rutinas", "\uE945", "ir", "Rutinas"), fila("Tema", "\uE790", "ir", "Tema"),
                          fila("Ajustes", "\uE713", "ir", "Ajustes"), fila("Sistema", "\uE7E8", "ir", "Sistema")]
    if (s === "Aplicaciones") return inicio.todas_apps.map(function(a) { var f = raiz.fila(a.nombre, "\uE71D", "app", a.id); f.app = a.id; return f })
    if (s === "Capturar") return [fila("Zona", "\uE7A8", "capturar", "zona"), fila("Ventana", "\uE737", "capturar", "ventana"),
                                  fila("Pantalla", "\uE7F4", "capturar", "pantalla"), fila("Grabar vídeo", "\uE714", "capturar", "grabar")]
    if (s === "Rutinas") {
      var act = modos.estado.activo
      var r = [["foco", "Foco", "\uE916"], ["juego", "Juego", "\uE7FC"], ["llamada", "Llamada", "\uE717"], ["relax", "Relax", "\uE708"]]
        .concat((modos.estado.propios || []).map(function(p) { return [p.id, p.nombre, p.glifo] }))
        .map(function(m) { return raiz.fila(m[1], m[2], "modo", m[0], m[0] === act ? "en uso" : "") })
      return r.concat(inicio.espacios.map(function(e) { return raiz.fila(e.nombre, "\uE8A9", "espacio", e.nombre, e.n + (e.n === 1 ? " programa" : " programas")) }),
                      [fila("Guardar lo abierto…", "\uE74E", "guardar", "")])
    }
    if (s === "Tema") return barra.listaTemas.map(function(x) { return raiz.fila(x.nombre, "\uE790", "tema", x.id, x.elegido ? "en uso" : "") })
    if (s === "Ajustes") return [["Apariencia", "\uE790"], ["Barra y Dock", "\uE90C"], ["Isla y Alertas", "\uEA8F"], ["Sistema", "\uE713"]]
      .map(function(m) { return raiz.fila(m[0], m[1], "ajustes", m[0]) })
    if (s === "Sistema") return [["Bloquear", "\uE72E", "bloquear"], ["Suspender", "\uE708", "suspender"], ["Cerrar sesión", "\uF3B1", "salir"],
                                 ["Reiniciar", "\uE777", "reiniciar"], ["Apagar", "\uE7E8", "apagar"]]
      .map(function(m) { return raiz.fila(m[0], m[1], "energia", m[2], raiz.confirmar === m[2] ? "otra vez para seguir" : "") })
    return []
  }
  readonly property var filas: {
    var base = seccion(sub)
    if (q === "") return base
    var plano = function(x) { return x.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "") }, b = plano(q)
    var va = function(f) { return plano(f.texto).indexOf(b) >= 0 }
    if (sub !== "") return base.filter(va)
    var res = inicio.resultados.map(function(r, i) { return { texto: r.nombre, glifo: r.icono ? "" : "\uE721", hacer: "usar", dato: i, derecha: r.tipo === "app" ? "" : r.detalle || "", app: "", imagen: r.icono } })
    var propias = base.concat(seccion("Capturar"), seccion("Rutinas"), seccion("Tema"), seccion("Sistema")).filter(va)
    // Lo que empieza por lo escrito, delante; y siempre los programas antes que lo de apagar.
    return res.slice(0, 5).concat(propias).slice(0, 9)
  }
  onFilasChanged: if (elegido >= filas.length) elegido = Math.max(0, filas.length - 1)

  function usar(i) {
    var f = filas[i]
    if (!f) return
    if (f.hacer === "ir") ir(f.dato)
    else if (f.hacer === "app") inicio.abrir_app(f.dato)
    else if (f.hacer === "usar") inicio.usar(f.dato)
    else if (f.hacer === "capturar") barra.capturar(f.dato)
    else if (f.hacer === "modo") inicio.activar_modo(f.dato)
    else if (f.hacer === "espacio") inicio.abrir_espacio(f.dato)
    else if (f.hacer === "guardar") inicio.guardar_espacio()
    else if (f.hacer === "tema") barra.poner_tema(f.dato)            // sin cerrar: se ve al momento
    else if (f.hacer === "ajustes") barra.ajustes_en(f.dato)
    else if (f.hacer === "energia") {
      if (["bloquear", "suspender"].indexOf(f.dato) >= 0 || confirmar === f.dato) inicio.energia(f.dato)
      else confirmar = f.dato
    }
  }
  function mover(p) { if (filas.length) { confirmar = ""; elegido = (elegido + p + filas.length) % filas.length; lista.positionViewAtIndex(elegido, ListView.Contain) } }

  Rectangle { anchors.fill: parent; color: raiz.c.fondo; border.width: 2; border.color: raiz.c.borde }

  Item {
    x: 16; y: 16; width: parent.width - 32; height: 40
    Texto {
      id: flecha
      visible: raiz.sub !== ""
      x: 12; anchors.verticalCenter: parent.verticalCenter
      text: "\uE72B"; color: zf.containsMouse ? raiz.c.acento : raiz.c.tenue; font.family: "Segoe Fluent Icons"; font.pixelSize: 14; font.bold: false
      Accessible.role: Accessible.Button; Accessible.name: "Volver"; Accessible.onPressAction: raiz.atras()
      MouseArea { id: zf; anchors.fill: parent; anchors.margins: -10; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.atras() }
    }
    TextInput {
      id: campo
      x: flecha.visible ? 42 : 12; width: parent.width - x - 12
      anchors.verticalCenter: parent.verticalCenter
      focus: true; clip: true; selectByMouse: true
      color: raiz.c.texto; selectionColor: raiz.c.acento; selectedTextColor: raiz.c.fondo
      font.family: barra.tema.fuente; font.pixelSize: 16
      Accessible.role: Accessible.EditableText; Accessible.name: "Buscar en el menú"
      Texto { visible: campo.text === ""; anchors.verticalCenter: parent.verticalCenter; text: (raiz.sub || "Inicio") + "…"; color: raiz.c.tenue; font.pixelSize: 16 }
      Keys.onPressed: function(e) {
        if (e.key === Qt.Key_Down || (e.key === Qt.Key_Tab && !(e.modifiers & Qt.ShiftModifier))) raiz.mover(1)
        else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab || e.key === Qt.Key_Tab) raiz.mover(-1)
        else if (e.key === Qt.Key_PageDown) { raiz.elegido = Math.min(raiz.filas.length - 1, raiz.elegido + 8); lista.positionViewAtIndex(raiz.elegido, ListView.Contain) }
        else if (e.key === Qt.Key_PageUp) { raiz.elegido = Math.max(0, raiz.elegido - 8); lista.positionViewAtIndex(raiz.elegido, ListView.Contain) }
        else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { if (!e.isAutoRepeat) raiz.usar(raiz.elegido) }
        else if (e.key === Qt.Key_Escape) { if (text !== "") text = ""; else raiz.atras() }
        else if (e.key === Qt.Key_Backspace && text === "" && raiz.sub !== "") raiz.atras()
        else return
        e.accepted = true
      }
    }
  }
  ListView {
    id: lista
    x: 16; y: 64; width: parent.width - 32; height: parent.height - 80
    clip: true; boundsBehavior: Flickable.StopAtBounds
    model: raiz.filas.length
    delegate: FilaOmarchy {
      readonly property var f: raiz.filas[index] || ({ texto: "", glifo: "", derecha: "", app: "" })
      width: lista.width; height: raiz.alto; letra: 16; conFoco: false
      glifo: f.glifo; texto: f.texto; derecha: f.derecha
      imagen: f.imagen || (f.app ? inicio.icono_app(f.app) : "")
      elegida: index === raiz.elegido
      onEncima: if (raiz.elegido !== index) { raiz.elegido = index; raiz.confirmar = "" }
      onPulsar: raiz.usar(index)
    }
  }
  Texto { visible: lista.count === 0; x: 28; y: 64; height: raiz.alto; text: "Nada con ese nombre"; color: raiz.c.tenue; font.pixelSize: 14 }
}

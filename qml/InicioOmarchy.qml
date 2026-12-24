import QtQuick
import "Simbolos.js" as S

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
  readonly property real alto: 50
  onAbiertaChanged: if (abierta) { ir(""); campo.forceActiveFocus() }
  onQChanged: { elegido = 0; confirmar = ""; inicio.buscar(sub === "" ? q : "") }
  width: 300
  height: 20 + 34 + 6 + Math.max(1, Math.min(lista.count, 9)) * alto + 20
  focus: true
  Accessible.role: Accessible.Dialog
  Accessible.name: "Inicio"

  function ir(s) { confirmar = ""; sub = s; campo.text = ""; elegido = 0; lista.positionViewAtBeginning() }
  function atras() { if (sub !== "") ir(""); else ventana.cerrar() }
  function fila(texto, glifo, hacer, dat, derecha) { return { texto: texto, glifo: glifo, hacer: hacer, dato: dat, derecha: derecha || "", app: "" } }

  function seccion(s) {
    if (s === "") return [fila("Aplicaciones", S.de("apps"), "ir", "Aplicaciones"), fila("Capturar", S.de("captura"), "ir", "Capturar"),
                          fila("Rutinas", S.de("rutinas"), "ir", "Rutinas"), fila("Tema", S.de("tema"), "ir", "Tema"),
                          fila("Ajustes", S.de("ajustes"), "ir", "Ajustes"), fila("Sistema", S.de("sistema"), "ir", "Sistema")]
    if (s === "Aplicaciones") return inicio.todas_apps.map(function(a) { var f = raiz.fila(a.nombre, S.de("apps"), "app", a.id); f.app = a.id; return f })
    if (s === "Capturar") return [fila("Zona", S.de("zona"), "capturar", "zona"), fila("Ventana", S.de("ventana"), "capturar", "ventana"),
                                  fila("Pantalla", S.de("pantalla"), "capturar", "pantalla"), fila("Grabar vídeo", S.de("grabar"), "capturar", "grabar")]
    if (s === "Rutinas") {
      var act = modos.estado.activo
      var r = [["foco", "Foco", S.de("foco")], ["juego", "Juego", S.de("juego")], ["llamada", "Llamada", S.de("llamada")], ["relax", "Relax", S.de("relax")]]
        .concat((modos.estado.propios || []).map(function(p) { return [p.id, p.nombre, p.glifo] }))
        .map(function(m) { return raiz.fila(m[1], m[2], "modo", m[0], m[0] === act ? "en uso" : "") })
      return r.concat(inicio.espacios.map(function(e) { return raiz.fila(e.nombre, S.de("espacio"), "espacio", e.nombre, e.n + (e.n === 1 ? " programa" : " programas")) }),
                      [fila("Guardar lo abierto…", S.de("guardar"), "guardar", "")])
    }
    if (s === "Tema") return barra.listaTemas.map(function(x) { return raiz.fila(x.nombre, S.de("tema"), "tema", x.id, x.elegido ? "en uso" : "") })
    if (s === "Ajustes") return [["Apariencia", S.de("tema")], ["Barra y Dock", S.de("barra")], ["Isla y Alertas", S.de("campana")], ["Sistema", S.de("ajustes")]]
      .map(function(m) { return raiz.fila(m[0], m[1], "ajustes", m[0]) })
    if (s === "Sistema") return [["Bloquear", S.de("candado"), "bloquear"], ["Suspender", S.de("suspender"), "suspender"], ["Cerrar sesión", S.de("salir"), "salir"],
                                 ["Reiniciar", S.de("reiniciar"), "reiniciar"], ["Apagar", S.de("sistema"), "apagar"]]
      .map(function(m) { return raiz.fila(m[0], m[1], "energia", m[2], raiz.confirmar === m[2] ? "¿seguro?" : "") })
    return []
  }
  readonly property var filas: {
    var base = seccion(sub)
    if (q === "") return base
    var plano = function(x) { return x.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "") }, b = plano(q)
    var va = function(f) { return plano(f.texto).indexOf(b) >= 0 }
    if (sub !== "") return base.filter(va)
    var res = inicio.resultados.map(function(r, i) { return { texto: r.nombre, glifo: r.icono ? "" : S.de("buscar"), hacer: "usar", dato: i, derecha: r.tipo === "app" ? "" : r.detalle || "", app: "", imagen: r.icono } })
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

  Rectangle { anchors.fill: parent; color: raiz.c.fondo; border.width: 2; border.color: raiz.c.texto }

  Item {
    x: 20; y: 20; width: parent.width - 40; height: 34
    Simbolo {
      id: flecha
      visible: raiz.sub !== ""
      x: 2; anchors.verticalCenter: parent.verticalCenter
      nombre: "izquierda"; color: zf.containsMouse ? raiz.c.acento : raiz.c.tenue; font.pixelSize: 20
      Accessible.role: Accessible.Button; Accessible.name: "Volver"; Accessible.onPressAction: raiz.atras()
      MouseArea { id: zf; anchors.fill: parent; anchors.margins: -10; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: raiz.atras() }
    }
    TextInput {
      id: campo
      x: flecha.visible ? 30 : 4; width: parent.width - x - 4
      anchors.verticalCenter: parent.verticalCenter
      focus: true; clip: true; selectByMouse: true
      color: raiz.c.texto; selectionColor: raiz.c.acento; selectedTextColor: raiz.c.fondo
      font.family: barra.tema.fuente; font.pixelSize: 16
      Accessible.role: Accessible.EditableText; Accessible.name: "Buscar en el menú"
      Texto { visible: campo.text === ""; anchors.verticalCenter: parent.verticalCenter; text: (raiz.sub || "Ir") + "…"; color: raiz.c.tenue; font.pixelSize: 16 }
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
    x: 20; y: 60; width: parent.width - 40; height: parent.height - 80
    clip: true; boundsBehavior: Flickable.StopAtBounds
    model: raiz.filas.length
    delegate: FilaOmarchy {
      readonly property var f: raiz.filas[index] || ({ texto: "", glifo: "", derecha: "", app: "" })
      width: lista.width; height: raiz.alto; letra: 16; icono: 18; hueco: 36; conFoco: false; flecha: f.hacer === "ir"
      glifo: f.glifo; texto: f.texto; derecha: f.derecha
      imagen: f.imagen || (f.app ? inicio.icono_app(f.app) : "")
      elegida: index === raiz.elegido
      onEncima: if (raiz.elegido !== index) { raiz.elegido = index; raiz.confirmar = "" }
      onPulsar: raiz.usar(index)
    }
  }
  Texto { visible: lista.count === 0; x: 28; y: 60; height: raiz.alto; text: "Nada con ese nombre"; color: raiz.c.tenue; font.pixelSize: 14 }
}

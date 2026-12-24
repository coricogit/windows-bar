import QtQuick
import "Tono.js" as Tono
import "Simbolos.js" as S

// Un módulo de la barra, por su nombre.
Loader {
  id: mod
  property string nombre
  property var tema
  property real alto: 40
  property real limite: 600
  readonly property var c: tema.colores
  // Los colores de estado: vivos sobre fondo oscuro; en los temas claros, los de Windows 11 en modo claro
  // (el rojo, el ámbar y el naranja de siempre salían pálidos sobre fondo claro).
  readonly property color rojo: tema.clara ? "#C42B1C" : "#FF6B6B"
  readonly property color ambar: tema.clara ? "#9D5D00" : "#FFB020"
  readonly property color naranja: tema.clara ? "#B34E00" : "#FF9926"
  // El color del texto, muy transparente (ver Tarea.qml: velo).
  function velo(a) { var k = Qt.lighter(c.texto, 1.0); return Qt.rgba(k.r, k.g, k.b, a) }
  readonly property bool v: tema.vertical
  // Sin tamaño propio: cada módulo pone el suyo. Si el Loader lo impusiera,
  // rompería sus enlaces y al girar la barra se quedaría con el anterior.
  sourceComponent: ({ inicio: inicio, buscar: buscarC, tareas: tareasC, titulo: titulo, sistema: sistemaC,
                      bandeja: bandejaC, vista: vistaC, volumen: volumen, reloj: reloj, widgets: widgetsC, isla: islaC })[nombre]

  Component {
    id: inicio
    Item {
      width: botonInicio.width + (sepInicio.visible ? 10 : 0)
      height: mod.v ? botonInicio.height : mod.alto
      Boton {
        id: botonInicio
        tema: mod.tema
        alto: mod.alto
        colores: mod.c
        ancho: mod.tema.maqueta ? (mod.tema.pasoMq || 44) : mod.tema.esDockDual ? 44 : mod.tema.compacto ? 30 : 38
        abierto: !!barra.inicioAbierto
        ayuda: "Inicio · Clic derecho: menú Win+X · Clic central: buscar"
        onPulsado: function(b) {
          if (b === Qt.LeftButton) { var p = botonInicio.mapToGlobal(width / 2, height / 2); barra.abrir_inicio(p.x, p.y) }
          else barra.accion(b === Qt.RightButton ? "menu_inicio" : "buscador")
        }
        Logo { anchors.centerIn: parent; anchors.verticalCenterOffset: mod.tema.esDockDual ? -2 : 0; tema: mod.tema; encima: botonInicio.encima; abierto: !!barra.inicioAbierto }
      }
      Rectangle {
        id: sepInicio
        visible: !!mod.tema.esDockDual && !mod.v
        x: botonInicio.width + 6
        anchors.verticalCenter: parent.verticalCenter
        width: 1; height: 22
        color: mod.c.texto; opacity: 0.14
      }
    }
  }

  Component {          // Vista de tareas: en barra superior DMS, puntos elásticos que se estiran en cápsulas M3
    id: vistaC
    Item {
      id: vistaWrap
      readonly property bool dmsPills: !!mod.tema.esSuperior && !mod.v
      readonly property int totalReal: Math.max(1, Math.min(6, barra.escritorio.total || 1))
      readonly property int primeroWs: Math.max(1, Math.min((barra.escritorio.total || 1) - totalReal + 1, (barra.escritorio.n || 1) - 3))
      width: dmsPills ? wsRow.implicitWidth + 4 : botonVista.width
      height: dmsPills ? mod.alto : botonVista.height

      // ===== Dank Material 3 Elastic Workspace Pills =====
      Rectangle {
        visible: vistaWrap.dmsPills
        anchors { fill: parent; topMargin: 5; bottomMargin: 5 }
        radius: mod.tema.pixelado ? 0 : height / 2
        color: zWs.containsMouse ? mod.c.encima : "transparent"
        Behavior on color { enabled: barra.animar; ColorAnimation { duration: 150 } }
      }
      // Numerados: el actual, relleno; los demás, solo su número (WCAG 1.4.1). Con más de seis, los de alrededor.
      Row {
        id: wsRow
        visible: vistaWrap.dmsPills
        anchors.centerIn: parent
        spacing: 2
        Repeater {
          model: vistaWrap.totalReal
          Rectangle {
            readonly property int num: vistaWrap.primeroWs + index
            readonly property bool act: num === barra.escritorio.n
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(act ? 32 : 26, nWs.implicitWidth + 12); height: 30
            radius: mod.tema.pixelado ? 0 : act ? 12 : 10
            color: act ? (mod.c.acento_grafico || mod.c.acento) : "transparent"
            Behavior on width { enabled: barra.animar; SpringAnimation { spring: 5.0; damping: 0.46; epsilon: 0.3 } }
            Behavior on color { enabled: barra.animar; ColorAnimation { duration: 200 } }
            Texto {
              id: nWs
              anchors.centerIn: parent
              text: parent.num; font.pixelSize: 13; _opsz: 10.5; font.bold: parent.act
              color: parent.act ? Tono.sobre(mod.c.acento_grafico || mod.c.acento) : mod.c.texto
            }
          }
        }
      }
      Aviso {
        visible: vistaWrap.dmsPills
        texto: "Escritorio " + barra.escritorio.n + " de " + barra.escritorio.total + " · Clic: Vista de tareas · Rueda: cambiar · Clic central: nuevo"
        fuente: zWs; ladoForzado: "arriba"
      }
      MouseArea {
        id: zWs
        visible: vistaWrap.dmsPills
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onClicked: function(e) { barra.accion(e.button === Qt.MiddleButton ? "escritorio_nuevo" : "vista") }
        onWheel: function(w) { barra.accion(w.angleDelta.y > 0 ? "escritorio_ant" : "escritorio_sig") }
      }

      // ===== Vista clásica (modo Dock clásico) =====
      Boton {
        id: botonVista
        visible: !vistaWrap.dmsPills
        tema: mod.tema
        alto: mod.alto
        colores: mod.c
        readonly property string numero: mod.tema.vista || "insignia"
        readonly property bool varios: barra.escritorio.total > 1
        readonly property bool win11: mod.tema.icono_vista === "windows" && !(numero === "texto" && varios)
        ancho: numero === "texto" && varios ? natural : mod.tema.compacto ? 30 : 38
        fuente: numero === "texto" && varios ? mod.tema.fuente : "Segoe Fluent Icons"
        tam: numero === "texto" && varios ? mod.tema.tamano : 16
        glifo: numero === "texto" && varios ? (mod.tema.glifoVista || "\uE7C4") : ""
        texto: numero === "texto" && varios ? barra.escritorio.n : win11 ? "" : (mod.tema.glifoVista || "\uE7C4")
        ayuda: "Vista de tareas" + (barra.escritorio.total > 1 ? " · Escritorio " + barra.escritorio.n + " de " + barra.escritorio.total : "")
               + " · Rueda: cambiar de escritorio · Clic central: escritorio nuevo"
        onPulsado: function(b) { barra.accion(b === Qt.MiddleButton ? "escritorio_nuevo" : "vista") }
        onRueda: function(p) { barra.accion(p > 0 ? "escritorio_ant" : "escritorio_sig") }
        IconoVista {
          visible: botonVista.win11
          anchors.centerIn: parent
          anchors.verticalCenterOffset: botonVista.numero === "puntos" && botonVista.varios && !mod.v ? -2 : 0
          lado: Math.round(Math.min(20, mod.alto * 0.42))
          tinta: mod.c.texto
        }
        Row {
          visible: botonVista.numero === "puntos" && botonVista.varios
          anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: mod.tema.compacto ? 2 : 5 }
          spacing: 2
          Repeater {
            model: Math.min(6, barra.escritorio.total)
            Rectangle {
              width: index + 1 === barra.escritorio.n ? 6 : 3; height: 3
              radius: mod.tema.pixelado ? 0 : 1.5
              color: index + 1 === barra.escritorio.n ? mod.c.acento : mod.c.tenue
            }
          }
        }
        Rectangle {
          visible: botonVista.numero === "insignia" && barra.escritorio.total > 1
          anchors { right: parent.right; bottom: parent.bottom; rightMargin: 3; bottomMargin: mod.tema.compacto ? 3 : 6 }
          width: Math.max(13, num.implicitWidth + 5); height: 13
          radius: mod.tema.pixelado ? 0 : 6.5
          color: mod.c.acento
          Texto {
            id: num
            anchors.centerIn: parent
            text: barra.escritorio.n
            font.pixelSize: 9; font.variableAxes: ({ "opsz": 8 })
            font.bold: true
            color: mod.c.acento.hslLightness > 0.55 ? "#000000" : "#FFFFFF"
          }
        }
      }
    }
  }

  Component {          // el campo «Buscar»: la búsqueda de Windows (Win+S)
    id: buscarC
    Item {
      id: campo
      Accessible.role: Accessible.Button
      Accessible.name: "Buscar"
      Accessible.description: "La búsqueda de Windows (Win+S)"
      Accessible.focusable: true
      Accessible.onPressAction: barra.accion("buscador")
      // Automática: en barras estrechas (compacta, dock) solo la lupa, como hace Windows.
      // Una forma elegida se respeta en cualquier formato; en vertical no cabe más que la lupa.
      readonly property string elegida: mod.tema.busqueda || "auto"
      readonly property bool corto: mod.v || elegida === "lupa"
                                    || (elegida === "auto" && (mod.tema.compacto || mod.tema.dock))
      readonly property string forma: elegida === "auto" ? "campo" : elegida
      readonly property bool win11: forma === "windows"
      readonly property real f: Math.max(0.8, Math.min(1.4, mod.alto / 46))
      // Fondo oscuro si el texto del tema es claro: con eso se eligen la lupa y los colores de Windows.
      // (los colores del tema llegan como texto: pasan por una propiedad `color` para leer su luz)
      readonly property color colorTexto: mod.c.texto
      readonly property bool oscuro: colorTexto.hslLightness > 0.5
      readonly property string lupa: mod.tema.lupaWindows ? (mod.tema.lupaWindows[oscuro ? "oscuro" : "claro"] || "") : ""
      width: mod.v ? mod.alto : corto ? (mod.tema.compacto ? 30 : 38)
             : Math.round((win11 ? 214 : 200) * f)
      height: mod.v ? 38 : mod.alto
      Rectangle {
        id: caja
        anchors.centerIn: parent
        width: campo.corto ? Math.min(parent.width, parent.height) - 8 : parent.width - 6
        height: campo.corto ? width : campo.win11 ? Math.round(Math.min(36, mod.alto * 0.72)) : Math.round(mod.alto * 0.66)
        radius: mod.tema.pixelado && !campo.win11 ? 0
                : campo.corto ? Math.min(Math.max(mod.tema.radio, mod.tema.radioBoton), 8)
                : campo.forma === "pastilla" || campo.win11 ? height / 2 : Math.min(height / 2, Math.max(mod.tema.radio, 6))
        // Como Windows 11: los rellenos y bordes de sus controles (Fluent), en claro y en oscuro.
        color: campo.win11 && !campo.corto
               ? (campo.oscuro ? (raton.pressed ? "#08FFFFFF" : raton.containsMouse ? "#15FFFFFF" : "#0FFFFFFF")
                               : (raton.pressed ? "#4DF9F9F9" : raton.containsMouse ? "#80F9F9F9" : "#B3FFFFFF"))
               : raton.containsMouse ? mod.c.encima : campo.corto || campo.forma === "subrayado" ? "transparent"
               : mod.velo(campo.forma === "pastilla" ? 0.13 : 0.07)
        border.width: campo.corto ? 0 : campo.win11 ? 1 : campo.forma !== "campo" ? 0 : 1
        border.color: campo.win11 ? (campo.oscuro ? "#17FFFFFF" : "#0F000000")
                      : raton.containsMouse ? mod.c.acento : mod.c.borde
        Behavior on color { ColorAnimation { duration: 120 } }
        Rectangle {          // Subrayado: solo una raya debajo
          visible: campo.forma === "subrayado" && !campo.corto
          anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 6; rightMargin: 6 }
          height: raton.containsMouse ? 2 : 1
          color: raton.containsMouse ? mod.c.acento : mod.c.tenue
        }
        Row {
          anchors.verticalCenter: parent.verticalCenter
          anchors.horizontalCenter: campo.corto ? parent.horizontalCenter : undefined
          x: campo.corto ? 0 : Math.round((campo.win11 ? 10 : 12) * campo.f)
          spacing: Math.round((campo.win11 ? 8 : 9) * campo.f)
          Image {            // la lupa de Windows 11, del propio sistema
            visible: campo.lupa !== ""
            anchors.verticalCenter: parent.verticalCenter
            source: campo.lupa
            width: Math.round((campo.corto ? 24 : 20) * campo.f); height: width
            // Se carga ya a su tamaño en pantalla: el dibujo por software no hace mipmaps y,
            // reduciendo 64 px al pintar, se salta píxeles y el aro sale dentado.
            sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
            smooth: true
            scale: raton.pressed ? 0.9 : 1
            Behavior on scale { NumberAnimation { duration: 90 } }
          }
          Texto {
            visible: campo.lupa === ""
            text: mod.tema.glifoBusqueda || ""
            font.family: "Segoe Fluent Icons"
            font.pixelSize: Math.round(15 * campo.f); font.variableAxes: ({ "opsz": (Math.round(15 * campo.f)) >= 20 ? 36 : (Math.round(15 * campo.f)) > 12 ? 10.5 : 8 })
            font.bold: false
            color: campo.corto ? mod.c.texto : mod.c.tenue
          }
          Texto {
            visible: !campo.corto
            anchors.verticalCenter: parent.verticalCenter
            text: "Buscar"
            color: campo.win11 ? (campo.oscuro ? "#C5FFFFFF" : "#9E000000") : mod.c.tenue
            font.family: campo.win11 ? "Segoe UI Variable Text" : mod.tema.fuente
            font.pixelSize: Math.round((campo.win11 ? 14 : mod.tema.tamano) * campo.f); font.variableAxes: ({ "opsz": (Math.round((campo.win11 ? 14 : mod.tema.tamano) * campo.f)) >= 20 ? 36 : (Math.round((campo.win11 ? 14 : mod.tema.tamano) * campo.f)) > 12 ? 10.5 : 8 })
            font.bold: false
          }
        }
      }
      Aviso { texto: "Buscar en Windows (Win+S) · Las órdenes («turbo 30», «10 min»…), en el menú Inicio"; fuente: raton }
      MouseArea {
        id: raton
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: function(e) { barra.accion(e.button === Qt.RightButton ? "menu_inicio" : "buscador") }
      }
    }
  }

  Component {
    id: tareasC
    ListView {
      id: lista
      orientation: mod.v ? ListView.Vertical : ListView.Horizontal
      // Si no caben todos, se corta entre iconos enteros (no a medio icono) y una
      // insignia «+N» en el último dice cuántos faltan.
      // Se anota cuando la lista avisa: leído en un enlace, obligaba a colocarla a mitad de cuenta (bucle).
      property real largoTodo: 0
      function medir() { largoTodo = mod.v ? contentHeight : contentWidth }
      onContentWidthChanged: Qt.callLater(medir)
      onContentHeightChanged: Qt.callLater(medir)
      onOrientationChanged: Qt.callLater(medir)
      Component.onCompleted: medir()
      // Lo que el activo mide de más por llevar su nombre (Tarea.qml: conNombre).
      readonly property real extra: activaItem && !mod.v ? (activaItem.ladoNombre || 0) : 0
      property bool ordenando: false       // arrastrando un botón: todos del mismo ancho
      readonly property real paso: count > 0 ? (largoTodo - extra + spacing) / count : 1
      readonly property int caben: Math.max(1, Math.floor((mod.limite - extra + spacing) / paso))
      readonly property int sobran: largoTodo > mod.limite ? Math.max(0, count - caben) : 0
      readonly property real largo: sobran > 0 ? caben * paso - spacing + extra : largoTodo
      width: mod.v ? mod.alto : largo
      height: mod.v ? largo : mod.alto
      // Solo recortar si desbordan (+N): así la lupa y el rebote en el dock respiran sin cortarse arriba
      clip: lista.sobran > 0
      interactive: mod.v ? contentHeight > height : contentWidth > width
      spacing: 2 + mod.tema.aire / 2
      model: tareas
      Rectangle {          // «+N»: los que no caben; clic, ir al final (y otra vez, volver)
        visible: lista.sobran > 0
        parent: lista
        z: 10
        anchors { right: parent.right; bottom: parent.bottom; rightMargin: 1; bottomMargin: mod.v ? 2 : 4 }
        width: Math.max(18, mas.implicitWidth + 8); height: 15
        radius: mod.tema.pixelado ? 0 : 7.5
        color: mod.c.acento
        Texto {
          id: mas
          anchors.centerIn: parent
          text: (lista.alFinal ? "−" : "+") + lista.sobran
          font.pixelSize: 10; font.variableAxes: ({ "opsz": 8 })
          font.bold: true
          color: "#000000"
        }
        MouseArea {
          anchors.fill: parent
          onClicked: { lista.alFinal = !lista.alFinal; if (lista.alFinal) lista.positionViewAtEnd(); else lista.positionViewAtBeginning() }
        }
      }
      property bool alFinal: false
      // La gota: sus dos bordes van a distinta velocidad, así se estira al moverse.
      property Item activaItem: null
      // Píldora activa deslizante: viaja elásticamente entre ventanas activas en el dock dual.
      Rectangle {
        id: pildoraActiva
        parent: lista.contentItem
        z: -1
        property Item a: null
        readonly property Item activa: lista.activaItem
        onActivaChanged: { if (activa) { soltarPil.stop(); ir(activa) } else soltarPil.restart() }
        Component.onCompleted: a = activa
        Timer { id: soltarPil; interval: 80; onTriggered: pildoraActiva.ir(pildoraActiva.activa) }
        property bool aLaDerecha: true
        function ir(nuevo) {
          if (nuevo && a && nuevo !== a) aLaDerecha = nuevo.x > a.x
          a = nuevo
        }
        visible: !!mod.tema.esDockDual && !!mod.tema.marcaDesliza && !mod.v && !!a && !!a.abierta
        property bool vio: false
        onVisibleChanged: if (visible) Qt.callLater(function() { pildoraActiva.vio = pildoraActiva.visible }); else vio = false
        property real izq: a ? a.x + 2 : 0
        property real der: a ? a.x + a.width - 2 : 0
        Behavior on izq { enabled: pildoraActiva.vio && barra.animar
          SpringAnimation { spring: pildoraActiva.aLaDerecha ? 2.4 : 5.0; damping: pildoraActiva.aLaDerecha ? 0.40 : 0.46; epsilon: 0.3 } }
        Behavior on der { enabled: pildoraActiva.vio && barra.animar
          SpringAnimation { spring: pildoraActiva.aLaDerecha ? 5.0 : 2.4; damping: pildoraActiva.aLaDerecha ? 0.46 : 0.40; epsilon: 0.3 } }
        x: Math.min(izq, der)
        width: Math.max(24, Math.abs(der - izq))
        y: a ? a.y + 6 : 6
        height: a ? Math.max(20, a.height - 16) : Math.max(20, mod.alto - 16)
        radius: mod.tema.pixelado ? 0 : 14
        // (en Píxel, un velo: el acento sobre las colinas daba un marrón sucio)
        readonly property color accK: Qt.lighter(mod.c.acento_grafico || mod.c.acento, 1.0)
        color: mod.tema.id === "original" || mod.tema.id === "minimo" || mod.tema.pixelado ? mod.velo(mod.tema.tinteActivo || 0.13) : Qt.rgba(accK.r, accK.g, accK.b, mod.tema.tinteActivo || 0.22)
        border.width: 0
        Behavior on color { enabled: barra.animar; ColorAnimation { duration: 220 } }
      }
      // La marca que se desliza (Funciones): una sola raya de acento que viaja hasta la ventana
      // activa, con los dos bordes a distinta velocidad como la gota. Se pone encima de la raya
      // corta de su botón (Tarea.qml: indicador); al aparecer, sin venir de lejos.
      Rectangle {
        id: marca
        parent: contentItem
        z: 2
        // Al cambiar de ventana, la anterior deja de ser la activa un instante antes que la nueva lo
        // sea: sin esta espera, la raya se escondería y reaparecería ya en su sitio, sin deslizarse.
        property Item a: null
        readonly property Item activa: activaItem
        onActivaChanged: { if (activa) { soltar.stop(); ir(activa) } else soltar.restart() }
        Component.onCompleted: a = activa
        Timer { id: soltar; interval: 80; onTriggered: marca.ir(marca.activa) }
        // Hacia dónde va, antes de moverse: el borde de delante es el rápido y el de atrás le sigue,
        // así la raya se alarga hacia su destino y se recoge al llegar, como una gota.
        property bool aLaDerecha: true
        function ir(nuevo) {
          if (nuevo && a && nuevo !== a) aLaDerecha = nuevo.x > a.x
          a = nuevo
        }
        visible: !!mod.tema.marcaDesliza && !mod.v && !!a && !!a.abierta && !mod.tema.maqueta
                 && (mod.tema.indicador === "linea" || mod.tema.indicador === "punto")
        property bool vio: false
        onVisibleChanged: if (visible) Qt.callLater(function() { marca.vio = marca.visible }); else vio = false
        // El centro de la raya del botón: con varias ventanas, el indicador corre 2 px a la izquierda.
        readonly property real centro: a ? a.x + a.width / 2 - (a.cuenta > 1 && !mod.tema.esDockDual ? 2 : 0) : 0
        readonly property real mitad: mod.tema.dock ? 8 : 12      // la raya de la activa mide 24; en el dock, 16 (Tarea.qml)
        property real izq: centro - mitad
        property real der: centro + mitad
        Behavior on izq { enabled: marca.vio && barra.mover
          SpringAnimation { spring: marca.aLaDerecha ? 1.6 : 4.5; damping: marca.aLaDerecha ? 0.32 : 0.42; epsilon: 0.3 } }
        Behavior on der { enabled: marca.vio && barra.mover
          SpringAnimation { spring: marca.aLaDerecha ? 4.5 : 1.6; damping: marca.aLaDerecha ? 0.42 : 0.32; epsilon: 0.3 } }
        x: Math.min(izq, der)
        width: Math.max(6, Math.abs(der - izq))
        height: mod.tema.esDockDual ? 3 : mod.tema.compacto ? 3 : 4
        y: a ? a.y + a.height - (mod.tema.esDockDual ? 3 : mod.tema.compacto ? 0 : 2) - height : 0
        radius: mod.tema.pixelado ? 0 : height / 2
        // Con Prisma, del color del programa activo (el mismo que su halo): un solo color por programa,
        // en vez del halo de su icono con la raya del acento de Windows encima. En los temas claros,
        // más oscuro para que se distinga (una marca, no texto: basta 3:1).
        readonly property string tono: mod.tema.prisma ? barra.tonoActivo : ""
        color: tono === "" ? (mod.c.acento_grafico || mod.c.acento) : mod.tema.clara ? Qt.darker(tono, 1.7) : tono
        Behavior on color { ColorAnimation { duration: 220 } }
        // La luz: un halo del mismo color alrededor de la raya (dos capas que se apagan hacia fuera).
        // Late despacio mientras algún programa pide atención; si no, se queda quieto.
        Item {
          id: halo
          z: -1
          anchors.centerIn: parent
          width: parent.width; height: parent.height
          visible: !mod.tema.pixelado && !mod.tema.altoContraste
          opacity: 1
          Rectangle { anchors.centerIn: parent; width: parent.width + 6; height: parent.height + 4; radius: height / 2
                      color: marca.color; opacity: 0.14 }
          SequentialAnimation on opacity {
            running: barra.piden && barra.mover && marca.visible
            loops: Animation.Infinite
            onRunningChanged: if (!running) halo.opacity = 1
            NumberAnimation { to: 0.25; duration: 900; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1; duration: 900; easing.type: Easing.InOutSine }
          }
        }
      }
      // 2.2 (maqueta): la cápsula del programa activo, una sola, que se desliza hasta él y se estira al llegar.
      // En los temas, del contenedor del acento; en Original, un gris claro como el de Windows 11.
      Rectangle {
        id: navi
        parent: contentItem
        z: -1
        // El último programa activo: al cambiar de ventana hay un instante sin ninguna activa, y con eso la
        // cápsula se escondía, perdía «vio» y saltaba en vez de deslizarse. Solo se va si sigue sin haber.
        property Item a: null
        readonly property Item activa: activaItem
        onActivaChanged: {
          if (activa) { sinActiva.stop(); aDerecha = !!a && activa.x > a.x; a = activa }
          else sinActiva.restart()
        }
        Component.onCompleted: a = activaItem
        Timer { id: sinActiva; interval: 150; onTriggered: if (!navi.activa) navi.a = null }
        visible: !!mod.tema.maqueta && !mod.v && !!a
        property bool vio: false
        // Al aparecer se pone en su sitio sin animar; un momento después ya se desliza.
        onVisibleChanged: { vio = false; if (visible) listoNavi.restart() }
        Timer { id: listoNavi; interval: 300; running: navi.visible; onTriggered: navi.vio = navi.visible }
        // Fluent (como Windows 11): el borde que va delante llega antes y el de detrás le sigue, así la
        // cápsula se estira hacia el programa nuevo y se recoge al llegar.
        property real izq: a ? a.x : 0
        property real der: a ? a.x + a.width : 0
        property bool aDerecha: true          // hacia dónde va (se decide justo antes de cambiar)
        Behavior on izq { enabled: navi.vio && barra.mover
                          NumberAnimation { duration: navi.aDerecha ? 250 : 150; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0, 1, 1, 1] } }
        Behavior on der { enabled: navi.vio && barra.mover
                          NumberAnimation { duration: navi.aDerecha ? 150 : 250; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0, 1, 1, 1] } }
        x: Math.min(izq, der)
        width: Math.max(0, Math.abs(der - izq))
        height: mod.tema.botonMq || 44
        y: a ? a.y + (a.height - height) / 2 : 0
        radius: mod.tema.pixelado ? 0 : mod.tema.radioBoton
        readonly property color k: Qt.lighter(mod.c.acento_grafico || mod.c.acento, 1.0)
        color: mod.tema.id === "original" ? mod.velo(0.12) : Qt.rgba(k.r, k.g, k.b, 0.3)
        Behavior on color { ColorAnimation { duration: 250 } }
      }
      property real ratonX: -1000          // en el dock: dónde está el ratón, para la lupa
      Item {
        id: gota
        parent: contentItem
        z: -1
        visible: mod.tema.indicador === "gota" && !mod.v && !!activaItem
        property real izq: activaItem ? activaItem.x + 2 : 0
        property real der: activaItem ? activaItem.x + activaItem.width - 2 : 0
        Behavior on izq { enabled: barra.animar; SpringAnimation { spring: 3.6; damping: 0.36; epsilon: 0.3 } }
        Behavior on der { enabled: barra.animar; SpringAnimation { spring: 2.2; damping: 0.30; epsilon: 0.3 } }
        x: Math.min(izq, der)
        width: Math.max(12, Math.abs(der - izq))
        y: 4
        height: mod.alto - 8
        Rectangle {
          anchors.fill: parent
          radius: height / 2
          border.width: 1
          border.color: "#99FFFFFF"
          gradient: Gradient {
            GradientStop { position: 0; color: "#73FFFFFF" }
            GradientStop { position: 0.45; color: "#24FFFFFF" }
            GradientStop { position: 1; color: "#4DFFFFFF" }
          }
        }
      }
      // Sin animaciones (ajuste, modo juego o la vista previa de Ajustes, que hace la foto enseguida), sin
      // transición: antes los programas se quedaban al 40 % en la vista previa.
      add: Transition { enabled: !!barra.animar; NumberAnimation { property: "scale"; from: 0.4; to: 1; duration: 160; easing.type: Easing.OutBack } }
      displaced: Transition { enabled: !!barra.animar; NumberAnimation { properties: "x,y"; duration: 160; easing.type: Easing.OutCubic } }
      delegate: Tarea {
        tema: mod.tema
        alto: mod.alto
        clave: model.key
        titulo: model.titulo || ""
        programa: model.nombre || model.titulo || ""
        icono: model.icono || ""
        activa: !!model.activa
        abierta: !!model.abierta
        minimizada: !!model.minimizada
        atencion: !!model.atencion
        progreso: model.progreso || null
        marca: model.marca || ""
        tono: model.tono || ""
        cuenta: model.cuenta || 0
        indice: index
        lista: ListView.view
        onActivaChanged: marcar()
        Component.onCompleted: marcar()
        Component.onDestruction: if (ListView.view && ListView.view.activaItem === this) ListView.view.activaItem = null
        function marcar() {
          if (activa) ListView.view.activaItem = this
          else if (ListView.view && ListView.view.activaItem === this) ListView.view.activaItem = null
        }
      }
    }
  }

  Component {
    id: titulo
    Texto {
      width: Math.min(implicitWidth, mod.tema.centrado ? 300 : 420)
      height: mod.alto
      elide: Text.ElideRight
      text: barra.titulo
      color: mod.c.texto
    }
  }

  Component {
    id: sistemaC
    // Con «pequeños», tres barritas finas sin texto; se abren en los medidores
    // completos al pasar el ratón o cuando alguno pasa del 75 % (se cierran bajo 60).
    Item {
      id: sis
      Accessible.role: Accessible.StaticText
      Accessible.name: "CPU " + barra.datos.cpu + " %, RAM " + barra.datos.ram + " %" + (barra.datos.gpu >= 0 ? ", GPU " + barra.datos.gpu + " %" : "")
      readonly property var lista: [["CPU", "cpu"], ["RAM", "ram"], ["GPU", "gpu"]].filter(function(m) {
        return barra.medidores.indexOf(m[1]) >= 0 })
      readonly property bool mini: barra.medidoresMini && !(mod.tema.esSuperior && !mod.v)     // arriba, siempre con nombre y número
      property bool subido: false
      function revisar() {
        var m = 0
        for (var i = 0; i < lista.length; i++) m = Math.max(m, barra.datos[lista[i][1]])
        subido = m >= 75 || (subido && m >= 60)
      }
      Connections { target: barra; function onDatosChanged() { sis.revisar() } }
      Component.onCompleted: revisar()
      // En vertical, abrirse al pasar el ratón movería toda la barra: ahí, solo si la carga sube
      // (con el ratón encima sale el aviso con los tres valores).
      readonly property bool abierto: !mini || subido || (zm.containsMouse && !mod.v)
      width: mod.v ? mod.alto : abierto ? rejilla.width : barritas.width + 8
      height: mod.v ? (abierto ? rejilla.height : barritas.height + 12) : mod.alto
      clip: true
      Behavior on height {
        enabled: barra.mover && mod.v
        NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
      }
      Behavior on width {
        enabled: barra.mover
        NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
      }

      Grid {
        id: rejilla
        anchors.verticalCenter: mod.v ? undefined : parent.verticalCenter
        x: mod.v ? (sis.width - width) / 2 : 0
        columns: mod.v ? 1 : 3
        spacing: mod.v ? 6 : (mod.tema.compacto ? 8 : 10) + mod.tema.aire / 2
        leftPadding: mod.v ? 0 : 4
        rightPadding: mod.v ? 0 : 4
        topPadding: mod.v ? 4 : 0
        bottomPadding: mod.v ? 4 : 0
        opacity: sis.abierto ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { enabled: barra.mover; NumberAnimation { duration: 180 } }
        Repeater {
          model: sis.lista
          Medidor {
            tema: mod.tema
            alto: mod.alto
            nombre: modelData[0]
            orden: index
            valor: barra.datos[modelData[1]]
            historia: barra.datos.historia ? barra.datos.historia[modelData[1]] : []
            visible: valor >= 0
          }
        }
      }

      Row {
        id: barritas
        x: mod.v ? (sis.width - width) / 2 : 6
        anchors.verticalCenter: parent.verticalCenter
        spacing: mod.tema.esSuperior ? 4 : 3
        visible: sis.mini && opacity > 0
        opacity: sis.abierto ? 0 : 1
        Behavior on opacity { enabled: barra.mover; NumberAnimation { duration: 180 } }
        Repeater {
          model: sis.lista
          Rectangle {
            readonly property int valor: barra.datos[modelData[1]]
            readonly property color tono: valor >= 85 ? mod.c.alerta
                : ([mod.c.medidor1, mod.c.medidor2, mod.c.medidor3][index] || mod.c.acento)
            visible: valor >= 0         // sin GPU medible, no sale
            width: mod.tema.esSuperior ? 5 : 4
            height: Math.round(mod.alto * (mod.tema.esSuperior ? 0.48 : 0.5))
            radius: mod.tema.pixelado ? 0 : 2.5
            color: Qt.rgba(tono.r, tono.g, tono.b, 0.24)
            Rectangle {
              anchors.bottom: parent.bottom
              width: parent.width
              height: Math.max(3, parent.height * Math.min(100, parent.valor) / 100)
              radius: parent.radius
              color: parent.tono
              Behavior on height { enabled: barra.mover; NumberAnimation { duration: 300 } }
            }
          }
        }
      }

      Item {
        parent: mod
        anchors.fill: parent
        Aviso {
          texto: "CPU " + barra.datos.cpu + " %  ·  RAM " + barra.datos.ram + " %" + (barra.datos.gpu >= 0 ? "  ·  GPU " + barra.datos.gpu + " %" : "") + "  ·  Clic: Modos y carga"
          fuente: zm
        }
        MouseArea {
          id: zm; anchors.fill: parent; hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: { var p = sis.mapToGlobal(sis.width / 2, sis.height); barra.abrir_centro(p.x, p.y, "modos") }
        }
      }
    }
  }

  Component {
    id: bandejaC
    // Las piezas se colocan a mano (no en un Grid): en vertical, la última fila sin
    // completar va centrada, como la red, la batería y la hora de debajo.
    Item {
      id: rejilla
      readonly property real celda: (mod.tema.esSuperior ? 30 : mod.tema.compacto ? 24 : 28) + (mod.v ? 0 : mod.tema.aire / 2)
      readonly property int columnas: mod.v ? Math.max(1, Math.floor(mod.alto / celda)) : 99
      readonly property int antes: (estanteBoton.visible ? 1 : 0) + (mic.visible ? 1 : 0) + (flecha.visible ? 1 : 0)
      readonly property int total: antes + iconos.count
      readonly property int usadas: Math.max(1, Math.min(columnas, total))
      readonly property int filas: Math.ceil(total / usadas)
      width: total === 0 ? 0 : mod.v ? usadas * celda : total * celda
      height: mod.v ? filas * celda : mod.alto
      function px(i) {
        if (!mod.v) return i * celda
        var fila = Math.floor(i / usadas), col = i % usadas
        var enFila = Math.min(usadas, total - fila * usadas)
        return (usadas - enFila) * celda / 2 + col * celda
      }
      function py(i) { return mod.v ? Math.floor(i / usadas) * celda : 0 }
      // Sin fondo propio: los iconos van directamente sobre la barra, en todos los temas.
      // Se pliega sola al rato de quitar el ratón.
      HoverHandler { id: sobre }
      Timer { interval: 6000; running: barra.bandejaAbierta && !sobre.hovered; onTriggered: barra.abrir_bandeja(false) }
      Item {           // el estante (Funciones): con algo dentro, o mientras se arrastran archivos sobre la barra
        id: estanteBoton
        readonly property var e: barra.estanteInfo
        visible: !!e.visible && esPrimaria && (!mod.tema.esSuperior || !!mod.tema.omarchy)
        x: rejilla.px(0); y: rejilla.py(0)
        width: rejilla.celda
        height: mod.v ? width : mod.alto
        Accessible.role: Accessible.Button
        Accessible.name: "Estante, " + (e.n || 0) + " cosas"
        Accessible.onPressAction: { var p = estanteBoton.mapToGlobal(width / 2, height / 2); barra.abrir_estante(p.x, p.y) }
        Rectangle {
          anchors.centerIn: parent
          width: parent.width; height: width
          radius: Math.min(Math.max(mod.tema.radio, mod.tema.radioBoton), 6)
          color: sueltaEstante.containsDrag ? mod.velo(0.22) : ze.containsMouse || estanteBoton.e.abierto ? mod.c.encima : "transparent"
          border.width: sueltaEstante.containsDrag || (barra.estanteInfo.n === 0) ? 1 : 0
          border.color: mod.c.acento
        }
        Texto {
          anchors.centerIn: parent
          font.family: "Segoe Fluent Icons"
          font.pixelSize: 14; font.variableAxes: ({ "opsz": 10.5 })
          font.bold: false
          color: mod.c.texto
          text: ""
        }
        Rectangle {    // cuántas cosas hay
          visible: (estanteBoton.e.n || 0) > 0
          anchors { right: parent.right; top: parent.top; rightMargin: 1; topMargin: mod.v ? 1 : Math.max(2, (parent.height - rejilla.celda) / 2) }
          width: Math.max(14, cuantas.implicitWidth + 6); height: 14
          radius: mod.tema.pixelado ? 0 : 7
          color: mod.c.acento_grafico || mod.c.acento
          Texto {
            id: cuantas
            anchors.centerIn: parent
            text: estanteBoton.e.n || 0
            font.pixelSize: 9; font.variableAxes: ({ "opsz": 8 })
            font.bold: true
            color: Tono.sobre(parent.color)
          }
        }
        Aviso { texto: (estanteBoton.e.n ? "Estante: " + estanteBoton.e.n + " cosas" : "Suelta aquí para dejarlo en el estante") + " · Clic: abrir"; fuente: ze }
        DropArea {
          id: sueltaEstante
          anchors.fill: parent
          keys: ["text/uri-list", "text/plain"]
          onEntered: function(d) { d.acceptProposedAction(); barra.arrastre_archivos(true) }
          onDropped: function(d) {
            d.acceptProposedAction()
            barra.soltar_en_estante(d.hasUrls ? d.urls : [], d.hasText ? d.text : "")
          }
        }
        MouseArea {
          id: ze
          anchors.fill: parent
          hoverEnabled: true
          onClicked: { var p = estanteBoton.mapToGlobal(width / 2, height / 2); barra.abrir_estante(p.x, p.y) }
        }
      }
      Item {           // micrófono en uso (barra/audio.py): solo mientras algún programa graba
        id: mic
        readonly property var quien: barra.datos.microfono || []
        // Silenciado en Windows mientras un programa graba: en rojo, tachado y latiendo; clic, activarlo.
        readonly property bool mudo: !!barra.datos.microMudo
        visible: quien.length > 0
        x: rejilla.px(estanteBoton.visible ? 1 : 0); y: rejilla.py(estanteBoton.visible ? 1 : 0)
        width: rejilla.celda
        height: mod.v ? width : mod.alto
        Rectangle {          // a la medida de los iconos de la bandeja (antes, casi el doble)
          anchors.centerIn: parent
          width: Math.min(parent.width - 4, 22); height: width
          radius: mod.tema.pixelado ? 0 : width / 2
          readonly property color tono: mic.mudo ? (mod.c.alerta || "#E5484D") : mod.naranja
          color: Qt.rgba(tono.r, tono.g, tono.b, zmic.containsMouse ? 0.32 : mic.mudo ? 0.26 : 0.2)
          border.width: mic.mudo ? 1 : 0
          border.color: tono
          SequentialAnimation on opacity {
            running: mic.mudo && mic.visible && barra.mover
            loops: Animation.Infinite
            onRunningChanged: if (!running) parent.opacity = 1
            NumberAnimation { to: 0.45; duration: 700; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1; duration: 700; easing.type: Easing.InOutSine }
          }
        }
        Texto {
          anchors.centerIn: parent
          font.family: "Segoe Fluent Icons"
          font.pixelSize: 13; font.variableAxes: ({ "opsz": 10.5 })
          font.bold: false
          color: mic.mudo ? (mod.c.alerta || mod.rojo) : mod.tema.clara ? mod.naranja : "#FFB14A"
          text: mic.mudo ? "\uF781" : "\uE720"
        }
        Aviso { texto: mic.mudo ? "Micrófono silenciado: " + parent.quien.join(", ") + " no te oye · Clic: activarlo"
                                : "Usando el micrófono: " + parent.quien.join(", "); fuente: zmic }
        Accessible.role: Accessible.Button
        Accessible.name: mic.mudo ? "Micrófono silenciado. Pulsar para activarlo" : "Micrófono en uso: " + quien.join(", ")
        Accessible.onPressAction: if (mic.mudo) barra.activar_micro(); else barra.accion("microfono")
        MouseArea {
          id: zmic
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: if (mic.mudo) barra.activar_micro(); else barra.accion("microfono")
        }
      }
      Item {           // la flecha de los iconos ocultos
        id: flecha
        visible: barra.ocultos > 0
        readonly property int i: (estanteBoton.visible ? 1 : 0) + (mic.visible ? 1 : 0)
        x: rejilla.px(i); y: rejilla.py(i)
        width: rejilla.celda
        height: mod.v ? width : mod.alto
        Rectangle {
          anchors.centerIn: parent
          width: parent.width; height: width
          radius: Math.min(Math.max(mod.tema.radio, mod.tema.radioBoton), 6)
          color: zf.containsMouse ? mod.c.encima : "transparent"
        }
        Texto {
          anchors.centerIn: parent
          font.family: mod.tema.omarchy ? S.LETRA : "Segoe Fluent Icons"
          font.pixelSize: mod.tema.omarchy ? 14 : 11; font.variableAxes: ({ "opsz": 8 })
          font.bold: false
          color: mod.c.texto
          text: mod.tema.omarchy ? S.de(barra.bandejaAbierta ? "derecha" : "izquierda") : mod.v ? (barra.bandejaAbierta ? "\uE70E" : "\uE70D") : (barra.bandejaAbierta ? "\uE70D" : "\uE70E")
        }
        Aviso { texto: barra.bandejaAbierta ? "Plegar" : "Iconos ocultos: " + barra.ocultos + " · Clic: verlos"; fuente: zf }
        MouseArea {
          id: zf
          anchors.fill: parent
          hoverEnabled: true
          acceptedButtons: Qt.LeftButton | Qt.RightButton
          onClicked: function(e) {
            if (e.button === Qt.RightButton) barra.menu()
            else if (barra.bandejaAbierta) barra.abrir_bandeja(false)        // abierta con Win+B: se pliega
            else { var p = flecha.mapToGlobal(flecha.width / 2, flecha.height / 2); barra.abrir_bandeja_arriba(p.x, p.y) }
          }
        }
      }
      Repeater {
        id: iconos
        model: bandeja
        Item {
          x: rejilla.px(rejilla.antes + index); y: rejilla.py(rejilla.antes + index)
          Accessible.role: Accessible.Button
          Accessible.name: model.tip || ""
          Accessible.focusable: true
          Accessible.onPressAction: barra.pulsar_bandeja(model.key, false)
          width: rejilla.celda
          height: mod.v ? width : mod.alto
          Rectangle {
            anchors.centerIn: parent
            width: parent.width; height: width
            radius: Math.min(mod.tema.radio, 6)
            color: zona.containsMouse ? mod.c.encima : "transparent"
            border.width: barra.seleccion === "b:" + model.key ? 2 : 0
            border.color: mod.tema.esSuperior ? mod.c.texto : mod.c.acento
          }
          Image {
            anchors.centerIn: parent
            width: 16; height: 16
            sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
            source: !model.icono ? "" : model.icono + mod.tema.estiloBandeja
            opacity: model.oculto ? 0.75 : 1
            smooth: !mod.tema.pixelado || !!mod.tema.omarchy
            mipmap: !mod.tema.pixelado || !!mod.tema.omarchy
            cache: false
          }
          Aviso { texto: model.tip + "\nClic central: " + (model.oculto ? "dejar a la vista" : "ocultar"); fuente: zona }
          MouseArea {
            id: zona
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onClicked: function(e) {
              if (e.button === Qt.MiddleButton) barra.ocultar_icono(model.key)
              else barra.pulsar_bandeja(model.key, e.button === Qt.RightButton)
            }
          }
        }
      }
    }
  }

  Component {
    id: volumen
    Boton {
      tema: mod.tema
      alto: mod.alto
      colores: mod.c
      abierto: (barra.abiertos || []).indexOf("control") >= 0
      readonly property bool mudo: barra.datos.silencio || barra.datos.volumen === 0
      // Arriba, cada estado con su icono y su palabra o número: nada se dice solo con la forma o el color.
      readonly property bool conNumeros: !!mod.tema.esSuperior && !mod.v
      readonly property int pila: barra.datos.bateriaPct === undefined ? -1 : barra.datos.bateriaPct
      readonly property bool pilaBaja: pila >= 0 && pila <= 10 && !barra.datos.cargando
      readonly property bool sinRed: (barra.datos.redTexto || "") === "Sin conexión"
      ancho: conNumeros ? estados.implicitWidth + 16 : natural
      Row {
        id: estados
        visible: parent.conNumeros
        anchors.centerIn: parent
        spacing: 12
        readonly property color tinta: parent.abierto ? parent.sobreContenedor : mod.c.texto
        Repeater {
          model: !estados.visible ? [] : [
            { g: barra.datos.red || "", t: estados.parent.sinRed ? "Sin red" : "" },
            { g: estados.parent.mudo ? "\uE74F" : ["\uE993", "\uE994", "\uE995"][Math.min(2, Math.floor(barra.datos.volumen / 34))],
              t: estados.parent.mudo ? "Silencio" : barra.datos.volumen + " %" },
            { g: barra.datos.bateria || "", t: estados.parent.pila < 0 ? "" : estados.parent.pila + " %" + (estados.parent.pilaBaja && mod.limite > 330 ? ", cárgala" : ""), fuera: mod.limite < 260 && !estados.parent.pilaBaja }
          ].filter(function(x) { return x.g !== "" && !x.fuera })
          Row {
            spacing: 6
            Texto { anchors.verticalCenter: parent.verticalCenter; text: modelData.g; font.family: "Segoe Fluent Icons"; font.pixelSize: 15; _opsz: 10.5; font.bold: false; color: estados.tinta }
            Texto { anchors.verticalCenter: parent.verticalCenter; visible: modelData.t !== ""; text: modelData.t; font.pixelSize: 12; _opsz: 8; font.bold: true; font.features: { "tnum": 1 }; color: estados.tinta }
          }
        }
      }
      texto: conNumeros ? "" : mod.tema.glifos ? (mudo ? "\uE74F" : ["\uE993", "\uE994", "\uE995"][Math.min(2, Math.floor(barra.datos.volumen / 34))])
             : (barra.datos.silencio ? "✕" : "♪") + (mod.v ? "\n" : " ") + barra.datos.volumen + "%"
      fuente: mod.tema.glifos ? "Segoe Fluent Icons" : mod.tema.fuente
      tam: mod.tema.glifos ? (mod.tema.esSuperior ? 14 : 16) : mod.tema.tamano
      glifo: conNumeros ? "" : (barra.datos.red || "") + (barra.datos.bateria ? (mod.v ? "
" : "") + barra.datos.bateria : "")
      ayuda: (barra.datos.redTexto ? barra.datos.redTexto + "
" : "")
             + (barra.datos.bateriaPct >= 0 ? "Batería " + barra.datos.bateriaPct + " %" + (barra.datos.cargando ? " (cargando)" : "") + "
" : "")
             + (mod.tema.glifos ? "Volumen " + barra.datos.volumen + " % · " : "") + "Clic: panel de control · Rueda: volumen · Clic central: silencio"
      onPulsado: function(b) {
        if (b === Qt.RightButton) barra.menu()
        else if (b === Qt.MiddleButton) barra.accion("silencio")
        else { var p = mapToGlobal(width / 2, height / 2); barra.abrir_control(p.x, p.y) }
      }
      onRueda: function(p) { barra.accion(p > 0 ? "mas" : "menos") }
    }
  }

  Component {
    id: islaC
    // Isla dinámica (formato Isla): lo que está en marcha (barra/actividades.py). La más importante, con
    // su icono, su texto y su aro; un punto por cada una de las demás. Clic: el panel con todas
    // (qml/PanelIsla.qml). Mientras hay un aviso, se aparta y lo cuenta «vivo».
    Item {
      id: actividad
      // Lo que ya se ve en el dock no se repite aquí: el micro tiene su icono, el temporizador el anillo
      // de la hora y el modo y el Turbo su cápsula junto al reloj. El panel de la isla los sigue listando.
      readonly property var todas: (barra.actividades || []).filter(function(x) {
        if (x.id === "microfono") return !!x.mudo || !(barra.datos.microfono || []).length
        if (x.id === "cuenta") return !conAro
        if (x.id === "turbo" || x.id === "modo") return !((modos.etiquetas || []).length > 0 && !mod.v)
        return true
      })
      readonly property var a: todas.length ? todas[0] : ({})
      // (2.2: pieza propia, «isla», delante del chip de Wi-Fi y sonido como en la maqueta: lo que antes
      // miraba del reloj se calcula aquí.)
      readonly property bool conAro: !!mod.tema.anilloReloj && !mod.v && ["pastilla", "windows"].indexOf(mod.tema.hora || "tema") < 0
      readonly property bool avisoReloj: !!mod.tema.relojVivo && !mod.v && !!(barra.avisoReloj || {}).titulo
      readonly property bool hay: !!mod.tema.islaDinamica && !mod.v && todas.length > 0 && !avisoReloj
      function tinta(tono) {
        return tono === "aviso" ? (mod.c.atencion || "#E8912D") : tono === "alerta" ? (mod.c.alerta || "#E5484D")
               : tono === "acento2" ? mod.c.acento2 : (mod.c.acento_grafico || mod.c.acento)
      }
      readonly property color marca: tinta(a.tono)
      readonly property bool medida: (a.parte === undefined ? -1 : a.parte) >= 0
      // Rediseño 2.2: la música, mínima. En reposo solo la portada con un aro que se llena con la canción;
      // con el ratón encima se abre (título, pausa y siguiente).
      readonly property bool esMusica: a.id === "musica"
      // 2.3 (maqueta): el círculo no crece nunca; al dejar el ratón un momento encima sale el globo
      // (qml/Globo.qml), un mini reproductor flotante. Fuera de la maqueta, se abre como en 2.2.
      readonly property bool globo: esMusica && mq
      readonly property bool mini: esMusica && (globo || !sobreAct.hovered)
      HoverHandler {     // sigue «encima» también sobre pausa y siguiente
        id: sobreAct
        onHoveredChanged: {
          if (!actividad.globo) return
          if (hovered) esperaGlobo.restart()
          else { esperaGlobo.stop(); barra.musica_encima(false) }
        }
      }
      Timer {
        id: esperaGlobo
        interval: 250
        onTriggered: { var p = actividad.mapToGlobal(actividad.width / 2, actividad.height / 2); barra.globo_musica(p.x, p.y) }
      }
      property real parteMusica: 0
      function medirMusica() {
        var c = barra.cancion, d = c.duracion || 0
        var p = Math.min(d, (c.posicion || 0) + (c.sonando && c.leido ? Date.now() / 1000 - c.leido : 0))
        parteMusica = d > 0 ? p / d : 0
      }
      Timer { interval: 1000; repeat: true; triggeredOnStart: true; running: actividad.hay && actividad.esMusica && barra.mover
              onTriggered: actividad.medirMusica() }
      readonly property bool mq: !!mod.tema.maqueta        // las medidas de la maqueta: chip de 40, círculo de 32
      width: hay ? filaAct.implicitWidth + (mini ? (mq ? 8 : 14) : 24) : 0
      Behavior on width { enabled: barra.mover; NumberAnimation { duration: 250; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0, 1, 1, 1] } }
      height: mod.alto
      visible: width > 1
      clip: true
      Accessible.role: Accessible.Button
      Accessible.name: (a.titulo || "") + (a.detalle ? ". " + a.detalle : "")
                       + (todas.length > 1 ? ". Y " + (todas.length - 1) + " más" : "") + ". Pulsar: abrir la isla"
      Accessible.onPressAction: abrir()
      function abrir() { var p = mapToGlobal(width / 2, height / 2); barra.abrir_isla(p.x, p.y) }
      Rectangle {
        anchors.centerIn: parent
        width: parent.width - (actividad.mq ? 0 : 4); height: actividad.mq ? (mod.tema.chipMq || 40) : Math.min(parent.height - 10, 32)
        radius: mod.tema.pixelado ? 0 : height / 2
        color: zact.containsMouse ? mod.c.encima : mod.velo(actividad.mq ? 0.1 : 0.08)
        border.width: actividad.a.tono === "aviso" || actividad.a.tono === "alerta" ? 1 : 0
        border.color: actividad.marca
        Behavior on border.color { ColorAnimation { duration: 200 } }
      }
      Row {
        id: filaAct
        anchors.verticalCenter: parent.verticalCenter
        x: actividad.mini ? (actividad.mq ? 4 : 7) : (actividad.mq ? 4 : 12)
        Behavior on x { enabled: barra.mover; NumberAnimation { duration: 250; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0, 1, 1, 1] } }
        spacing: actividad.mq ? 8 : 7
        Item {
          visible: true
          anchors.verticalCenter: parent.verticalCenter
          width: actividad.mq ? (mod.tema.circuloMq || 32) : 24; height: width
          Canvas {           // lo que lleva: un aro que se llena alrededor del icono
            id: aroAct
            visible: actividad.medida || actividad.esMusica
            anchors.fill: parent
            renderStrategy: Canvas.Cooperative
            onWidthChanged: requestPaint()
            readonly property real parte: Math.max(0, Math.min(1, actividad.esMusica ? actividad.parteMusica : (actividad.a.parte || 0)))
            readonly property color tinta: actividad.marca
            onParteChanged: requestPaint()
            onTintaChanged: requestPaint()
            onVisibleChanged: requestPaint()
            onPaint: {
              var x = getContext("2d")
              x.reset()
              x.lineWidth = 2
              x.lineCap = "round"
              x.strokeStyle = mod.c.tenue
              var m = width / 2
              x.globalAlpha = 0.3
              x.beginPath(); x.arc(m, m, m - 1, 0, 2 * Math.PI); x.stroke()
              x.globalAlpha = 1
              x.strokeStyle = tinta
              x.beginPath(); x.arc(m, m, m - 1, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * parte); x.stroke()
            }
          }
          // 2.2: con música, la portada es un disco redondo (recortado en barra.pyw: portada_disco) que
          // gira despacio mientras suena.
          Image {
            id: discoAct
            visible: actividad.esMusica && (actividad.a.disco || "") !== "" && status === Image.Ready
            anchors.centerIn: parent
            width: actividad.mq ? (mod.tema.portadaMq || 22) : 17; height: width
            sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
            source: actividad.esMusica ? (actividad.a.disco || "") : ""
            smooth: true; mipmap: true
            RotationAnimation on rotation {
              running: discoAct.visible && !!barra.cancion.sonando && barra.animar && barra.mover
              from: discoAct.rotation; to: discoAct.rotation + 360
              duration: 8000; loops: Animation.Infinite
            }
          }
          Image {
            id: imgAct
            visible: !discoAct.visible && (actividad.a.imagen || "") !== "" && status === Image.Ready
            anchors.centerIn: parent
            width: actividad.medida || actividad.esMusica ? 15 : 22; height: width
            sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
            source: actividad.a.imagen || ""
            fillMode: Image.PreserveAspectCrop
            smooth: true
          }
          Texto {
            visible: !imgAct.visible && !discoAct.visible
            anchors.centerIn: parent
            text: actividad.a.icono || ""
            font.family: "Segoe Fluent Icons"
            font.pixelSize: actividad.medida ? 11 : 14; font.variableAxes: ({ "opsz": (actividad.medida ? 11 : 14) >= 20 ? 36 : (actividad.medida ? 11 : 14) > 12 ? 10.5 : 8 })
            font.bold: false
            color: actividad.marca
          }
        }
        Row {             // la música: tres puntitos que laten, solo abierta
          visible: actividad.esMusica && !actividad.mini && !!barra.cancion.sonando
          anchors.verticalCenter: parent.verticalCenter
          height: 16
          spacing: 2
          Repeater {
            model: 3
            Rectangle {          // laten uno detrás de otro, sin parar (con la curva enfatizada)
              id: punto
              anchors.verticalCenter: parent.verticalCenter
              width: 3; height: 3
              radius: 1.5
              color: actividad.marca
              SequentialAnimation {
                running: punto.visible && barra.animar && barra.mover
                loops: Animation.Infinite
                onRunningChanged: if (!running) punto.height = 3
                PauseAnimation { duration: index * 180 }
                NumberAnimation { target: punto; property: "height"; to: 11; duration: 550; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0, 1, 1, 1] }
                NumberAnimation { target: punto; property: "height"; to: 3; duration: 550; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0, 1, 1, 1] }
                PauseAnimation { duration: (2 - index) * 180 }
              }
            }
          }
        }
        Texto {
          id: textoAct
          visible: !actividad.mini
          anchors.verticalCenter: parent.verticalCenter
          text: actividad.a.texto || ""
          width: Math.min(implicitWidth, 180)
          elide: Text.ElideRight
          font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 })
          font.bold: false
          // 2.2: entra deslizándose al abrirse y sube desde abajo cuando cambia (canción nueva...).
          transform: Translate { id: corrTexto }
          function entrar(dx, dy) {
            if (!barra.animar || !barra.mover) return
            corrTexto.x = dx; corrTexto.y = dy; textoAct.opacity = 0; animTexto.restart()
          }
          onVisibleChanged: if (visible) entrar(-8, 0)
          onTextChanged: if (visible) entrar(0, 8)
          ParallelAnimation {
            id: animTexto
            NumberAnimation { target: textoAct; property: "opacity"; to: 1; duration: 300 }
            NumberAnimation { target: corrTexto; properties: "x,y"; to: 0; duration: 250; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0, 1, 1, 1] }
          }
        }
        Row {             // abierta, con música: pausa y siguiente
          id: botonesAct
          visible: actividad.esMusica && !actividad.mini
          anchors.verticalCenter: parent.verticalCenter
          transform: Translate { id: corrBotones }
          onVisibleChanged: if (visible && barra.animar && barra.mover) { opacity = 0; corrBotones.x = -8; animBotones.restart() }
          SequentialAnimation {
            id: animBotones
            PauseAnimation { duration: 100 }
            ParallelAnimation {
              NumberAnimation { target: botonesAct; property: "opacity"; to: 1; duration: 300 }
              NumberAnimation { target: corrBotones; property: "x"; to: 0; duration: 250; easing.type: Easing.BezierSpline; easing.bezierCurve: [0, 0, 0, 1, 1, 1] }
            }
          }
          Repeater {
            model: [["pausa", barra.cancion.sonando ? "\uE769" : "\uE768", "Pausa o seguir"], ["siguiente", "\uE893", "Siguiente"]]
            Rectangle {
              width: 24; height: 24; radius: mod.tema.pixelado ? 0 : 12
              color: zbA.containsMouse ? mod.velo(0.16) : "transparent"
              Accessible.role: Accessible.Button; Accessible.name: modelData[2]
              Accessible.onPressAction: barra.accion(modelData[0])
              Texto { anchors.centerIn: parent; text: modelData[1]; font.family: "Segoe Fluent Icons"; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); font.bold: false }
              MouseArea { id: zbA; anchors.fill: parent; hoverEnabled: true; onClicked: barra.accion(modelData[0]) }
            }
          }
        }
        Row {             // un punto por cada una de las demás, de su color
          visible: actividad.todas.length > 1 && !actividad.mini
          anchors.verticalCenter: parent.verticalCenter
          spacing: 4
          Repeater {
            model: actividad.todas.slice(1, 5)
            Rectangle { width: 6; height: 6; radius: 3; color: actividad.tinta(modelData.tono) }
          }
        }
      }
      Aviso { texto: actividad.globo ? "" : actividad.todas.map(function(x) { return x.titulo }).join(" · ") + " · Clic: abrir"; fuente: zact }
      MouseArea {
        id: zact
        z: -1                    // debajo de pausa y siguiente
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onWheel: function(w) { if (actividad.a.id === "musica") barra.volumen_musica(w.angleDelta.y > 0 ? 5 : -5) }
        onClicked: function(e) {
          if (e.button === Qt.MiddleButton) { if (actividad.a.id === "musica") barra.accion("pausa") }
          else actividad.abrir()
        }
      }
    }
  }

  Component {
    id: reloj
    Grid {
    // Columnas justas: con alguna de más, Grid deja un hueco al final.
    columns: mod.v ? 1 : Math.max(1, (hora.visible ? 1 : 0) + (foco.visible ? 1 : 0) + (crono.visible ? 1 : 0) + (vivo.visible ? 1 : 0) + (progresoReloj.visible ? 1 : 0) + (botonAlertas.visible ? 1 : 0) + (botonAjustesSup.visible ? 1 : 0) + (etiquetasReloj.visible ? 1 : 0))
    verticalItemAlignment: Grid.AlignVCenter
    horizontalItemAlignment: Grid.AlignHCenter
    Item {             // modo concentración: una luna; clic para salir
      id: foco
      Accessible.role: Accessible.Button
      Accessible.name: "Modo concentración activo. Pulsar para salir"
      Accessible.onPressAction: barra.concentrarse(false)
      visible: barra.concentrado && !mod.tema.islaDinamica     // en la isla, es una actividad
      width: visible ? (mod.v ? mod.alto : 30) : 0
      height: visible ? (mod.v ? 30 : mod.alto) : 0
      Rectangle {
        anchors.centerIn: parent
        width: 26; height: 26
        radius: mod.tema.pixelado ? 0 : 13
        color: zf.containsMouse ? mod.c.encima : Qt.rgba(0, 0, 0, 0)
        border.width: 1
        border.color: mod.c.acento
        Texto {
          anchors.centerIn: parent
          text: ""
          font.family: "Segoe Fluent Icons"
          font.pixelSize: 13; font.variableAxes: ({ "opsz": 10.5 })
          font.bold: false
          color: mod.c.acento
        }
      }
      Aviso { texto: "Concentración: tiempo, medidores y música escondidos; solo avisos importantes · Clic: salir"; fuente: zf }
      MouseArea { id: zf; anchors.fill: parent; hoverEnabled: true; onClicked: barra.concentrarse(false) }
    }
    Item {             // el temporizador en marcha: clic para quitarlo
      id: crono
      Accessible.role: Accessible.Button
      Accessible.name: (crono.c.fase === "descanso" ? "Descanso: " : "Temporizador: ") + (crono.c.texto || "") + ". Pulsar para quitarlo"
      Accessible.onPressAction: barra.parar_cuenta()
      readonly property var c: barra.cuenta
      visible: !!c.texto && !mod.tema.islaDinamica && !hora.conAro
      width: visible ? (mod.v ? mod.alto : cronoFila.implicitWidth + 22) : 0
      height: visible ? (mod.v ? 34 : mod.alto) : 0
      Rectangle {
        anchors.centerIn: parent
        width: parent.width - 4; height: Math.min(parent.height - 12, 26)
        radius: mod.tema.pixelado ? 0 : height / 2
        color: crono.c.hecho ? mod.c.acento : zc.containsMouse ? mod.c.encima : mod.velo(0.08)
        border.width: 1
        // El mismo color que el anillo del reloj: trabajo, el acento; descanso, el segundo acento del tema.
        readonly property color marca: crono.c.fase === "descanso" ? mod.c.acento2 : (mod.c.acento_grafico || mod.c.acento)
        border.color: marca
        Rectangle {      // lo que ya ha pasado
          visible: !crono.c.hecho
          x: 1; y: parent.height - 3; height: 2
          width: Math.max(0, (parent.width - 2) * (crono.c.parte || 0))
          color: parent.marca
        }
        SequentialAnimation on opacity {
          running: !!crono.c.hecho
          loops: Animation.Infinite
          NumberAnimation { to: 0.45; duration: 450 }
          NumberAnimation { to: 1; duration: 450 }
        }
        Row {
          id: cronoFila
          anchors.centerIn: parent
          spacing: 4
          Texto { visible: !mod.v; text: crono.c.pomodoro ? (crono.c.fase === "descanso" ? "☕" : "🍅") : "⏱"; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); font.bold: false }
          Texto { text: crono.c.texto || ""; font.pixelSize: mod.v ? 10 : 12; font.variableAxes: ({ "opsz": (mod.v ? 10 : 12) >= 20 ? 36 : (mod.v ? 10 : 12) > 12 ? 10.5 : 8 }); color: crono.c.hecho ? "#FFFFFF" : mod.c.texto }
        }
      }
      Aviso { texto: (crono.c.hecho ? "Hecho" : crono.c.fase === "descanso" ? "Descanso" : "Temporizador") + " · Clic: quitar"; fuente: zc }
      MouseArea { id: zc; anchors.fill: parent; hoverEnabled: true; onClicked: barra.parar_cuenta() }
    }
    // Reloj vivo: lo que se está descargando o copiando (el progreso que el programa pone en su botón):
    // su icono dentro de un aro que se llena; con varios, el que va más despacio.
    Item {
      id: progresoReloj
      readonly property var p: barra.progresoReloj
      visible: !!mod.tema.relojVivo && !mod.v && !!p.estado && !mod.tema.islaDinamica
      width: visible ? 34 : 0
      height: mod.alto
      Accessible.role: Accessible.ProgressBar
      Accessible.name: (p.nombre || "") + (p.estado === "indeterminado" ? ", trabajando" : ", " + (p.valor || 0) + " %")
      Canvas {
        id: aro
        anchors.centerIn: parent
        width: 28; height: 28
        renderStrategy: Canvas.Cooperative
        readonly property real parte: progresoReloj.p.estado === "indeterminado" ? 0.3 : Math.max(0, Math.min(100, progresoReloj.p.valor || 0)) / 100
        readonly property color tinta: progresoReloj.p.estado === "error" ? (mod.c.alerta || "#E5484D")
                                       : progresoReloj.p.estado === "pausa" ? (mod.c.atencion || "#E8912D") : (mod.c.acento_grafico || mod.c.acento)
        onParteChanged: requestPaint()
        onTintaChanged: requestPaint()
        onVisibleChanged: requestPaint()
        onPaint: {
          var x = getContext("2d")
          x.reset()
          x.lineWidth = 2.5
          x.lineCap = "round"
          x.strokeStyle = mod.c.tenue
          x.globalAlpha = 0.3
          x.beginPath(); x.arc(14, 14, 12, 0, 2 * Math.PI); x.stroke()
          x.globalAlpha = 1
          x.strokeStyle = tinta
          x.beginPath(); x.arc(14, 14, 12, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * parte); x.stroke()
        }
        RotationAnimation on rotation {
          running: progresoReloj.visible && progresoReloj.p.estado === "indeterminado" && barra.mover
          from: 0; to: 360; duration: 1400; loops: Animation.Infinite
        }
      }
      Image {
        anchors.centerIn: parent
        width: 16; height: 16
        sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
        source: progresoReloj.p.icono || ""
      }
      Aviso { texto: (progresoReloj.p.nombre || "") + " · " + (progresoReloj.p.estado === "indeterminado" ? "trabajando"
                     : (progresoReloj.p.valor || 0) + " %" + (progresoReloj.p.estado === "pausa" ? " (en pausa)" : progresoReloj.p.estado === "error" ? " (con error)" : ""))
                     + (progresoReloj.p.mas ? " · y " + progresoReloj.p.mas + " más" : "") + " · Clic: ir"; fuente: zpr }
      MouseArea { id: zpr; anchors.fill: parent; hoverEnabled: true; onClicked: barra.ir_al_progreso() }
    }
    // Reloj vivo (Funciones → En el reloj): junto a la hora, el aviso que antes salía en la isla (su icono, el
    // texto y hasta dos botones) y, sin aviso y con música sonando, la carátula con cuatro barritas del
    // visualizador. Crece y se recoge; con el ratón encima no se va (barra.aviso_reloj_encima).
    Item {
      id: vivo
      readonly property var a: barra.avisoReloj
      readonly property bool conAviso: !!mod.tema.relojVivo && !mod.tema.esSuperior && !mod.v && !!a.titulo
      readonly property bool conMusica: !!mod.tema.relojVivo && !mod.tema.esSuperior && !mod.v && !conAviso && !barra.concentrado && !mod.tema.islaDinamica
                                        && (!!barra.cancion.sonando || sobreVivo.hovered) && !!barra.cancion.titulo
      readonly property real natural: conAviso ? filaAviso.implicitWidth + 26 : conMusica ? filaMusica.implicitWidth + 18 : 0
      width: natural
      Behavior on width { enabled: barra.mover; NumberAnimation { duration: 240; easing.type: Easing.OutCubic } }
      height: mod.alto
      visible: width > 1
      clip: true
      Accessible.role: conAviso ? Accessible.AlertMessage : Accessible.Button
      Accessible.name: conAviso ? a.titulo + (a.detalle ? ". " + a.detalle : "")
                       : (barra.cancion.titulo || "") + (barra.cancion.artista ? ", " + barra.cancion.artista : "") + ". Pausa"
      Accessible.onPressAction: vivo.conAviso ? barra.pulsar_aviso_reloj(-1) : barra.accion("pausa")
      readonly property color marca: conAviso ? a.color : mod.c.tenue
      Rectangle {
        id: pildora
        anchors.centerIn: parent
        width: parent.width - 4; height: Math.min(parent.height - 10, 32)
        radius: mod.tema.pixelado ? 0 : height / 2
        // Dentro de una cápsula ya hay velo: sin otro debajo, salvo al pasar el ratón.
        color: zv.containsMouse ? mod.c.encima : mod.tema.capsulas && (mod.tema.forma !== "islas" || !!mod.tema.dock) ? "transparent" : mod.velo(0.08)
        border.width: vivo.conAviso ? 1 : 0
        border.color: vivo.marca
        Behavior on border.color { ColorAnimation { duration: 200 } }
        Rectangle {        // lo que le queda al aviso
          id: queda
          visible: vivo.conAviso && (vivo.a.dura || 0) > 0
          x: pildora.radius; y: parent.height - 3; height: 2
          property real parte: 1
          width: Math.max(0, (parent.width - 2 * pildora.radius) * parte)
          color: vivo.marca
          opacity: 0.8
          NumberAnimation on parte { id: gasta; running: false; from: 1; to: 0; duration: Math.max(1, vivo.a.dura || 1) }
        }
      }
      readonly property int n: a.n || 0
      onNChanged: { if (conAviso && (a.dura || 0) > 0) gasta.restart(); else gasta.stop() }
      Row {
        id: filaAviso
        visible: vivo.conAviso
        anchors.verticalCenter: parent.verticalCenter
        x: 13
        spacing: 8
        Image {
          visible: (vivo.a.imagen || "") !== ""
          anchors.verticalCenter: parent.verticalCenter
          width: 20; height: 20
          sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
          source: vivo.a.imagen || ""
          smooth: true
        }
        Texto {
          visible: (vivo.a.imagen || "") === "" && (vivo.a.icono || "") !== ""
          anchors.verticalCenter: parent.verticalCenter
          text: vivo.a.icono || ""
          font.family: "Segoe Fluent Icons"
          font.pixelSize: 15; font.variableAxes: ({ "opsz": 10.5 })
          font.bold: false
          color: vivo.marca
        }
        Column {
          anchors.verticalCenter: parent.verticalCenter
          Texto {
            text: vivo.a.titulo || ""
            width: Math.min(implicitWidth, 220)
            elide: Text.ElideRight
            font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 })
            font.bold: true
          }
          Texto {
            visible: text !== ""
            text: vivo.a.detalle || ""
            width: Math.min(implicitWidth, 220)
            elide: Text.ElideRight
            font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 })
            font.bold: false
            color: mod.c.tenue
          }
        }
        Repeater {
          model: vivo.a.acciones || []
          Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: textoAccion.implicitWidth + 18; height: 22
            radius: mod.tema.pixelado ? 0 : 11
            color: index === 0 ? vivo.marca : za.containsMouse ? mod.c.encima : mod.velo(0.12)
            Accessible.role: Accessible.Button
            Accessible.name: modelData
            Accessible.onPressAction: barra.pulsar_aviso_reloj(index)
            Texto {
              id: textoAccion
              anchors.centerIn: parent
              text: modelData
              font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 })
              font.bold: true
              color: index === 0 ? (Tono.sobre(vivo.marca)) : mod.c.texto
            }
            MouseArea { id: za; anchors.fill: parent; hoverEnabled: true; onClicked: barra.pulsar_aviso_reloj(index) }
          }
        }
      }
      Row {
        id: filaMusica
        visible: vivo.conMusica
        anchors.verticalCenter: parent.verticalCenter
        x: 9
        spacing: 7
        Image {
          visible: (barra.cancion.portada || "") !== ""
          anchors.verticalCenter: parent.verticalCenter
          width: 22; height: 22
          sourceSize: Qt.size(Math.round(width * Screen.devicePixelRatio), Math.round(height * Screen.devicePixelRatio))
          source: barra.cancion.portada || ""
          fillMode: Image.PreserveAspectCrop
          smooth: true
        }
        Row {           // cuatro barritas que se mueven despacio (4 veces por segundo) mientras suena
          visible: !vivo.sobre
          anchors.verticalCenter: parent.verticalCenter
          spacing: 2
          Repeater {
            model: 4
            Rectangle {
              readonly property var pasos: [[0.55, 0.9, 0.4, 0.7], [0.8, 0.5, 0.75, 0.45], [0.4, 0.7, 0.95, 0.6], [0.7, 0.35, 0.6, 0.9]]
              readonly property real nivel: pasos[vivo.fase % 4][index]
              anchors.bottom: parent.bottom
              width: 3
              height: Math.max(3, Math.round(16 * Math.min(1, nivel)))
              radius: 1.5
              color: mod.c.acento_grafico || mod.c.acento
            }
          }
        }
        // Con el ratón encima: el título, lo que lleva sonando y anterior, pausa y siguiente.
        Column {
          visible: vivo.sobre
          anchors.verticalCenter: parent.verticalCenter
          width: Math.min(170, Math.max(tituloM.implicitWidth, artistaM.implicitWidth, 90))
          spacing: 1
          Texto { id: tituloM; width: parent.width; elide: Text.ElideRight; text: barra.cancion.titulo || ""; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); font.bold: true }
          Item {
            width: parent.width; height: 12
            Texto { id: artistaM; anchors.left: parent.left; width: parent.width - tiempoM.implicitWidth - 6; elide: Text.ElideRight
                    text: barra.cancion.artista || ""; font.pixelSize: 10; font.variableAxes: ({ "opsz": 8 }); font.bold: false; color: mod.c.tenue }
            Texto { id: tiempoM; anchors.right: parent.right; visible: vivo.duracion > 0; font.pixelSize: 10; font.variableAxes: ({ "opsz": 8 }); font.bold: false; color: mod.c.tenue
                    text: vivo.minutos(vivo.posicion) + " / " + vivo.minutos(vivo.duracion) }
          }
          Rectangle {
            visible: vivo.duracion > 0
            width: parent.width; height: 2; radius: 1
            color: mod.velo(0.18)
            Rectangle { width: parent.width * Math.min(1, vivo.posicion / Math.max(1, vivo.duracion)); height: 2; radius: 1; color: mod.c.acento_grafico || mod.c.acento }
          }
        }
        Row {
          visible: vivo.sobre
          anchors.verticalCenter: parent.verticalCenter
          spacing: 0
          Repeater {
            model: [["anterior", "\uE892", "Anterior"], ["pausa", barra.cancion.sonando ? "\uE769" : "\uE768", "Pausa o seguir"], ["siguiente", "\uE893", "Siguiente"]]
            Rectangle {
              width: 24; height: 24; radius: mod.tema.pixelado ? 0 : 12
              color: zbm.containsMouse ? mod.velo(0.16) : "transparent"
              Accessible.role: Accessible.Button; Accessible.name: modelData[2]
              Accessible.onPressAction: barra.accion(modelData[0])
              Texto { anchors.centerIn: parent; text: modelData[1]; font.family: "Segoe Fluent Icons"; font.pixelSize: 11; font.variableAxes: ({ "opsz": 8 }); font.bold: false }
              MouseArea { id: zbm; anchors.fill: parent; hoverEnabled: true; onClicked: barra.accion(modelData[0]) }
            }
          }
        }
      }
      // Lo que lleva sonando: se calcula aquí desde la última lectura (barra/musica.py no avisa cada segundo).
      property real posicion: 0
      readonly property real duracion: barra.cancion.duracion || 0
      function minutos(s) { s = Math.max(0, Math.round(s)); return Math.floor(s / 60) + ":" + ("0" + s % 60).slice(-2) }
      function calcular() {
        var c = barra.cancion
        posicion = Math.min(duracion, (c.posicion || 0) + (c.sonando && c.leido ? Date.now() / 1000 - c.leido : 0))
      }
      property int fase: 0
      Timer { interval: 250; repeat: true; running: vivo.conMusica && !vivo.sobre && barra.mover && !!barra.cancion.sonando
              onTriggered: vivo.fase++ }
      Timer { interval: 1000; repeat: true; triggeredOnStart: true; running: vivo.conMusica && vivo.sobre; onTriggered: vivo.calcular() }
      readonly property bool sobre: sobreVivo.hovered
      // Un HoverHandler y no el MouseArea: sigue «encima» también sobre los botones del aviso.
      HoverHandler {
        id: sobreVivo
        onHoveredChanged: {
          barra.aviso_reloj_encima(hovered)
          if (hovered) gasta.pause(); else gasta.resume()
        }
      }
      Aviso { texto: vivo.conAviso ? "" : "Clic: pausa · Rueda: volumen del reproductor"; fuente: zv }
      MouseArea {
        id: zv
        z: -1                    // debajo de los botones del aviso
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onWheel: function(w) { if (vivo.conMusica) barra.volumen_musica(w.angleDelta.y > 0 ? 5 : -5) }
        onClicked: function(e) {
          if (!vivo.conAviso) { barra.accion("pausa"); return }
          if (e.button === Qt.MiddleButton) barra.cerrar_aviso_reloj()
          else barra.pulsar_aviso_reloj(-1)
        }
      }
    }
    Boton {
      tema: mod.tema
      alto: mod.alto
      colores: mod.c
      id: hora
      abierto: (barra.abiertos || []).indexOf("calendario") >= 0
      function reloj() { return barra.horaFija ? new Date(barra.horaFija) : new Date() }
      property date ahora: reloj()
      nombre: Qt.formatTime(ahora, "H:mm") + ", " + ahora.toLocaleDateString(Qt.locale(), Locale.LongFormat)
      // El estilo de la hora (Menú → Widgets → Hora y fecha); «tema» deja el de cada tema.
      readonly property string estilo: mod.tema.hora || "tema"
      readonly property bool doble: estilo === "windows"
                                    || ((estilo === "tema" || estilo === "segundos") && mod.tema.relojDoble && !mod.tema.compacto)
      readonly property bool conFecha: !!mod.tema.fecha
      readonly property string formatoHora: estilo === "windows" ? "H:mm"
                                            : estilo === "segundos" ? mod.tema.reloj.replace(/mm$/, "mm:ss") : mod.tema.reloj
      readonly property string formatoFecha: ({ windows: "dd/MM/yyyy", una_linea: "ddd d MMM", pastilla: "ddd d" })[estilo]
                                             || mod.tema.fecha
      // Con el anillo mostrando el número del día, la fecha no lo repite: «jue. · enero» en vez de
      // «jue. 15 ene.» (con la cuenta atrás en el anillo, vuelve la fecha entera).
      readonly property string formatoSinDia: conAro && !barra.cuenta.texto && /(^|[^d])d{1,2}([^d]|$)/.test(formatoFecha)
                                              ? (/ddd/.test(formatoFecha) ? "ddd · MMMM" : "MMMM yyyy") : formatoFecha
      readonly property string letra: estilo === "windows" ? "Segoe UI Variable Text" : mod.tema.fuente
      readonly property color acento: mod.c.acento
      readonly property color tinta: estilo === "pastilla" ? (Tono.sobre(acento)) : mod.c.texto
      // En vertical, un texto de dos líneas; en horizontal, la hora grande y en negrita
      // y la fecha debajo (o al lado), las dos a la medida del alto de la barra.
      readonly property real f: Math.max(0.8, Math.min(1.4, mod.alto / 46))
      // El anillo del día (2.1): a la izquierda de la hora, un círculo con el número del día; con el
      // temporizador o el pomodoro, una cuenta atrás con los minutos que quedan dentro.
      readonly property bool conAro: !!mod.tema.anilloReloj && !mod.v && estilo !== "pastilla" && estilo !== "windows"
      alineado: Text.AlignHCenter
      texto: !mod.v ? "" : Qt.formatTime(ahora, "HH:mm") + (!mod.tema.fecha ? ""
             : "
" + ahora.toLocaleDateString(Qt.locale(), mod.tema.compacto || mod.tema.pixelado || mod.alto < 56 ? "d/M" : "d MMM"))
      tam: 13            // en vertical, también legible (antes podía bajar con el tema)
      // Con avisos sin ver, sitio para su globo a la derecha: así no tapa la hora.
      readonly property real hueco: sinVer.visible ? sinVer.width - 4 : 0
      ancho: mod.v ? mod.alto : cara.implicitWidth + hueco + (estilo === "pastilla" ? 28 : mod.tema.compacto ? 14 : 24)
      Rectangle {        // En pastilla: la hora sobre el color de acento
        visible: hora.estilo === "pastilla" && !mod.v
        anchors.centerIn: parent
        width: parent.width - 8; height: Math.min(parent.height - 12, Math.round(30 * hora.f))
        radius: mod.tema.pixelado ? 0 : height / 2
        color: hora.encima ? Qt.lighter(mod.c.acento, 1.12) : mod.c.acento
        Behavior on color { ColorAnimation { duration: 120 } }
      }
      // En vertical, con el temporizador o el pomodoro en marcha (Funciones → «Anillo junto a la hora»): un
      // contorno con la forma del botón que se gasta en el sentido de las agujas desde arriba.
      // Trabajo, color de acento; descanso, el segundo acento del tema. Se repinta una vez por segundo.
      Canvas {
        id: anillo
        readonly property var c: barra.cuenta
        visible: !!mod.tema.anilloReloj && !!c.texto && mod.v      // en horizontal, el anillo del día (aroDia)
        anchors { fill: parent; topMargin: mod.tema.compacto ? 2 : 4; bottomMargin: mod.tema.compacto ? 2 : 4 }
        renderStrategy: Canvas.Cooperative
        readonly property real queda: c.hecho ? 1 : Math.max(0, Math.min(1, 1 - (c.parte || 0)))
        readonly property color tinta: c.fase === "descanso" ? mod.c.acento2 : (mod.c.acento_grafico || mod.c.acento)
        readonly property real radio: Math.min(Math.max(mod.tema.radio, mod.tema.radioBoton), 8)
        onQuedaChanged: requestPaint()
        onTintaChanged: requestPaint()
        onVisibleChanged: requestPaint()
        onWidthChanged: requestPaint()
        onHeightChanged: requestPaint()
        // Los tramos del contorno, desde arriba en el centro y en el sentido de las agujas:
        // rectas [x0, y0, x1, y1] y esquinas [cx, cy, r, ángulo inicial, ángulo final].
        function tramos(w, h, g, r) {
          var P = Math.PI
          return [["l", w / 2, g, w - g - r, g], ["a", w - g - r, g + r, r, -P / 2, 0],
                  ["l", w - g, g + r, w - g, h - g - r], ["a", w - g - r, h - g - r, r, 0, P / 2],
                  ["l", w - g - r, h - g, g + r, h - g], ["a", g + r, h - g - r, r, P / 2, P],
                  ["l", g, h - g - r, g, g + r], ["a", g + r, g + r, r, P, 3 * P / 2],
                  ["l", g + r, g, w / 2, g]]
        }
        function largo(t) { return t[0] === "l" ? Math.abs(t[3] - t[1]) + Math.abs(t[4] - t[2]) : t[3] * Math.abs(t[5] - t[4]) }
        // Pinta el contorno entre las distancias `desde` y `hasta` (en píxeles, desde arriba).
        function trazo(x, ts, desde, hasta) {
          var pos = 0
          x.beginPath()
          for (var i = 0; i < ts.length; i++) {
            var t = ts[i], n = largo(t)
            var a = Math.max(desde, pos), b = Math.min(hasta, pos + n)
            if (n > 0 && b > a) {
              var p0 = (a - pos) / n, p1 = (b - pos) / n
              if (t[0] === "l") {
                x.moveTo(t[1] + (t[3] - t[1]) * p0, t[2] + (t[4] - t[2]) * p0)
                x.lineTo(t[1] + (t[3] - t[1]) * p1, t[2] + (t[4] - t[2]) * p1)
              } else {
                var a0 = t[4] + (t[5] - t[4]) * p0
                x.moveTo(t[1] + Math.cos(a0) * t[3], t[2] + Math.sin(a0) * t[3])
                x.arc(t[1], t[2], t[3], a0, t[4] + (t[5] - t[4]) * p1, false)
              }
            }
            pos += n
          }
          x.stroke()
        }
        onPaint: {
          var x = getContext("2d")
          x.reset()
          if (!visible || width < 8 || height < 8) return
          var grosor = mod.tema.compacto ? 1.5 : 2, g = grosor / 2
          var r = mod.tema.pixelado ? 0 : Math.min(radio, (height - grosor) / 2, (width - grosor) / 2)
          var ts = tramos(width, height, g, r), total = 0
          for (var i = 0; i < ts.length; i++) total += largo(ts[i])
          x.lineWidth = grosor
          x.lineCap = mod.tema.pixelado ? "butt" : "round"
          x.strokeStyle = tinta
          x.globalAlpha = 0.22               // el carril: todo el contorno, tenue
          trazo(x, ts, 0, total)
          x.globalAlpha = 1                  // lo que queda: del punto de ahora hasta arriba
          if (queda > 0) trazo(x, ts, total * (1 - queda), total)
        }
      }
      Row {              // la hora con la fecha, centradas
        id: cara
        visible: !mod.v
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: -hora.hueco / 2
        spacing: aroDia.visible ? Math.round(8 * hora.f) : 0
      Item {
        id: aroDia
        readonly property var c: barra.cuenta
        readonly property bool cuenta: !!c.texto
        visible: hora.conAro
        anchors.verticalCenter: parent.verticalCenter
        width: visible ? Math.round(28 * hora.f) : 0
        height: width
        Accessible.role: cuenta ? Accessible.Button : Accessible.StaticText
        Accessible.name: cuenta ? (c.fase === "descanso" ? "Descanso: " : "Temporizador: ") + (c.texto || "") + ". Pulsar para quitarlo"
                                : "Día " + hora.ahora.getDate()
        Accessible.onPressAction: if (cuenta) barra.parar_cuenta()
        readonly property real queda: c.hecho ? 1 : Math.max(0, Math.min(1, 1 - (c.parte || 0)))
        readonly property color tinta: c.fase === "descanso" ? mod.c.acento2 : (mod.c.acento_grafico || mod.c.acento)
        // Dentro: el día o, con la cuenta en marcha, los minutos que quedan (los segundos en el último).
        readonly property string dentro: {
          if (!cuenta) return "" + hora.ahora.getDate()
          if (c.hecho) return "\u2713"
          var p = (c.texto || "").split(":").map(function(x) { return parseInt(x, 10) || 0 })
          if (p.length >= 3) return p[0] + "h"
          if (p.length === 2) return p[0] > 0 ? "" + (p[0] + (p[1] > 0 ? 1 : 0)) : "" + p[1]
          return c.texto || ""
        }
        onQuedaChanged: aroCanvas.requestPaint()
        onTintaChanged: aroCanvas.requestPaint()
        onCuentaChanged: aroCanvas.requestPaint()
        onWidthChanged: aroCanvas.requestPaint()
        Canvas {
          id: aroCanvas
          anchors.fill: parent
          renderStrategy: Canvas.Cooperative
          onPaint: {
            var x = getContext("2d")
            x.reset()
            var w = width, g = Math.max(2.5, w / 10), r = (w - g) / 2
            if (r <= 0) return          // oculto (barra de lado): ancho 0 y un radio negativo
            x.lineWidth = g
            x.lineCap = mod.tema.pixelado ? "butt" : "round"
            x.strokeStyle = mod.c.texto
            x.globalAlpha = aroDia.cuenta ? 0.16 : 0.3      // el carril
            x.beginPath(); x.arc(w / 2, w / 2, r, 0, 2 * Math.PI); x.stroke()
            if (!aroDia.cuenta) return
            x.globalAlpha = 1
            x.strokeStyle = aroDia.tinta
            x.beginPath(); x.arc(w / 2, w / 2, r, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * aroDia.queda); x.stroke()
          }
        }
        Text {
          anchors.centerIn: parent
          text: aroDia.dentro
          color: mod.c.texto
          font.family: "Segoe UI Variable Text"
          font.bold: true
          font.features: { "tnum": 1 }
          font.pixelSize: Math.round((aroDia.dentro.length > 2 ? 9 : 11) * hora.f); font.variableAxes: ({ "opsz": (Math.round((aroDia.dentro.length > 2 ? 9 : 11) * hora.f)) >= 20 ? 36 : (Math.round((aroDia.dentro.length > 2 ? 9 : 11) * hora.f)) > 12 ? 10.5 : 8 })
        }
        SequentialAnimation on opacity {
          running: !!aroDia.c.hecho
          loops: Animation.Infinite
          NumberAnimation { to: 0.45; duration: 450 }
          NumberAnimation { to: 1; duration: 450 }
        }
        Aviso { texto: aroDia.cuenta ? (aroDia.c.hecho ? "Hecho" : aroDia.c.fase === "descanso" ? "Descanso" : "Temporizador")
                                        + " · " + (aroDia.c.texto || "") + " · Clic: quitar" : ""; fuente: zAro }
        MouseArea {
          id: zAro
          anchors.fill: parent
          enabled: aroDia.cuenta
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: barra.parar_cuenta()
        }
      }
      Grid {
        id: esfera
        anchors.verticalCenter: parent.verticalCenter
        columns: hora.doble ? 1 : 2
        columnSpacing: Math.round((hora.estilo === "una_linea" ? 6 : 8) * hora.f)
        rowSpacing: hora.estilo === "windows" ? 0 : Math.round(-3 * hora.f)
        horizontalItemAlignment: hora.estilo === "windows" ? Grid.AlignRight : hora.doble ? Grid.AlignHCenter : Grid.AlignLeft
        verticalItemAlignment: Grid.AlignVCenter
        Texto {
          id: cifrasHora
          text: Qt.formatTime(hora.ahora, hora.formatoHora)
          color: hora.tinta
          font.family: hora.letra
          font.bold: hora.estilo !== "windows" || !!mod.tema.maqueta      // la maqueta: la hora en negrita
          // Cifras del mismo ancho: la píldora no cambia de tamaño cada minuto.
          font.features: { "tnum": 1 }
          // En temas con un fondo muy dibujado (bosque), una sombra suave para que se lea.
          style: mod.tema.sombraReloj && hora.estilo !== "pastilla" ? Text.Raised : Text.Normal
          styleColor: "#B0000000"
          // Nunca menos de 14 px (en los formatos compactos bajaba a 11): se lee de un vistazo.
          font.pixelSize: Math.max(hora.doble ? 13 : 14, Math.round((hora.estilo === "windows" ? 12
                                      : hora.estilo === "una_linea" || hora.estilo === "pastilla" ? Math.max(14, mod.tema.tamano + 1)
                                      : hora.doble ? Math.max(16, mod.tema.tamano + 3) : Math.max(15, mod.tema.tamano + 2)) * hora.f))
        }
        Texto {
          visible: hora.conFecha
          text: (hora.estilo === "una_linea" ? "· " : "")
                + hora.ahora.toLocaleDateString(Qt.locale(), hora.formatoSinDia)
          // La fecha, un paso por debajo de la hora: en el color tenue del tema (en pastilla, sobre el acento).
          color: hora.estilo === "pastilla" || hora.estilo === "windows" ? hora.tinta : mod.c.tenue
          // La maqueta: la fecha, más pequeña y algo tenue; sobre un paisaje (Pixel, Bosque...), entera, que se lea.
          opacity: mod.tema.maqueta && !mod.tema.fondoUrl ? 0.75 : 1
          font.features: { "tnum": 1 }
          style: mod.tema.sombraReloj && hora.estilo !== "pastilla" ? Text.Raised : Text.Normal
          styleColor: "#B0000000"
          font.family: hora.letra
          font.bold: false
          // La fecha, al menos 12 px (bajaba a 10). El tamaño, aparte: el eje de la letra lo lee sin
          // pasar por `font` (si no, en vertical, bucle de enlaces en Texto._opsz).
          readonly property real tamF: mod.tema.maqueta ? 11 : mod.tema.esSuperior ? 12 : Math.max(hora.doble ? 11 : 12, Math.round((hora.estilo === "windows" ? 12
                                      : Math.max(13, mod.tema.tamano)) * hora.f))
          font.pixelSize: tamF
          _opsz: tamF >= 20 ? 36 : tamF > 12 ? 10.5 : 8
        }
      }
      }
      // En la barra superior DMS, el reloj ya vive en la píldora central; aquí van Campana, Modos y Ajustes.
      visible: !mod.tema.esSuperior
      ayuda: ahora.toLocaleDateString(Qt.locale(), Locale.LongFormat) + "\nClic: calendario · Clic central: notificaciones"
      onPulsado: function(b) {
        if (b === Qt.RightButton) barra.menu()
        else if (b === Qt.MiddleButton) barra.accion("avisos")
        else { var p = hora.mapToGlobal(hora.width / 2, hora.height / 2); barra.calendario(p.x, p.y) }
      }
      Timer { interval: 1000; running: hora.visible && !barra.horaFija; repeat: true; onTriggered: hora.ahora = hora.reloj() }
      // Reloj vivo (modo clásico): los avisos que te perdiste en un número sobre la hora.
      Rectangle {
        id: sinVer
        readonly property int n: barra.historial.sinVer
        visible: !!mod.tema.relojVivo && !mod.tema.esSuperior && n > 0 && !mod.v
        // En la esquina de arriba a la derecha, junto a la hora (Modulo: hora.hueco le deja sitio).
        // Dentro de la hora, a la altura de su parte de arriba (antes asomaba por la esquina de la cápsula).
        // A la altura de las cifras de la hora, centrado con ellas (antes iba al borde de arriba de la
        // esfera y, con la letra grande, se pegaba al filo del dock).
        anchors { right: parent.right; rightMargin: 6 }
        y: Math.max(4, Math.round(cara.y + esfera.y + cifrasHora.y + (cifrasHora.height - height) / 2))
        width: Math.max(16, numSinVer.implicitWidth + 8); height: 16
        radius: mod.tema.pixelado ? 0 : height / 2
        color: mod.c.acento_grafico || mod.c.acento
        Accessible.role: Accessible.Button
        Accessible.name: n + (n === 1 ? " aviso sin ver" : " avisos sin ver")
        Accessible.onPressAction: { var p = sinVer.mapToGlobal(width / 2, height / 2); barra.avisos_en(p.x, p.y) }
        Text {
          id: numSinVer
          anchors.centerIn: parent
          text: sinVer.n > 9 ? "9+" : sinVer.n
          color: Tono.sobre(sinVer.color)
          font.family: "Segoe UI Variable Text"; font.pixelSize: 9; font.variableAxes: ({ "opsz": 8 }); font.bold: true
        }
        MouseArea {
          anchors.fill: parent; anchors.margins: -3
          cursorShape: Qt.PointingHandCursor
          onClicked: { var p = sinVer.mapToGlobal(sinVer.width / 2, sinVer.height / 2); barra.avisos_en(p.x, p.y) }
        }
      }
    }
    // Campana de Centro de Alertas (siempre accesible en la barra superior v3.1, con péndulo animado v3.2)
    Item {
      id: botonAlertas
      visible: !!mod.tema.esSuperior && !mod.v
      readonly property int n: barra.historial.sinVer
      property int prevN: 0
      onNChanged: {
        if (n > prevN && barra.animar) { animCampana.restart(); animBadgePop.restart() }
        prevN = n
      }
      Component.onCompleted: prevN = n
      readonly property bool abierto: (barra.abiertos || []).indexOf("lista_avisos") >= 0
      width: visible ? (n > 0 ? 54 : 32) : 0
      height: visible ? mod.alto : 0
      Rectangle {
        anchors { fill: parent; topMargin: 5; bottomMargin: 5 }
        radius: mod.tema.pixelado ? 0 : height / 2
        readonly property color acc: Qt.lighter(mod.c.acento_grafico || mod.c.acento, 1.0)
        color: botonAlertas.abierto ? Qt.rgba(acc.r, acc.g, acc.b, 0.25)
               : zAl.containsMouse ? mod.c.encima : "transparent"
        Behavior on color { enabled: barra.animar; ColorAnimation { duration: 180 } }
      }
      Row {
        anchors.centerIn: parent
        spacing: 4
        Texto {
          id: iconoCampana
          anchors.verticalCenter: parent.verticalCenter
          text: "\uEA8F"
          font.family: "Segoe Fluent Icons"
          font.pixelSize: 13; _opsz: 10.5; font.bold: false
          color: mod.c.texto
          transformOrigin: Item.Top
          SequentialAnimation on rotation {
            id: animCampana
            running: false
            NumberAnimation { to: 20; duration: 95; easing.type: Easing.OutQuad }
            NumberAnimation { to: -16; duration: 105; easing.type: Easing.InOutQuad }
            NumberAnimation { to: 11; duration: 95; easing.type: Easing.InOutQuad }
            NumberAnimation { to: -6; duration: 85; easing.type: Easing.InOutQuad }
            NumberAnimation { to: 0; duration: 80; easing.type: Easing.OutQuad }
          }
        }
        Rectangle {
          id: badgeCampana
          visible: botonAlertas.n > 0
          anchors.verticalCenter: parent.verticalCenter
          width: Math.max(20, tAl.implicitWidth + 10); height: 20
          radius: mod.tema.pixelado ? 0 : 10
          color: mod.c.acento_grafico || mod.c.acento
          SequentialAnimation on scale {
            id: animBadgePop
            running: false
            NumberAnimation { to: 1.35; duration: 120; easing.type: Easing.OutBack }
            NumberAnimation { to: 1.0; duration: 160; easing.type: Easing.OutCubic }
          }
          Text {
            id: tAl
            anchors.centerIn: parent
            text: botonAlertas.n > 9 ? "9+" : botonAlertas.n
            color: Tono.sobre(parent.color)
            font.family: "Segoe UI Variable Text"; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); font.bold: true
          }
        }
      }
      Aviso { texto: botonAlertas.n > 0 ? "Centro de alertas (" + botonAlertas.n + " sin ver)" : "Centro de alertas"; fuente: zAl; ladoForzado: "arriba" }
      Accessible.role: Accessible.Button
      Accessible.name: botonAlertas.n > 0 ? "Centro de alertas, " + botonAlertas.n + " sin ver" : "Centro de alertas"
      Accessible.onPressAction: { var p = botonAlertas.mapToGlobal(width / 2, height); barra.avisos_en(p.x, p.y) }
      MouseArea {
        id: zAl
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: { var p = botonAlertas.mapToGlobal(width / 2, height); barra.avisos_en(p.x, p.y) }
      }
    }
    // Botón rápido de Ajustes DMS en la píldora derecha de la barra superior (v5.0)
    Item {
      id: botonAjustesSup
      visible: !!mod.tema.esSuperior && !mod.v
      width: visible ? 32 : 0
      height: visible ? mod.alto : 0
      Rectangle {
        anchors { fill: parent; topMargin: 5; bottomMargin: 5 }
        radius: mod.tema.pixelado ? 0 : height / 2
        color: zAjSup.containsMouse ? mod.c.encima : "transparent"
        Behavior on color { enabled: barra.animar; ColorAnimation { duration: 150 } }
      }
      Texto {
        anchors.centerIn: parent
        text: "\uE713"
        font.family: "Segoe Fluent Icons"; font.pixelSize: 13; _opsz: 10.5; font.bold: false
        color: mod.c.texto
        rotation: zAjSup.containsMouse ? 45 : 0
        Behavior on rotation { enabled: barra.animar; SpringAnimation { spring: 4.5; damping: 0.5; epsilon: 0.5 } }
      }
      Aviso { texto: "Ajustes de Windows Bar"; fuente: zAjSup; ladoForzado: "arriba" }
      Accessible.role: Accessible.Button; Accessible.name: "Ajustes de Windows Bar"
      Accessible.onPressAction: barra.menu()
      MouseArea { id: zAjSup; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: barra.menu() }
    }
    // Junto al reloj, después de él (como en Núcleo Bar): el modo activo, el Turbo con lo que le queda y la
    // carga alta de CPU o GPU. Clic: el centro de mando, en Modos.
    Item {
      id: etiquetasReloj
      readonly property var lista: modos.etiquetas
      visible: lista.length > 0 && !mod.v
      width: visible ? filaEtq.implicitWidth + 16 : 0
      height: visible ? mod.alto : 0
      function color(e) {
        if (e.tipo === "carga") return mod.rojo
        if (e.tipo === "turbo") return mod.rojo
        return ({ foco: mod.c.acento_grafico || mod.c.acento, juego: mod.rojo, llamada: mod.c.texto, relax: mod.ambar })[e.modo]
               || mod.c.acento2 || mod.c.acento
      }
      // Todas en una sola cápsula (2.1), con una raya fina entre ellas: «Juego | 59:56» en vez de dos.
      Rectangle {
        id: capsulaEtq
        readonly property color marca: etiquetasReloj.lista.length ? etiquetasReloj.color(etiquetasReloj.lista[0]) : mod.c.acento
        anchors.centerIn: parent
        width: filaEtq.implicitWidth + 8; height: Math.min(etiquetasReloj.height - 10, 32)
        radius: mod.tema.pixelado ? 0 : height / 2
        // Teñida, sin contorno: se ve el estado sin que grite.
        color: Qt.rgba(marca.r, marca.g, marca.b, 0.2)
        Row {
          id: filaEtq
          anchors.centerIn: parent
          Repeater {
            model: etiquetasReloj.lista
            Item {
              id: etq
              readonly property color marca: etiquetasReloj.color(modelData)
              width: filaE.implicitWidth + 20; height: capsulaEtq.height
              Accessible.role: Accessible.Button
              Accessible.name: modelData.texto + (modelData.auto ? ", automático" : "") + ". Pulsar para abrir el centro de mando"
              Accessible.onPressAction: { var p = etq.mapToGlobal(etq.width / 2, etq.height / 2); barra.abrir_centro(p.x, p.y, "modos") }
              Rectangle {      // la raya entre una y otra
                visible: index > 0
                x: 0; anchors.verticalCenter: parent.verticalCenter
                width: 1; height: parent.height - 12
                color: Qt.rgba(capsulaEtq.marca.r, capsulaEtq.marca.g, capsulaEtq.marca.b, 0.5)
              }
              Rectangle {      // al pasar el ratón
                anchors { fill: parent; margins: 3 }
                radius: mod.tema.pixelado ? 0 : height / 2
                color: ze.containsMouse ? mod.c.encima : "transparent"
              }
              Rectangle {      // lo que le queda al Turbo
                visible: modelData.tipo === "turbo" && modelData.parte < 1
                x: 10; y: parent.height - 4; height: 2; radius: 1
                width: Math.max(0, (parent.width - 20) * (modelData.parte || 0))
                color: etq.marca
              }
              Row {
                id: filaE
                anchors.centerIn: parent
                spacing: 5
                Texto { text: modelData.glifo; font.family: "Segoe Fluent Icons"; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); font.bold: false; color: etq.marca }
                Texto { text: modelData.texto; font.pixelSize: 12; font.variableAxes: ({ "opsz": 8 }); font.features: { "tnum": 1 }; color: mod.c.texto }
              }
              Aviso {
                texto: modelData.tipo === "modo" ? "Modo " + modelData.texto + (modelData.auto ? " (automático)" : "") + " · Clic: centro de mando"
                       : modelData.tipo === "turbo" ? "Turbo: máximo rendimiento · Clic: centro de mando"
                       : "Carga alta · Clic: centro de mando"
                fuente: ze
              }
              MouseArea {
                id: ze; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                onClicked: { var p = etq.mapToGlobal(etq.width / 2, etq.height / 2); barra.abrir_centro(p.x, p.y, "modos") }
              }
            }
          }
        }
      }
    }
    }
  }

  Component {
    id: widgetsC
    Item {
      id: wid
      Accessible.role: Accessible.Button
      Accessible.name: barra.tiempo.hay ? "Tiempo en " + barra.tiempo.ciudad + ": " + barra.tiempo.grados + ", " + barra.tiempo.texto : "Widgets"
      Accessible.onPressAction: barra.accion("widgets")
      readonly property real ancho: mod.tema.clima === "emoji" ? icono.implicitWidth : dibujo.width
      width: mod.v ? mod.alto : ancho + (barra.tiempo.hay ? datos.width + 5 : 0) + (mod.tema.maqueta ? 22 : 14)
      height: mod.v ? 40 : mod.alto
      Rectangle {
        anchors { fill: parent; topMargin: mod.tema.compacto ? 2 : 4; bottomMargin: mod.tema.compacto ? 2 : 4 }
        radius: Math.min(Math.max(mod.tema.radio, mod.tema.radioBoton), 8)
        color: zw.containsMouse ? mod.c.encima : "transparent"
        Behavior on color { ColorAnimation { duration: 120 } }
      }
      Text {
        id: icono
        x: mod.v ? (parent.width - width) / 2 : 7
        y: mod.v ? 2 : (parent.height - height) / 2
        visible: mod.tema.clima === "emoji"
        text: barra.tiempo.icono
        font.family: "Segoe UI Emoji"
        font.pixelSize: mod.tema.compacto ? 15 : 19; font.variableAxes: ({ "opsz": (mod.tema.compacto ? 15 : 19) >= 20 ? 36 : (mod.tema.compacto ? 15 : 19) > 12 ? 10.5 : 8 })
        color: mod.c.texto
      }
      Clima {
        id: dibujo
        visible: mod.tema.clima !== "emoji"
        tema: mod.tema
        tipo: barra.tiempo.tipo || "despejado"
        noche: !!barra.tiempo.noche
        x: mod.v ? (parent.width - width) / 2 : 7
        y: mod.v ? 1 : (parent.height - height) / 2
      }
      Column {
        id: datos
        visible: barra.tiempo.hay
        x: mod.v ? (parent.width - width) / 2 : 12 + wid.ancho
        y: mod.v ? parent.height - height - 1 : (parent.height - height) / 2
        // Solo los grados: la descripción («Nublado») a 9 px no se leía; va en el aviso. En la maqueta
        // (isla del tiempo, 2.3), los grados en negrita y debajo la descripción, a 11 px.
        Texto { text: barra.tiempo.grados; color: mod.c.texto; font.pixelSize: mod.v ? 10 : mod.tema.maqueta ? 13 : 14
                font.bold: !!mod.tema.maqueta; _opsz: 8 }
        Texto { visible: !!mod.tema.maqueta && !mod.v && barra.tiempo.texto !== ""; text: barra.tiempo.texto
                color: mod.c.tenue; font.pixelSize: 11; _opsz: 8 }
      }
      Aviso { texto: "Widgets" + (barra.tiempo.hay ? " · " + barra.tiempo.ciudad + ": " + barra.tiempo.grados + ", " + barra.tiempo.texto : " · La ciudad del tiempo se elige en el menú"); fuente: zw }
      MouseArea {
        id: zw
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: function(e) {
          if (e.button === Qt.RightButton) barra.menu()
          else if (mod.tema.esSuperior) { var p = wid.mapToGlobal(wid.width / 2, wid.height); barra.calendario(p.x, p.y) }
          else barra.accion("widgets")
        }
      }
    }
  }

}

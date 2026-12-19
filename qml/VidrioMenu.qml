import QtQuick

// El fondo de los menús que salen de la barra (sonido, iconos ocultos, Inicio, calendario, avisos, isla):
// el color del tema, sólido. Desde 2.2 sin el escritorio difuminado detrás: se lee mejor y no emborrona.
// Va como primer hijo del fondo del menú, dentro de su borde.
Rectangle {
  property color fondo: "#202020"
  property real radio: 0
  anchors { fill: parent; margins: 1 }
  color: Qt.rgba(fondo.r, fondo.g, fondo.b, 1)
  radius: Math.max(0, radio - 1)
}

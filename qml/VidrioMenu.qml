import QtQuick
import BarraTemas

// El fondo de los menús que salen de la barra (sonido, iconos ocultos, Inicio, calendario, avisos, isla):
// tu escritorio justo detrás, muy difuminado, con el color del tema encima. Así no se ven transparentes,
// pase lo que pase detrás. Va como primer hijo del fondo del menú, dentro de su borde.
Acrilico {
  property color fondo: "#202020"
  property real radio: 0
  anchors { fill: parent; margins: 1 }
  propia: true
  fuerza: 1
  // El color del tema algo más translúcido que antes: el difuminado se nota sin que se lea nada de detrás.
  tinte: Qt.rgba(fondo.r, fondo.g, fondo.b, Math.min(fondo.a, 0.82))
  readonly property real r: Math.max(0, radio - 1)
  radios: [r, r, r, r]
}

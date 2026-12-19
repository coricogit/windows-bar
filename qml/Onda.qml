import QtQuick

// Al pulsar, como en Windows 11 (Fluent): un velo plano del color del texto mientras se pulsa, que se
// apaga al soltar. Con la forma del botón (mismo radio). Antes, la onda de Material.
// Uso: Onda { anchors.fill: fondo; radius: fondo.radius; pulsado: raton.pressed; color: ... }
Rectangle {
  id: onda
  property bool pulsado: false
  color: "white"
  opacity: pulsado ? 0.1 : 0
  Behavior on opacity { enabled: typeof barra === "undefined" || barra.animar; NumberAnimation { duration: onda.pulsado ? 80 : 170 } }
}

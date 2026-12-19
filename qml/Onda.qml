import QtQuick

// La onda de Material al pulsar: un velo del color del texto que nace pequeño en el centro, crece hasta
// llenar el botón y se apaga. Con la forma del botón (mismo radio), sin salirse de él.
// Uso: Onda { anchors.fill: fondo; radius: fondo.radius; pulsado: raton.pressed; color: ... }
Rectangle {
  id: onda
  property bool pulsado: false
  color: "white"
  opacity: 0
  scale: 0.6
  onPulsadoChanged: if (pulsado && (typeof barra === "undefined" || barra.animar)) anim.restart()
  ParallelAnimation {
    id: anim
    NumberAnimation { target: onda; property: "scale"; from: 0.55; to: 1; duration: 550
                      easing.type: Easing.BezierSpline; easing.bezierCurve: [0.05, 0.7, 0.1, 1, 1, 1] }
    SequentialAnimation {
      NumberAnimation { target: onda; property: "opacity"; from: 0; to: 0.16; duration: 120 }
      PauseAnimation { duration: 180 }
      NumberAnimation { target: onda; property: "opacity"; to: 0; duration: 490; easing.type: Easing.OutCubic }
    }
  }
}

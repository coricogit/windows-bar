import QtQuick

Text {
  readonly property var _b: (typeof barra !== "undefined" && barra) ? barra : null
  property var tema: _b ? _b.tema : null
  color: (tema && tema.colores) ? tema.colores.texto : "#FFFFFF"
  font.family: (tema && tema.fuente) ? tema.fuente : "Segoe UI Variable"
  font.pixelSize: (tema && tema.tamano) ? tema.tamano : 12; font.variableAxes: ({ "opsz": _opsz })
  // Leído aparte: si el eje leyera font.pixelSize, cambiar el eje volvería a pedirlo (bucle).
  property real _opsz: font.pixelSize >= 20 ? 36 : font.pixelSize > 12 ? 10.5 : 8
  font.bold: !!(tema && tema.negrita)
  textFormat: Text.PlainText
  // Con poca opacidad, un contorno para que se lea sobre cualquier fondo.
  style: (tema && tema.contorno) ? Text.Outline : Text.Normal
  styleColor: color.hslLightness > 0.5 ? "#A6000000" : "#8CFFFFFF"
  verticalAlignment: Text.AlignVCenter
  Behavior on color { enabled: !(tema && tema.omarchy); ColorAnimation { duration: 350 } }
}

import QtQuick

Text {
  color: barra.tema.colores.texto
  font.family: barra.tema.fuente
  font.pixelSize: barra.tema.tamano; font.variableAxes: ({ "opsz": _opsz })
  // Leído aparte: si el eje leyera font.pixelSize, cambiar el eje volvería a pedirlo (bucle).
  property real _opsz: font.pixelSize >= 20 ? 36 : font.pixelSize > 12 ? 10.5 : 8
  font.bold: barra.tema.negrita
  textFormat: Text.PlainText
  // Con poca opacidad, un contorno para que se lea sobre cualquier fondo.
  style: barra.tema.contorno ? Text.Outline : Text.Normal
  styleColor: color.hslLightness > 0.5 ? "#A6000000" : "#8CFFFFFF"
  verticalAlignment: Text.AlignVCenter
  Behavior on color { ColorAnimation { duration: 460 } }
}

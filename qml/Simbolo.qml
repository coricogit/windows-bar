import QtQuick
import "Simbolos.js" as S

// Un símbolo de Simbolos.js por su `nombre`, o un `glifo` suelto con la letra que le toca.
Texto {
  property string nombre: ""
  property string glifo: S.de(nombre)
  text: glifo
  font.family: S.letra(glifo); font.bold: false
  horizontalAlignment: Text.AlignHCenter
}

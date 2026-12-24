.pragma library
// Texto sobre un color: negro o blanco, el que más contraste dé (WCAG 1.4.3). Antes se miraba la luz HSL
// (> 0,6), que se equivoca con los naranjas y los verdes: blanco sobre #E8912D se quedaba en 2,4:1.
function lineal(x) { return x <= 0.04045 ? x / 12.92 : Math.pow((x + 0.055) / 1.055, 2.4) }
function sobre(color) {
  var c = Qt.lighter(color, 1.0)
  var luz = 0.2126 * lineal(c.r) + 0.7152 * lineal(c.g) + 0.0722 * lineal(c.b)
  return luz > 0.179 ? "#000000" : "#FFFFFF"
}

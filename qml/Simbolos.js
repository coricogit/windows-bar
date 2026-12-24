.pragma library

// Los símbolos de la disposición Omarchy y de la búsqueda: rellenos y de un solo color. Son de Material Design
// Icons (Pictogrammers, Apache 2.0); en barra/fuentes/WindowsBarSimbolos.ttf van solo estos.
var LETRA = "Windows Bar Simbolos"
var C = {
  windows: 0xF05B3, apps: 0xF003B, tema: 0xF03D8, rutinas: 0xF14DE, ajustes: 0xF0493, captura: 0xF0100, sistema: 0xF0425,
  bluetooth: 0xF00AF, volAlto: 0xF057E, volMedio: 0xF0580, volBajo: 0xF057F, mudo: 0xF075F, pantalla: 0xF0379,
  wifi4: 0xF0928, wifi3: 0xF0925, wifi2: 0xF0922, wifi1: 0xF091F, sinWifi: 0xF092D, cable: 0xF0200, sinCable: 0xF0202,
  bat100: 0xF0079, bat90: 0xF0082, bat80: 0xF0081, bat70: 0xF0080, bat60: 0xF007F, bat50: 0xF007E, bat40: 0xF007D,
  bat30: 0xF007C, bat20: 0xF007B, bat10: 0xF007A, bat0: 0xF008E, cargando: 0xF0084,
  campana: 0xF009A, campanaPunto: 0xF0D59, izquierda: 0xF0141, derecha: 0xF0142, atras: 0xF004D, luna: 0xF0594, microfono: 0xF036C,
  zona: 0xF019E, ventana: 0xF05AF, grabar: 0xF0567, candado: 0xF033E, suspender: 0xF0904, salir: 0xF0343, reiniciar: 0xF0709,
  reloj: 0xF0954, buscar: 0xF0349, cuenta: 0xF00EC, archivo: 0xF0214, carpeta: 0xF024B, juego: 0xF0297, llamada: 0xF03F2,
  foco: 0xF04FE, relax: 0xF0176, espacio: 0xF056E, guardar: 0xF0193, barra: 0xF10A9, chip: 0xF0EE0,
  sol: 0xF0599, parcial: 0xF0595, parcialNoche: 0xF0F31, nublado: 0xF0590, niebla: 0xF0591, lluvia: 0xF0597, nieve: 0xF0598, tormenta: 0xF067E
}

function de(nombre) { return C[nombre] ? String.fromCodePoint(C[nombre]) : "" }

// Los que llegan de Python (modos propios, temporizador...) son de Segoe Fluent Icons.
function letra(glifo) { return glifo && glifo.codePointAt(0) > 0xFFFF ? LETRA : "Segoe Fluent Icons" }

// El de la red, por el glifo de Segoe que da barra/red.py.
function red(glifo) {
  return de({ "\uE701": "wifi4", "\uE874": "wifi3", "\uE873": "wifi2", "\uE872": "wifi1", "\uE839": "cable", "\uEB5E": "sinWifi", "\uEB56": "sinCable", "\uF384": "sinWifi" }[glifo]) || glifo
}
function bateria(pct, cargando) { return de(cargando ? "cargando" : "bat" + 10 * Math.max(0, Math.min(10, Math.round(pct / 10)))) }
function tiempo(tipo, noche) { return de(tipo === "despejado" ? (noche ? "luna" : "sol") : tipo === "parcial" && noche ? "parcialNoche" : tipo) || de("parcial") }

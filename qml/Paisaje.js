.pragma library
// Los fondos dibujados de los temas dentro del dock (temas/<tema>/Fondo.qml).
//
// Se dibuja en un espacio de 64 de alto y L de largo (el largo del dock a esa escala). Lo que va en los
// extremos se ancla a su borde (`dx` lleva lo de la derecha hasta el final) y lo que cruza todo el dock se
// reparte o se estira a lo largo. Por encima, «la calma»: el color del dock, que tapa el dibujo detrás de
// los iconos para que siempre se lean, y lo deja ver entero en los extremos. Las formas son trazados SVG
// (el Canvas de Qt los acepta en `path`).

var ALTO = 64
var DISENO = 760           // el largo para el que se pensaron las formas de los extremos
var EXTREMO = 250          // lo que mide cada extremo

function azar(semilla) {
  var s = semilla
  return function () { s = (s * 16807) % 2147483647; return (s - 1) / 2147483646 }
}

function n(v) { return Math.round(v * 10) / 10 }

function circ(x, y, r) {
  return "M" + n(x - r) + " " + n(y) + "a" + r + " " + r + " 0 1 0 " + n(2 * r) + " 0a" + r + " " + r + " 0 1 0 " + n(-2 * r) + " 0"
}

function elip(x, y, rx, ry) {
  return "M" + n(x - rx) + " " + n(y) + "a" + rx + " " + ry + " 0 1 0 " + n(2 * rx) + " 0a" + rx + " " + ry + " 0 1 0 " + n(-2 * rx) + " 0"
}

// Una x al azar en uno de los dos extremos.
function enExtremos(R, L) {
  var a = R()
  return a < 0.5 ? a * 2 * EXTREMO : L - EXTREMO + (a - 0.5) * 2 * EXTREMO
}

// "#RGB", "#RRGGBB" o "#AARRGGBB" (como los da QML) → "rgba(r,g,b,a)".
function rgba(color, a) {
  var c = String(color || "#000000").replace("#", "")
  if (c.length === 3) c = c[0] + c[0] + c[1] + c[1] + c[2] + c[2]
  if (c.length === 8) c = c.slice(2)
  var r = parseInt(c.slice(0, 2), 16), g = parseInt(c.slice(2, 4), 16), b = parseInt(c.slice(4, 6), 16)
  if (isNaN(r) || isNaN(g) || isNaN(b)) { r = g = b = 0 }
  return "rgba(" + r + "," + g + "," + b + "," + Math.max(0, Math.min(1, a)) + ")"
}

function pinos(semilla, paso, h0, h1, soloExtremos, L) {
  var R = azar(semilla), d = ""
  for (var x = -10; x < L + 10; x += paso) {
    var centro = x > EXTREMO && x < L - EXTREMO
    if (centro && soloExtremos) continue
    var h = centro ? 6 + R() * 6 : h0 + R() * (h1 - h0), w = h * 0.32
    d += "M" + n(x - w) + " 64L" + x + " " + n(64 - h) + "L" + n(x + w) + " 64Z"
       + "M" + n(x - w * 0.8) + " " + n(64 - h * 0.45) + "L" + x + " " + n(64 - h * 1.05) + "L" + n(x + w * 0.8) + " " + n(64 - h * 0.45) + "Z"
  }
  return d
}

// Una colina en escalones de `paso` (Píxel).
function colina(x0, x1, base, amp, semilla, paso) {
  var R = azar(semilla), f = 1 + R(), d = "M" + x0 + " 64"
  for (var x = x0; x <= x1; x += paso) {
    var y = base - amp * Math.sin((x - x0) / (x1 - x0) * Math.PI) * (0.8 + 0.2 * Math.sin(x / 13 * f))
    d += "V" + Math.round(y / paso) * paso + "H" + (x + paso)
  }
  return d + "V64Z"
}

// Edificios entre x0 y x1, y sus ventanas encendidas (con probabilidad `luz`).
function edificios(semilla, x0, x1, h0, h1, luz) {
  var R = azar(semilla), d = "", v = "", x = x0
  while (x < x1) {
    var w = 12 + Math.round(R() * 18), h = Math.round(h0 + R() * (h1 - h0))
    d += "M" + x + " 64V" + (64 - h) + "H" + (x + w - 2) + "V64Z"
    for (var yy = 64 - h + 4; yy < 60; yy += 6)
      for (var xx = x + 3; xx < x + w - 4; xx += 5)
        if (R() < luz) v += "M" + xx + " " + yy + "h2v2h-2Z"
    x += w
  }
  return [d, v]
}

// Dónde van las luciérnagas de Bosque (QML las hace parpadear).
function luciernagas(L) {
  var R = azar(5), out = []
  for (var i = 0; i < 11; i++) out.push([n(Math.max(22, Math.min(L - 22, enExtremos(R, L)))), n(12 + R() * 34)])   // lejos de las esquinas
  return out
}

// Las capas de un tema. `o`: {acento, prisma, mica: [c1, c2], momento, mes, clara}.
// Cada capa: {d, fill, op} o {d, stroke, sw, sop, suave} o {brillo: [x, y, rx, ry], color, op}; `dx` la desplaza.
function capas(clave, L, o) {
  var C = [], dx = L - DISENO, calma = 0.4, R, i, d
  var noche = o.momento === "noche", invierno = o.mes === 12 || o.mes === 1 || o.mes === 2
  function relleno(d, fill, op, desplaza) { C.push({ d: d, fill: fill, op: op, dx: desplaza || 0 }) }
  function trazo(d, stroke, sw, sop, suave, desplaza) { C.push({ d: d, stroke: stroke, sw: sw, sop: sop, suave: !!suave, dx: desplaza || 0 }) }
  function S(x) { return n(x * L / DISENO) }          // estirado a lo largo
  // La luna (o el sol): en el dock, arriba a la derecha, asomando tras los árboles o los edificios. En un
  // menú (o.menu) solo se ve la franja de abajo del paisaje y lo de arriba queda bajo el contenido: va más
  // abajo, en el claro de la parte central, y encima de «la calma» para que no se apague.
  function astro(x, y, halo, r, color, op) {
    if (o.sinAstro) return
    if (o.menu) {
      var mx = L > 2 * EXTREMO + 40 ? L - EXTREMO - 16 : n(L * 0.62), my = 30
      C.push({ d: circ(mx, my, halo * 0.8), fill: color, op: op, dx: 0, encima: true })
      C.push({ d: circ(mx, my, r), fill: color, op: 0.85, dx: 0, encima: true })
    } else {
      relleno(circ(x, y, halo), color, op, dx)
      relleno(circ(x, y, r), color, 0.85, dx)
    }
  }

  if (clave === "original") {
    // Fluent 2 Mica: suaves olas de color en los extremos con centro calmo y filo especular superior.
    var m1 = (o.mica && o.mica[0]) || o.acento || "#60CDFF", m2 = (o.mica && o.mica[1]) || "#8A5CC0"
    var f = o.clara ? 0.50 : 0.85
    relleno("M0 " + ALTO + "V46C" + S(120) + " 36 " + S(230) + " 52 " + S(380) + " 48S" + S(620) + " 38 " + n(L) + " 48V" + ALTO + "Z", m1, 0.22 * f)
    relleno("M0 " + ALTO + "V54C" + S(160) + " 48 " + S(300) + " 58 " + S(470) + " 54S" + S(680) + " 46 " + n(L) + " 52V" + ALTO + "Z", m2, 0.24 * f)
    trazo("M24 1.2H" + n(L - 24), o.clara ? "#000000" : "#FFFFFF", 1, o.clara ? 0.08 : 0.16)
    calma = 0.55
  } else if (clave === "aurora") {
    R = azar(7); d = ""
    for (i = 0; i < Math.round(30 * L / DISENO); i++) d += circ(n(enExtremos(R, L)), n(4 + R() * 34), 0.85)
    relleno(d, "#FFFFFF", o.clara ? 0.35 : 0.65)
    trazo("M" + S(-20) + " 52C" + S(110) + " 12 " + S(250) + " 58 " + S(390) + " 34S" + S(640) + " 4 " + S(780) + " 38",
          "#5EEAD4", 10, 0.48, true)
    trazo("M" + S(-20) + " 30C" + S(140) + " 56 " + S(300) + " 12 " + S(450) + " 40S" + S(660) + " 54 " + S(780) + " 18",
          o.prisma || "#818CF8", 9, 0.44, true)
    trazo("M" + S(-20) + " 14C" + S(160) + " 28 " + S(320) + " 6 " + S(520) + " 24S" + S(700) + " 38 " + S(780) + " 48",
          "#F0A8FF", 6, 0.32, true)
    calma = 0.72
  } else if (clave === "bosque") {
    astro(694, 16, 17, 6.5, noche ? "#F2F0E4" : "#F6E7B0", 0.12)
    relleno(pinos(3, 14, 20, 32, true, L), "#3D5736", 0.88)
    relleno(pinos(11, 22, 26, 40, true, L), "#2B3F27", 0.94)
    relleno(pinos(19, 34, 36, 52, true, L), "#162116", 0.98)
    if (invierno) {                    // nieve sutil en los extremos en invierno
      R = azar(17); d = ""
      for (i = 0; i < Math.round(32 * L / DISENO); i++) d += circ(n(enExtremos(R, L)), n(4 + R() * 54), 0.9)
      relleno(d, "#FFFFFF", 0.65)
    }
    calma = 0.76
  } else if (clave === "minimo") {
    d = ""
    for (var y = 8; y < 60; y += 10) for (var x = 8; x < L; x += 10) d += "M" + x + " " + y + "h1v1h-1Z"
    relleno(d, o.clara ? "#000000" : "#FFFFFF", o.clara ? 0.08 : 0.10)
    trazo("M24 1.2H" + n(L - 24), o.clara ? "#000000" : "#FFFFFF", 1, o.clara ? 0.09 : 0.16)
    calma = 0
  } else if (clave === "pixel") {
    var cielo = { amanecer: ["#FF9E80", 0.14], dia: ["#74C0FC", 0.18], atardecer: ["#FF6B6B", 0.14] }[o.momento]
    if (cielo) relleno("M0 0H" + n(L) + "V64H0Z", cielo[0], cielo[1])
    if (noche) {
      R = azar(9); d = ""
      for (i = 0; i < 28; i++) d += "M" + Math.round(enExtremos(R, L) / 3) * 3 + " " + Math.round((3 + R() * 26) / 3) * 3 + "h3v3h-3Z"
      relleno(d, "#FFF6DC", 0.85)
    } else {
      var nube = "m0 6h6v-3h6v-3h9v3h6v3h3v6h-30z"
      relleno("M48 8" + nube + "M150 16" + nube, "#FFF6DC", 0.85)
      relleno("M560 10" + nube, "#FFF6DC", 0.85, dx)
    }
    if (!o.sinAstro) {
      relleno("M694 6h12v3h3v12h-3v3h-12v-3h-3v-12h3Z", noche ? "#FFE9A8" : "#FFD23F", 1, dx)
      if (noche) relleno("M700 9h6v3h-6Z", "#211A3D", 0.35, dx)
    }
    relleno(colina(-4, 250, 46, 18, 2, 4), "#3F7D4E", 0.95)
    relleno(colina(510, 764, 46, 20, 4, 4), "#3F7D4E", 0.95, dx)
    relleno(colina(-4, 190, 56, 13, 6, 4), "#2F5E3B", 0.98)
    relleno(colina(570, 764, 56, 15, 8, 4), "#2F5E3B", 0.98, dx)
    relleno("M0 60H" + n(L) + "v4H0Z", "#1E3D27", 0.95)
    calma = 0.68
  } else if (clave === "sakura") {
    trazo("M-10 4C40 14 70 10 120 22S190 30 236 26M70 11C80 2 95 -1 110 3M150 25C160 34 172 38 190 38", "#6B3B4E", 2.4, 0.52)
    trazo("M770 60C720 50 690 54 640 44S570 36 524 40M690 54C684 62 672 64 660 63M610 40C600 30 590 26 574 26", "#6B3B4E", 2.4, 0.52, false, dx)
    var izq = [[34, 9], [62, 13], [96, 3], [122, 21], [160, 32], [188, 37], [222, 26]]
    var der = [[726, 52], [700, 54], [662, 62], [646, 45], [600, 36], [576, 26], [540, 40]]
    var flores = function (lista) { var s = ""; for (var k = 0; k < lista.length; k++) s += circ(lista[k][0], lista[k][1], 4 + k % 3); return s }
    var botones = function (lista) { var s = ""; for (var k = 0; k < lista.length; k++) s += circ(lista[k][0], lista[k][1], 1.5); return s }
    relleno(flores(izq), "#F4A6BD", 0.88); relleno(flores(der), "#F4A6BD", 0.88, dx)
    relleno(botones(izq), "#C2385F", 0.82); relleno(botones(der), "#C2385F", 0.82, dx)
    R = azar(13); d = ""
    for (i = 0; i < 14; i++) d += elip(n(enExtremos(R, L)), n(8 + R() * 48), 2.2, 1.3)
    relleno(d, "#E99AB2", 0.58)
    calma = 0.72
  } else if (clave === "tokyo") {
    astro(700, 14, 15, 6, "#C0CAF5", 0.10)
    relleno(edificios(31, 0, EXTREMO + 30, 14, 28, 0)[0], "#22273D", 0.90)
    relleno(edificios(35, L - EXTREMO - 30, L, 14, 28, 0)[0], "#22273D", 0.90)
    var luz = noche ? 0.30 : 0.16
    var a = edificios(41, 0, EXTREMO, 20, 44, luz), b = edificios(51, L - EXTREMO, L, 20, 44, luz)
    relleno(a[0] + b[0], "#2C324B", 0.95)
    relleno(a[1] + b[1], "#E0AF68", 0.82)
    trazo("M0 62.6H" + n(L), "#7AA2F7", 1.2, 0.58)
    calma = 0.76
  }
  return { capas: C, calma: calma }
}

// Lo dibuja en el Canvas `x` de w × h, recortado a las esquinas del dock. `o`: lo de capas() y
// {fondo}: el color del dock, para la calma.
function pintar(x, w, h, radio, clave, o) {
  x.reset()
  if (w < 8 || h < 8) return
  var r = Math.max(0, Math.min(radio, h / 2, w / 2))
  x.beginPath()
  x.moveTo(r, 0); x.arcTo(w, 0, w, h, r); x.arcTo(w, h, 0, h, r); x.arcTo(0, h, 0, 0, r); x.arcTo(0, 0, w, 0, r)
  x.closePath(); x.clip()
  var s = h / ALTO, L = w / s, todo = capas(clave, L, o)
  x.save()
  x.scale(s, s)
  x.lineCap = "round"; x.lineJoin = "round"
  for (var i = 0; i < todo.capas.length; i++) {
    var c = todo.capas[i]
    if (c.encima) continue             // después de la calma
    x.save()
    if (c.dx) x.translate(c.dx, 0)
    if (c.brillo) {                    // un resplandor: degradado radial, aplastado a su forma
      var b = c.brillo
      x.translate(b[0], b[1]); x.scale(1, b[3] / b[2])
      var g = x.createRadialGradient(0, 0, 0, 0, 0, b[2])
      g.addColorStop(0, rgba(c.color, c.op)); g.addColorStop(0.55, rgba(c.color, c.op * 0.4)); g.addColorStop(1, rgba(c.color, 0))
      x.fillStyle = g
      x.fillRect(-b[2], -b[2], 2 * b[2], 2 * b[2])
    } else if (c.fill) {
      x.globalAlpha = c.op
      x.fillStyle = c.fill
      x.beginPath(); x.path = c.d; x.fill()
    } else if (c.stroke) {
      // Suave: varias pasadas, de ancha y tenue a fina y viva (un difuminado barato).
      var pasadas = c.suave ? [[2.4, 0.12], [1.7, 0.22], [1.2, 0.35], [0.7, 0.6]] : [[1, 1]]
      x.strokeStyle = c.stroke
      for (var p = 0; p < pasadas.length; p++) {
        x.globalAlpha = c.sop * pasadas[p][1]
        x.lineWidth = c.sw * pasadas[p][0]
        x.beginPath(); x.path = c.d; x.stroke()
      }
    }
    x.restore()
  }
  if (todo.calma > 0) {                // detrás de los iconos, el dibujo se aparta
    x.globalAlpha = 1
    var gc = x.createLinearGradient(0, 0, L, 0)
    gc.addColorStop(0, rgba(o.fondo, 0)); gc.addColorStop(0.3, rgba(o.fondo, todo.calma))
    gc.addColorStop(0.7, rgba(o.fondo, todo.calma)); gc.addColorStop(1, rgba(o.fondo, 0))
    x.fillStyle = gc
    x.fillRect(0, 0, L, ALTO)
  }
  for (var j = 0; j < todo.capas.length; j++) {
    var e = todo.capas[j]
    if (!e.encima) continue
    x.globalAlpha = e.op
    x.fillStyle = e.fill
    x.beginPath(); x.path = e.d; x.fill()
  }
  x.restore()
}

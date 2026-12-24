import QtQuick
import "Simbolos.js" as S

// Los dos menús pequeños de Omarchy: «Rápido» (red, avisos, brillo) y «Sonido» (volumen, programas y salida).
// «Más controles» lleva al panel completo (qml/Control.qml).
MarcoOmarchy {
  id: raiz
  readonly property var e: control.estado
  readonly property bool sonido: e.pestana === "sonido"
  readonly property var m: modos.estado
  function radio(ident, si, no) { return !e.radios ? "leyendo…" : e.ocupado === ident ? "un momento…" : e[ident] ? si : no }
  readonly property string wifi: { for (var i = 0; i < e.redes.length; i++) if (e.redes[i].conectada) return e.redes[i].ssid; return "encendido" }
  titulo: sonido ? "Sonido" : "Rápido"
  alLado: sonido && e.silencio ? "silenciado" : ""

  Column {
    visible: !raiz.sonido; width: parent.width; spacing: 6
    FilaOmarchy { mosaico: true; glifo: S.de("wifi4"); texto: "Wi-Fi"; casilla: raiz.e.radios && raiz.e.wifi ? 1 : 0; derecha: raiz.radio("wifi", raiz.wifi, "apagado"); onPulsar: if (raiz.e.radios && raiz.e.ocupado === "") control.alternar_wifi() }
    FilaOmarchy { mosaico: true; glifo: S.de("bluetooth"); texto: "Bluetooth"; casilla: raiz.e.radios && raiz.e.bluetooth ? 1 : 0; derecha: raiz.radio("bluetooth", "encendido", "apagado"); onPulsar: if (raiz.e.radios && raiz.e.ocupado === "") control.alternar_bluetooth() }
    FilaOmarchy { mosaico: true; glifo: S.de("luna"); texto: "No molestar"; casilla: barra.concentrado ? 1 : 0; derecha: barra.concentrado ? "sí" : "no"; onPulsar: barra.concentrarse(!barra.concentrado) }
    FilaOmarchy { mosaico: true; glifo: S.de("relax"); texto: "Modo Relax"; casilla: raiz.m.activo === "relax" ? 1 : 0; derecha: raiz.m.activo === "relax" ? "sí" : "no"; onPulsar: modos.alternar("relax") }
    FilaOmarchy { mosaico: true; glifo: S.de("rutinas"); texto: "Turbo"; casilla: raiz.m.turbo ? 1 : 0; derecha: raiz.m.turbo ? "sí" : "no"; onPulsar: modos.alternar_turbo() }
    MedidorOmarchy { visible: raiz.e.conBrillo; glifo: S.de("pantalla"); texto: "Brillo"; valor: raiz.e.brillo; onMover: function(v) { control.poner_brillo(v) } }
  }
  Column {
    visible: raiz.sonido; width: parent.width; spacing: 2
    MedidorOmarchy { glifo: S.de(raiz.e.silencio ? "mudo" : "volAlto"); texto: "Volumen"; valor: raiz.e.volumen; apagado: raiz.e.silencio; onMover: function(v) { control.poner_volumen(v) } }
    FilaOmarchy { texto: "Silenciar"; casilla: raiz.e.silencio ? 1 : 0; onPulsar: control.silenciar() }
    Item { width: 1; height: 8 }
    Repeater {
      model: (raiz.e.apps || []).slice(0, 6)
      MedidorOmarchy { texto: modelData.nombre; valor: modelData.nivel; onMover: function(v) { control.poner_volumen_app(modelData.exe, v) } }
    }
    Texto { visible: (raiz.e.salidas || []).length > 0; height: 34; text: "Salida"; color: raiz.c.tenue; leftPadding: 10 }
    Repeater {
      model: (raiz.e.salidas || []).slice(0, 5)
      FilaOmarchy { texto: modelData.nombre; casilla: modelData.predeterminado ? 1 : 0; height: 34; onPulsar: control.poner_dispositivo(modelData.id) }
    }
  }
  Item { width: parent.width; height: 14; Rectangle { y: 6; width: parent.width; height: 1; color: raiz.c.encima } }
  FilaOmarchy { texto: "Más controles…"; onPulsar: barra.control_completo(raiz.sonido ? "sonido" : "modos") }
}

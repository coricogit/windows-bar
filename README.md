# Barra de temas

Barra de tareas para Windows 11 con 7 temas. Reemplaza a la de Windows sin cambiar archivos del
sistema ni inyectar código: solo la oculta mientras está abierta.

## Novedades

- **2.0.0**: **rediseño**.
  - **Aurora**, el tema nuevo (y el de fábrica): flotante y translúcida, con un filo de luz arriba y un resplandor que
    toma el color del programa activo. También en *Aurora de día*.
  - **Cápsulas**: fuera de las islas, el tiempo y los medidores, la bandeja con el sonido y la hora van cada uno en su
    píldora (*Forma → Más*).
  - **Medidores pequeños** de fábrica: tres barritas que se abren al pasar el ratón o cuando la carga sube.
  - Al actualizar se pasa una vez a Aurora, con cápsulas y medidores pequeños (si no cambias de tema por hora); los
    demás temas siguen en el menú.
  - **Fuera**: los 15 temas retirados (y el vidrio líquido que solo usaban ellos), los formatos Islas compactas, Una isla
    compacta, Pestaña, Dock pegado, Dock pequeño, Esquinas y Burbujas (pasan solos al que más se parece) y los estilos
    de hora De agujas, Digital y Solo la hora.
- **1.2.1**: **clave de firma nueva** para las actualizaciones (la anterior se perdió). Las copias con 1.2.0 o anteriores
  no se actualizan solas a esta: instálala a mano una vez con `Windows-Bar-Setup-1.2.1.exe`. Desde ahí vuelven a
  actualizarse solas.
- **1.2.0**: lo de Núcleo Bar (Omarchy), en Windows.
  - **Modos de un clic**: Foco (pomodoro, concentración y plan Equilibrado), Juego (Turbo y la pantalla despierta),
    Llamada (solo avisos importantes y la pantalla despierta) y Relax (plan Equilibrado y el tema de noche).
  - Hasta 8 modos tuyos, cada uno con su icono, plan de energía, no molestar, pantalla despierta y tema.
  - **Automáticos**: Juego al abrir un juego (no un lanzador), Llamada mientras un programa de llamadas usa el micrófono y
    Relax de 22 a 6. Si lo cambias a mano, la regla calla hasta que acabe lo que la disparó.
  - **Turbo con tiempo** (15, 30 o 60 minutos, o sin límite) que al acabar devuelve tu modo de energía.
  - **Isla del reloj**: junto a la hora, el modo activo, el Turbo con lo que le queda y la temperatura de la GPU si se pasa del
    aviso. Clic: el centro de mando.
  - **Centro de mando** con pestañas:
    - Modos: los modos, el Turbo, el panel de control de siempre, la carga de CPU, GPU y RAM, y los automáticos.
    - Foco: el temporizador, el pomodoro y lo que llevas hoy.
    - Dispositivos: la batería del mouse que lee Dareu Mouse, con cuánto le queda, más el sonido, el micrófono y Bluetooth.
    - Buscar: órdenes como «turbo 30», «foco 45», «vol 50», «juego» o «10 min». Lo demás va al buscador.
- **1.1.0**: **panel de control propio** al pulsar el volumen: salida y micrófono de sonido, volumen, redes Wi-Fi, Bluetooth,
  modo avión, brillo de las pantallas, música, concentración, modo juego y espacios, en tarjetas o en lista. **Calendario
  nuevo** con la forma y los colores del tema, en tres estilos (tarjeta con temporizadores, con los avisos de «Hoy» al lado,
  o saliendo de la hora). **Menú Inicio de la barra** (opcional) con tus programas, espacios y controles. **Reloj vivo**: los
  avisos y la música dentro de la hora, la canción entera al pasar el ratón, un número con los avisos que te perdiste y el
  progreso de las descargas junto a la hora. **Prisma**: la ventana activa brilla con el color de su icono. **Espacios**:
  guarda los programas abiertos y ábrelos de una vez, cada ventana en su sitio (Win+Alt+Q). **Estante** para dejar archivos
  en la barra. Vista previa con el volumen del programa y «Fijar arriba». **Menú de ajustes** rehecho, con preajustes.
  Todo lo de *Funciones* viene encendido. Fuera el visualizador de música (ya no se captura el sonido) y el pincel. Menos
  memoria (unos 38 MB menos) y la lista de ventanas, al día por avisos de Windows.
- **1.0.16**: **sin fondo oscuro detrás de los iconos**: fuera el halo y el recuadro de la app activa, que se marca con
  una raya de color más larga. **Paletas nuevas** en *Forma → Colores*: Claro de bosque y Otoño, Cielo de día y
  Amanecer (Píxel), Rosa siempre y Matcha (Sakura), Tokyo Day y Tokyo Storm, y **Vidrio claro** para todos los temas;
  **Siempre de día** (*Forma → De noche*) y **opacidad por tema** también en los temas opacos. **Progreso** de
  descargas y copias en el botón de cada programa y las **marcas** que ponen sobre su icono (mensajes sin leer...),
  como en Windows. Bandeja **como Windows 11**: los iconos, tras la flecha «˄» salvo los que fijes. Botones en los
  avisos de la isla (+5 min, Parar, Saltar descanso, Ahorro de batería...), y en *Funciones*, por zonas y con vista
  previa: anillo del temporizador alrededor de la hora, pilas de ventanas, una raya que se desliza a la ventana
  activa y el color de acento sacado del fondo de pantalla. Visualizador más compacto en el dock. Las actualizaciones
  van firmadas y los errores quedan en `barra.log`.
- **1.0.15**: **menú de ajustes rehecho**: buscador (escribe sin más), categorías a la izquierda y «Rápido» abajo, sin
  opciones repetidas; vista previa sobre tu fondo de escritorio y sin el fondo negro de antes; *Deshacer* (Ctrl+Z) tras
  cada cambio, confirmación antes de lo que no se puede probar, y la lista ya no vuelve arriba al elegir. *General*
  con la versión, exportar, importar y restablecer los ajustes. En la barra: **acrílico** en los temas translúcidos
  (y de verdad transparente al 0 %), el paisaje se aparta de los iconos, un solo indicador de ventana en todos los
  temas, rayas finas entre zonas del dock, la hora más legible en los formatos compactos, la música junto al resto
  con los iconos al principio y la bandeja vertical centrada. **Claudito sale de la barra**: si lo habías conectado a
  Claude Code desde aquí, se desconecta solo al actualizar.
- **1.0.14**: **menú de ajustes nuevo**: la barra en grande arriba prueba cada opción al pasar el ratón o el teclado, y
  cada opción se ve en imagen (clic derecho en el reloj, o «ajustes» en el buscador). **Accesible (WCAG 2.1 AA)**:
  contraste suficiente en todos los temas y gamas, todo con teclado y con foco visible, nombres para el lector de
  pantalla, avisos de la isla que se anuncian y que pueden durar hasta que los cierres, globos que se cierran con Esc,
  y respeta el alto contraste, las animaciones y el tamaño del texto de Windows. Mucho más ágil: cambiar algo ya no
  congela la barra (antes, casi un segundo).
- **1.0.13**: con la barra a la izquierda o a la derecha, los ajustes rápidos (sonido, wifi, música) y las
  notificaciones con el calendario de Windows se abren junto a ella, como en Windows 10 (el menú Inicio no se deja
  mover). En el dock, tus programas van primero: si falta sitio se esconden antes el tiempo, los medidores, Claudito y
  la música, y si aun así no caben, una insignia «+N» dice cuántos faltan. Medidores pequeños también en vertical.
  El visualizador hace menos trabajo y no captura el sonido cuando no se ve (modo concentración).
- **1.0.12**: búsqueda *Como Windows 11*, con las lupas originales del sistema, e icono de vista de tareas de Windows 11.
  Ocho estilos para la hora y la fecha (*Menú → Widgets*). Isla dinámica rediseñada: color por tipo de aviso, iconos de
  Windows, el icono del programa que te llama, la carátula de lo que suena y, al pasar el ratón, anterior, pausa y
  siguiente. **Modo concentración** (*Funciones*, «foco» en el buscador o durante el pomodoro): esconde el tiempo, los
  medidores y la música, y la isla solo avisa de lo importante. Medidores pequeños hasta que la carga sube, el dock
  compacto con los iconos centrados y transiciones suaves. Arreglos: los programas anclados de la Tienda (Windows
  Terminal) y los que llevan la versión en la carpeta (Discord) ya no se pierden al actualizarse.
- **1.0.11**: modo *Como Windows* (*Menú → Forma*): la letra, la forma y el gris de Windows, con el tema en el color
  y un paisaje suave. Pestaña **Widgets**: cada widget (tiempo, CPU/RAM/GPU, música, Claudito, búsqueda, vista de
  tareas) se oculta o cambia de diseño, en cualquier formato; Claudito quieto o paseando. Botón de vista de tareas
  con el escritorio en el que estás; cada pantalla con sus ventanas y las de otros escritorios, fuera. Menús con la
  forma de la barra o como los de Windows. La barra descansa con la pantalla bloqueada o escondida y va más despacio
  con batería; vuelve a ponerse en el arranque si algo la quita. Bandeja sin fondo, reloj centrado e iconos
  minimizados enteros.
- **1.0.10**: cada tema en cinco gamas de color (*Original, Pastel, Vivos, Suaves, Oscuro*), en *Menú → Forma → Colores*;
  la hora y la fecha, más grandes y legibles.
- **1.0.9**: las ventanas encajadas se ajustan al hueco de esta barra; en pantallas verticales, soltar una ventana sobre
  la barra la encaja en la mitad de abajo.
- **1.0.8**: iconos más nítidos, volumen de cada programa con la rueda, aviso de micrófono en uso, temporizador y
  pomodoro con tus minutos, y el buscador lleva a las ventanas abiertas.
- **1.0.7**: los iconos de las aplicaciones ya no salen del revés.
- **1.0.6**: buscador (Alt+Espacio o el campo «Buscar»), programas que piden atención en naranja y medidores que se
  adaptan al alto de la barra.

## Instalar

Necesita Windows 11 de 64 bits; no pide administrador y trae Python y Qt. Se desinstala desde *Configuración > Aplicaciones*.

**Con Smart App Control activado**, o si lo prefieres, en PowerShell:

```powershell
irm https://raw.githubusercontent.com/coricogit/windows-bar/main/instalar.ps1 | iex
```

**Con el instalador**: `Windows-Bar-Setup-<versión>.exe` de
[Releases](https://github.com/coricogit/windows-bar/releases/latest). No está firmado: Smart App Control lo bloquea, y sin él
Windows puede avisar (*Más información > Ejecutar de todas formas*).

Las dos dejan lo mismo. Lo que se ejecuta después va firmado por sus autores (Python y Qt). La copia instalada se actualiza
sola: mira este repositorio cada pocas horas, comprueba la descarga y la instala cuando llevas un par de minutos sin tocar el
equipo. Solo acepta versiones firmadas con la clave de quien publica, que no está en GitHub (`barra/firma.py`). Si falla,
vuelve la versión anterior. Se quita en el menú (*Actualizar sola*).

Desde el código: `py -m pip install PySide6_Essentials`, y después

- **Abrir:** `Iniciar barra.bat` (o *Windows Bar* en el menú Inicio)
- **Cerrar:** clic derecho en el reloj → *Salir y volver a la barra de Windows*
- **Emergencia:** `Ctrl+Alt+Mayús+B`, o `Restaurar barra de Windows.bat`

## Uso

| Dónde | Qué hace |
|---|---|
| Reloj, volumen o un hueco | Clic derecho: menú de temas y ajustes |
| Programa | Pasar el ratón: vista previa de todas sus ventanas · Clic: activar o minimizar (con varias, elegir) · Rueda: su volumen (si tiene sonido abierto; si no, o con Mayús, pasar de una ventana a otra) · Clic central: abrir otra · Clic derecho: menú con su lista de saltos (tareas y recientes) · Arrastrar: cambiar de sitio · Soltar archivos encima: se abren con él (un momento encima: su ventana pasa delante) |
| Volumen | Con la red y la batería al lado · Clic: panel de control (o el de Windows, en *Funciones*) · Rueda: volumen · Clic central: silencio |
| Reloj | Clic: calendario del tema · Clic central: notificaciones · A su lado, el temporizador en marcha (clic: quitarlo) y la isla del modo y el Turbo (clic: centro de mando) |
| Bandeja | Como Windows 11: los iconos van tras la flecha «˄» salvo los que fijes · Clic central en un icono: dejarlo a la vista o guardarlo tras la flecha (también en el menú) · Clic en la flecha: ver los ocultos · Micrófono naranja: algún programa lo está usando (pasar el ratón: cuál; clic: privacidad) |
| Inicio | Clic: menú Inicio · Clic derecho: menú Win+X · Clic central: buscador · Rueda: pasar de tema |

Ajustes en `%LOCALAPPDATA%\barra-temas\ajustes.json`: tema por hora (`auto`, `tema_dia`, `tema_noche`, `dia`,
`noche`), por programa (`"por_programa": {"steam.exe": "tokyo"}`), `modo_juego` y `modos` (el modo, los tuyos, los
automáticos y el Turbo; lo de hoy, en `hoy.json`). Errores en `barra.log`, al lado
(ver [Si se cae](#si-se-cae)).

## Atajos de teclado

| Atajo | Qué hace |
|---|---|
| Win+1…0 | Abrir, traer al frente o minimizar ese botón; con varias ventanas, pasar de una a otra |
| Win+Mayús+1…0 | Abrir otra ventana (con Ctrl, como administrador) |
| Win+Ctrl+1…0 | Ir a su última ventana |
| Win+Alt+1…0 | Su menú |
| Win+T · Win+B | Elegir un botón · un icono de la bandeja. Flechas para moverse, Intro, Esc, tecla Menú |
| Alt+Espacio | El buscador (ver abajo) |

Los demás (Win+A, N, S, X, W, E…) son de Windows y siguen igual. El proceso que los atiende solo intercepta teclas con
Windows pulsada o eligiendo con las flechas, y descansa en modo juego. Con una ventana de administrador delante no llegan.

## Buscador

El campo «Buscar» junto a Inicio, Alt+Espacio o clic central en Inicio: escribe y pulsa Intro. En las barras estrechas
(compacta, vertical, dock) el campo es solo una lupa; se quita en *Funciones → Barra de búsqueda junto a Inicio*. Busca en las aplicaciones del menú Inicio (también las de
la Tienda y los juegos de Steam), en las páginas de Configuración (también por palabras: «volumen» da Sonido) y hace
cuentas (`2*(3+4)`, `15% de 80`, `sqrt(2)`; Intro copia el resultado). La última fila busca el texto en tus archivos con
el Explorador. También lleva a las ventanas abiertas (por programa o por título: «disc» → tu Discord, antes que
abrir otro) y pone temporizadores: «5 min», «temporizador 10», «1h 30m», «pomodoro» (25 min y 5 de descanso; con otros minutos:
«pomodoro 50» o «pomodoro 50/10», y se quedan para la próxima vez; también en *Funciones → Pomodoro*). El que
está en marcha sale junto al reloj y al acabar avisa con un sonido y en la isla. Sin texto enseña las que más abres. Todo es local. Flechas o Tab para moverse, Esc para cerrar.
El atajo es `RegisterHotKey` (sin gancho de teclado), se suelta en modo juego y se quita en *Funciones → Buscador*.

## Programas que piden atención

Cuando un programa pide atención (Discord con un mensaje, un juego que termina de cargar…), su botón se pone naranja y
late, como en la barra de Windows, hasta que lo abres; con la isla dinámica, además, sale un aviso con su nombre y un
clic lo trae delante. Lo cuenta Windows con `RegisterShellHookWindow`, sin inyectar nada.

## Ventanas encajadas

Windows reparte las ventanas al encajarlas (mitades, tercios, cuartos) con el hueco de su propia barra, no con el de
esta: la barra las recoloca al momento en el área de verdad, con las mismas proporciones (solo las que encajan
exactamente en ese reparto; las puestas a mano no se tocan). En una pantalla vertical, soltar una ventana sobre la
barra la encaja en la mitad de abajo, con una vista previa mientras se arrastra (`barra/encaje.py`).

## Micrófono y volumen por programa

Mientras un programa graba del micrófono sale un micrófono naranja en la bandeja (y un aviso en la isla al empezar).
La rueda sobre el botón de un programa cambia su volumen de 5 en 5, como su barra del Mezclador. Las dos cosas salen
de las sesiones de sonido de Windows (`barra/audio.py`), por el programa y sus procesos auxiliares. La cámara no:
Windows ya no deja saber quién la usa sin permisos especiales.

## Widgets y tiempo

El botón abre los widgets de Windows (Win+W). Windows no enseña el tiempo con su barra oculta: si eliges una ciudad en el
menú, se pide a [Open-Meteo](https://open-meteo.com) (CC BY 4.0) cada 20 minutos. Sin ciudad no se consulta nada.

## Música

Lo que suena (Spotify, el navegador...) sale en el Reloj vivo, junto a la hora: la carátula y unas barritas; al pasar el
ratón, el título, lo que lleva y anterior, pausa y siguiente; la rueda cambia el volumen del reproductor. La barra no
captura el sonido: lo lee de la sesión multimedia de Windows.

## Formatos

En el menú (pestaña *Forma*), el formato cambia la forma de cada tema por separado: completa, flotante (píldora separada
del borde), compacta (30 px), islas, una isla (todo junto en el centro) o dock (iconos grandes que crecen bajo el ratón;
60 px). Fuera de las islas, *Cápsulas* (*Forma → Más*) pone cada grupo de la derecha en su píldora.
*Esconderse → Se esconde sola* deja una rayita en el borde: la barra sale al llevar el ratón allí, y las ventanas
maximizadas ocupan toda la pantalla.
Las compactas agrandan el área de trabajo, y las ventanas maximizadas ganan ese espacio; al cerrar vuelve a su sitio.

## Colores

Cada tema tiene cinco gamas, que salen de sus propios tonos: **Original**; **Pastel** (fondo claro y suave con texto
oscuro; el dibujo del tema se ve tenue); **Vivos** (fondo y acentos más intensos); **Suaves** (casi gris, sin perder
el tono), **Oscuro** (fondo muy oscuro con texto claro) y **Vidrio claro** (esmerilado claro como el modo claro de
Windows 11, translúcido al 70 % si no eliges otra opacidad). Algunos temas traen además sus propias paletas
(`paletas` en `tema.json`): Bosque, *Claro de bosque* y *Otoño*; Píxel, *Cielo de día* y *Amanecer*; Sakura, *Rosa
siempre* y *Matcha*; Tokyo Night, *Tokyo Day* y *Tokyo Storm*. Se elige en *Menú → Forma → Colores de…*, para cada tema, y
*Usar estos colores en todos los temas* la copia a los demás. El texto siempre queda legible sobre el fondo. Se guarda
en `"variantes": {"bosque": "claro"}`. *Forma → De noche → Siempre de día* deja los colores y el paisaje de día también
de noche (`"siempre_dia": ["pixel"]`).

## Mínimo

Monocromo y sin dibujos: sigue el modo claro u oscuro de Windows pero no su color de acento (`"acentoWindows": false`),
y enseña solo inicio, programas, bandeja, volumen y hora. Con los iconos adaptados, la bandeja va sin pastilla detrás (`"pastillaSoloOriginales": true`).

## Original y opacidad

El tema Original imita la barra de Windows 11 y sigue su modo claro u oscuro y su color de acento. En el menú, *Opacidad de…* va de opaca a transparente, para cada tema; en los temas opacos, por debajo de «Opaca» la barra pasa a vidrio con su dibujo encima (`"opacidades": {"bosque": 50}`). Por debajo del 60 % el
texto lleva contorno, y si la imagen de fondo es clara tras la barra pasa a oscuro. Cualquier tema puede tener esa fila
con `"translucida": true` (y `coloresClaros` para el texto oscuro).

## Posición de la barra

Abajo, arriba, a la izquierda o a la derecha: en el menú o arrastrando un hueco vacío de la barra hacia ese borde. En
vertical los temas no llevan paisaje.

## Posición de los iconos

Sigue lo elegido en Windows (izquierda o centro) y cambia al momento. Se puede fijar en el menú. Los iconos van en el centro
exacto o al principio; lo demás se reparte a los lados y, si no cabe, se esconde: título, música, widgets y medidores.

## Iconos

En el menú, *Iconos*: los originales o adaptados al tema, que los pinta con sus colores (en Píxel, como pixel art). Vale
para los programas y la bandeja; no cambia ningún archivo.

## Ambiente

Píxel, Bosque y Sakura cambian con la hora (noche, amanecer, día y atardecer, con horas aproximadas del hemisferio norte) y
Bosque, también con la estación. CPU, RAM y GPU tienen un dibujo propio en cada tema (`medidor` en `tema.json`:
`texto`, `onda`, `flor`, `anillo`, `corazones`, `rama`, `linea` o `pildora`). Los colores por momento van en `momentos`. También son de cada
tema el dibujo del tiempo (`clima`:
`emoji`, `neon`, `flor`, `hoja` o `pixel`). Con un tema translúcido, lo que hay detrás se difumina como el acrílico de Windows, y en el dock y las islas una raya fina separa widgets, programas, música y sistema; las dos cosas se pueden quitar en *Forma → Más*.

## Menú y recursos

Clic derecho en el reloj: el menú de ajustes. A la izquierda, un buscador (o escribe sin más: «opacidad», «reloj»), las categorías (Tema, Forma, Widgets, Búsqueda, Iconos, Funciones y General) y lo rápido (Concentración, Modo juego, Isla dinámica, Atajos). Arriba, la vista previa sobre tu fondo de escritorio prueba cada opción al pasar el ratón. Tras cada cambio, *Deshacer* (o Ctrl+Z) durante unos segundos; lo que no se puede probar antes (usar en todos los temas, restablecer) pregunta primero. En *General*: la versión y las actualizaciones, *Arrancar con Windows*, y exportar, importar o restablecer los ajustes (se quedan tus programas anclados, su orden y tu ciudad).
La *isla dinámica* (pestaña Funciones) avisa junto a la barra de la canción nueva, de la red y de la
batería. Las miniaturas
se rehacen con `py barra.pyw --miniaturas`. *Animaciones* regula cuánto se redibuja; a los 90 s sin tocar el equipo, los
fondos se paran solos.

## Si se cae

El vigilante devuelve la barra de Windows al momento y vuelve a abrir esta, como mucho 3 veces en 5 minutos. No la
reabre si la cierras tú, con el atajo de emergencia o con el .bat, ni al apagar el equipo.

En `barra.log` queda cada cierre con su motivo: el código de salida y qué suele querer decir (fallo de memoria, la
cerró otro programa, no respondía…). Si cayó de golpe, debajo va dónde estaba cada hilo (lo deja `faulthandler` en
`barra-fallo.log`). Los errores de Python que no la tiran también se anotan, cada uno como mucho una vez por minuto.

Para probar código nuevo sin que cuente como caída: `py -m barra.vigilante --recargar` la cierra y la vuelve a abrir.

## Crear un tema

Copia una carpeta de `temas` en `%LOCALAPPDATA%\barra-temas\temas`, cámbiale el nombre y edita `tema.json`. `alto + margen` no puede pasar de 48.
`Fondo.qml` es opcional y debe tener `radio`, `desde` y `total`: en los formatos de islas se dibuja dentro de
cada pieza (`barra.tema.dentro`), con esas esquinas y desde ese punto de la barra. Para verlos todos sin tocar nada: `py barra.pyw --vista CARPETA`.

El icono de Windows sale de `logo` en `tema.json`: colores, redondez de cada esquina (`fuera`, `dentro`, `lados`) y `hueco`.

## Piezas

- `barra/control.py`, `barra/controles.py`, `qml/Control.qml`: el centro de mando. `barra/modos.py`: los modos, el Turbo y
  las órdenes. `barra/inicio.py`, `qml/Inicio.qml`: el
  menú Inicio de la barra. `barra/avisos.py`: los avisos que ya pasaron. `barra/emergente.py`: sus ventanitas.
- `barra/atajos.py`: proceso aparte con los atajos de teclado. `barra/tiempo.py`: el tiempo.
- `barra/actualizar.py`, `barra/instalado.py`, `installer/`: instalador y actualización (`py installer\build.py`).
- `barra/firma.py`, `installer/firmar.py`: firma ed25519 de cada release. Antes de publicar un borrador,
  `py installer\firmar.py` (la clave está en `%USERPROFILE%\.windows-bar\firma-privada.txt`); sin su `.zip.firma`, las
  copias instaladas no se actualizan. Guarda una copia de esa clave fuera del equipo: si se pierde, las copias instaladas
  dejan de aceptar actualizaciones y hay que reinstalarlas a mano con una clave nueva, como pasó en 1.2.1.
- `barra/registro.py`: anota en `barra.log` los errores que se recogen sin tirar la barra (cada uno, una vez por minuto).
- `.github/workflows/compilar.yml`: pruebas y compilación en GitHub; con una etiqueta `v*`, borrador del release. La firma, en
  [installer/FIRMA.md](installer/FIRMA.md).
- `barra/bandeja.py`: proceso aparte que recibe los iconos de la bandeja y los reenvía a Explorer.
- `barra/vigilante.py`: proceso aparte que devuelve la barra de Windows si esta se cierra o se cuelga.
- `barra/vista.py`: vista previa de las ventanas (miniaturas de DWM).
- `barra/vidrio.py`: lectura del fondo de escritorio y el acrílico de los temas translúcidos.
- `barra/iconos.py`: iconos adaptados al tema.
- `barra/saltos.py`: listas de saltos (IApplicationResolver, IApplicationDocumentLists y CustomDestinations).
- `barra/red.py`: Wi-Fi, conexión y batería. `qml/Calendario.qml`: el calendario. `barra/isla.py`: la isla dinámica.
- `barra/programas.py`: nombre real de los programas y agrupación.
- `barra/buscador.py`, `barra/apps.py`: el buscador (y el temporizador) y la lista de aplicaciones de `shell:AppsFolder`.
- `barra/audio.py`: las sesiones de sonido de cada programa: quién usa el micrófono y el volumen por programa.
- `barra/atencion.py`: programas que piden atención.
- `barra/ajustes.py`: ajustes guardados y programas anclados.

Pruebas: `py -m unittest discover -s tests`

## Privacidad

Sin telemetría. Con quién se conecta, cuándo y cómo quitarlo: [PRIVACIDAD.md](PRIVACIDAD.md).

## Licencia

[MIT](LICENSE). El instalador incluye Python y Qt/PySide6, con sus licencias en `licenses`.

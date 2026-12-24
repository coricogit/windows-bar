# Windows Bar

Un dock para Windows 11 que reemplaza a la barra de tareas: flota en el centro de la pantalla, con tus programas, la
bandeja y la hora, y un panel con el volumen de cada programa, Wi-Fi, modos y pomodoro. Lleva diez temas, entre ellos uno
igual que Windows 11, con transparencia regulable y una isla dinámica con lo que está en marcha. Sigue el modo claro u
oscuro de Windows, su color de acento, el alto contraste, las animaciones y el tamaño del texto. Reemplaza a la de
Windows sin cambiar archivos del sistema ni inyectar código: solo la oculta mientras está abierta.

## Instalar

Necesita Windows 11 de 64 bits; no pide administrador y trae Python y Qt. Se desinstala desde *Configuración > Aplicaciones*.

Abre PowerShell (sin administrador), pega esto y pulsa Intro:

```powershell
irm https://raw.githubusercontent.com/coricogit/windows-bar/main/instalar.ps1 | iex
```

Funciona también con Smart App Control activado: descarga el `.zip` de la última versión, comprueba su SHA-256 y lo
instala, sin ningún `.exe` sin firmar.

**O con el instalador**: `Windows-Bar-Setup-<versión>.exe` de
[Releases](https://github.com/coricogit/windows-bar/releases/latest). No está firmado: Smart App Control lo bloquea, y sin él
Windows puede avisar (*Más información > Ejecutar de todas formas*).

Las dos dejan lo mismo. Lo que se ejecuta después va firmado por sus autores (Python y Qt). La copia instalada se actualiza
sola: mira este repositorio cada pocas horas, comprueba la descarga y la instala cuando llevas un par de minutos sin tocar el
equipo. Solo acepta versiones firmadas con la clave de quien publica, que no está en GitHub (`barra/firma.py`). Si falla,
vuelve la versión anterior. Se quita en el menú (*Actualizar sola*).

**¿Tienes una versión anterior a la 2.1.1?** No se actualizará sola: desde la 2.1.1 las versiones van firmadas con una
clave nueva, y las anteriores solo aceptan las claves viejas. Seguirá funcionando, pero sin actualizarse. Reinstálala una
vez con el mismo comando de PowerShell de arriba: cierra la barra vieja, pone la nueva y la abre, y tus ajustes (tema,
anclados...) se quedan como estaban. Desde ahí, las versiones nuevas llegan solas.

Desde el código: `py -m pip install PySide6_Essentials`, y después

- **Abrir:** `Iniciar barra.bat` (o *Windows Bar* en el menú Inicio)
- **Cerrar:** clic derecho en el reloj → *Salir y volver a la barra de Windows*
- **Emergencia:** `Ctrl+Alt+Mayús+B`, o `Restaurar barra de Windows.bat`

## Novedades

- **5.3.0**: **Omarchy, más fiel**: barra de 26 px **transparente** (o translúcida o sólida, en Ajustes → *Fondo de la
  barra*), con los iconos de los programas en **un solo color**. El texto se adapta al fondo de pantalla y, si hay una
  mancha donde no se leería, sale un velo fundido solo detrás de ella. Menús con las medidas de Omarchy; los
  porcentajes, solo cuando avisan de algo. Vuelve la **búsqueda con Alt+Espacio**, en todas las disposiciones y con los
  colores del tema: [Buscar](#buscar).
- **5.2.0**: **disposición Omarchy** (Ajustes → *Disposición*): una sola barra fina arriba, de 32 px, plana y de esquinas
  rectas, con los programas dentro y letra JetBrains Mono. El menú Inicio sale en medio de la pantalla y se maneja con el
  teclado, y los accesos rápidos, el sonido, el calendario y los avisos tienen menús a juego. Tres temas nuevos para todas
  las disposiciones: **Gruvbox**, **Catppuccin** y **Nord**.
- **5.1.0**: **rediseño accesible** en los 7 temas. Escritorios numerados; CPU, RAM y GPU con su nombre y su número;
  volumen y batería con su cifra; en el dock, el nombre del programa activo, cuántas ventanas tiene cada uno y un «!» si
  pide atención. Los paisajes, al pie, sin pisar el texto. La barra de arriba crece con el tamaño del texto de Windows.
  Con la barra transparente, la hora ya se lee sobre un fondo claro. Arreglado: elegir un programa con Win+T mientras
  cambiaba la lista podía cerrar la barra.
- **5.0.1**: la barra y el dock se esconden siempre con un vídeo o un juego a pantalla completa, también con «Modo juego»
  apagado (ese ajuste solo pausa las animaciones, la música y los atajos).
- **5.0.0**: **barra arriba y dock abajo**. Arriba, Inicio, escritorios, medidores, el tiempo, la hora con la música y el
  estado; abajo, tus programas. En Ajustes → *Disposición*: píldoras, una sola pieza (Frame), barra continua o el dock
  de siempre. Paisajes nuevos en los temas, bajos, para que los iconos se lean. Arreglado: al desconectar un monitor
  la barra podía quedarse sin rehacer.
- **2.3.2**: la barra, un poco más grande: 56 px en total (la píldora de 46 y 5 de aire) con iconos de 26, y lo de
  dentro a juego. Las miniaturas de los temas en Ajustes se rehacen solas cuando cambian estas medidas (antes
  seguían con la altura vieja).
- **2.3.1**: la barra, tan alta como la de Windows: ocupa sus mismos 48 px (la píldora de 40 y 4 de aire), así
  las ventanas maximizadas ganan espacio. Los botones, la cápsula del programa activo, la isla y el círculo de la
  música, a juego.
- **2.3.0**: **menús de Windows 11 y vidrio de verdad**. Vuelve la píldora (y, si la quieres, el modo islas en
  Ajustes → Barra: el tiempo, tus programas y el estado en tres piezas). El vidrio de Windows difumina de verdad lo
  que hay detrás. La música, en un globo pequeño al pasar el ratón. Inicio, Ajustes rápidos (seis botones, rutinas,
  brillo y volumen), Calendario con avisos y el tiempo, el panel de la música, los iconos ocultos y la vista previa,
  rehechos al estilo Fluent. Ajustes más simple: cinco categorías y cada ajuste en su tarjeta con una frase que
  explica qué hace. Animaciones Fluent y el botón Inicio vuelve a abrir su menú.
- **2.2.0**: **rediseño Material**. Una sola píldora flotante de 56 px como la maqueta: Inicio, tus programas
  con una cápsula que se desliza hasta el activo, la música en un chip mínimo (un disco que gira con su aro de
  progreso, que se abre al pasar el ratón), Wi-Fi y sonido, y la hora. La letra de Windows en todos los temas y
  Original con los colores de Windows 11. Menús que suben desde la barra con sus filas escalonadas, panel con
  rutinas (Jugar, Trabajar, Dormir) y deslizadores gruesos, el tiempo por horas en el calendario, tarjeta de
  música con pausa que cambia de forma y Ajustes al estilo Material.
- **2.1.8**: **más limpia, con acrílico y menos errores**. Los menús (sonido, iconos ocultos, Inicio, calendario,
  avisos, isla) llevan detrás tu escritorio difuminado y ya no se ven transparentes. Ajustes en tarjetas con
  interruptores como los de Windows 11; el dock, con cápsulas sin borde. RGB, Mini pantalla y otros programas con
  su propio Python salen con su nombre e icono. El modo Juego automático de League of Legends solo se pone en
  partida. Arreglos: las barras viejas al cambiar de monitor, un aviso largo que pisaba la hora y el conteo de hoy
  a medianoche.
- **2.1.7**: **Ajustes revisado**. «Restablecer» se ve en modo claro, «Color del botón Inicio» ya no se confunde
  con «Botón Inicio», y las miniaturas de los temas se rehacen con la letra y los iconos nuevos.
- **2.1.6**: **iconos nítidos y modo claro**. Todos los iconos se cargan al tamaño exacto al que se ven, y el menú
  de iconos ocultos muestra el icono de cada programa, grande y nítido. En modo claro, el micro, Juego, Turbo y
  Relax se leen. Los menús usan la letra de Windows con el corte de cada tamaño.
- **2.1.5**: **la letra de Windows, como la usa Windows**. Todos los temas escriben en Segoe UI Variable a 12 px,
  en su corte «Small» (el de la barra de Windows; antes salía más delgada), y el volumen es el altavoz de Windows en
  todos. En el panel Modos, la descripción de Turbo ya no sale cortada.
- **2.1.4**: **Prisma, en un solo color**. La ventana activa se marca solo con su raya, del color de su icono (también
  la raya que se desliza), sin el halo ni la raya del acento de Windows encima, y el borde del dock ya no cambia de
  color con cada ventana.
- **2.1.3**: **la vista previa, renovada, y la bandeja nítida**.
  - **Música en la vista previa**: al pasar el ratón por Spotify, Chrome, Edge... (el programa que pone la música),
    una fila con la canción y anterior, pausa o seguir y siguiente.
  - **Vista previa a juego con los menús**: esquinas redondeadas, borde suave, el icono del programa junto al título,
    la ventana bajo el ratón en cápsula y la X y la chincheta en su círculo.
  - **Iconos ocultos nítidos**: los iconos de la bandeja se ven a su tamaño real, sin estirarlos (antes salían
    grandes y pixelados).
- **2.1.2**: **más limpia y un aviso de micro silenciado**.
  - **Micro silenciado**: si un programa (Discord, Teams...) usa el micrófono mientras está silenciado en Windows, el
    icono de la bandeja se pone rojo y tachado, la isla lo dice y sale un aviso; un clic lo activa.
  - **Dock**: sin rayas entre cápsulas, una sola señal de música en la isla, el micro del tamaño de los demás iconos,
    la fecha no repite el día del anillo y el globo de avisos va a la altura de la hora.
  - **Menús**: los automáticos de Modos son interruptores, Sonido no repite la salida y trae «Silenciar», Foco más
    compacto, el Inicio con tu nombre en mayúscula y los anclados en dos líneas, y la luna del paisaje bien a la vista.
    Con letras anchas (Tokyo), el texto de las tarjetas ya no se corta.
  - **Actualizador**: rechaza también los archivos con rutas que empiezan por «/».
- **2.1.1**: clave de firma nueva para las actualizaciones. Si tienes una versión anterior, reinstálala una vez con el
  comando de PowerShell; desde ahí se actualiza sola.
- **2.1.0**: **un dock más sólido y menús nuevos**.
  - **Más sólido**: con la opacidad a medias el dock tapa más (el 50 % tapa el 70 %) y difumina más lo de detrás; el
    filo no se apaga, la sombra es más marcada y lleva un filo de luz por dentro. Las píldoras se distinguen mejor.
  - **La hora**: cifras del mismo ancho (la píldora ya no cambia de tamaño cada minuto), la fecha en el color suave del
    tema y el globo de avisos dentro de la hora, del color de acento.
  - **Anillo del día**: a la izquierda de la hora, un círculo con el número del día. Con el temporizador o el pomodoro
    se vuelve una cuenta atrás con los minutos que quedan dentro (en el descanso, del segundo color del tema); clic,
    quitarlo. Se quita en Funciones → «Anillo junto a la hora».
  - **Menos repetido**: el modo y el Turbo van juntos en una sola cápsula («Juego | 59:56») y la isla ya no repite lo
    que se ve en el dock (el micrófono en uso, el temporizador, el modo y el Turbo).
  - **Menús a juego con la barra**: el paisaje del tema al pie, los botones de una línea en cápsula, como en el dock, y
    en el Inicio un saludo con la fecha.
  - **La tecla Windows** abre siempre el Inicio de la barra (con «Inicio de la barra» elegido), también nada más
    arrancar, y ya no se abre a la vez el de Windows.
  - **Panel de sonido**: al pulsar el volumen se abre en *Sonido*, con el volumen grande, la salida, un **mezclador**
    (cada programa con sonido abierto, con su icono y su volumen; clic en el icono, silenciarlo) y el **volumen del
    micrófono**. Las pestañas son ahora Sonido, Rápido (Wi-Fi, Bluetooth, avión, enfoque, juego, brillo y el mouse),
    Modos y Foco. El texto del Turbo ya no se pisa con su duración.
  - **Iconos nuevos** en los menús: cada uno en su insignia del color del tema, como en Configuración de Windows 11.
  - **Iconos ocultos**: con título, iconos más grandes, una **chincheta** para dejar cada uno en la barra y un atajo a
    los ajustes de la bandeja de Windows.
  - **Inicio**: más ancho, con **tu cuenta** (iniciales y nombre), **las carpetas de siempre** (Descargas, Documentos,
    Imágenes, Música, Vídeos, Este equipo) y los recientes **con su icono y cuándo** se abrieron.
  - **Fuera el buscador de Alt+Espacio**: Windows ya tiene el suyo. La lupa y el clic central en Inicio abren la
    búsqueda de Windows (Win+S); las órdenes («turbo 30», «10 min», «pomodoro»…) se escriben en el menú Inicio de la
    barra. Alt+Espacio queda libre.
- **2.0.1**: el buscador de Alt+Espacio queda encima del dock, separado, en vez de taparlo a medias.
- **2.0.0**: **el dock**.
  - **Un dock en lugar de la barra**: una pieza que flota en el centro, con los iconos grandes que crecen al pasar el
    ratón. En un lado de la pantalla se convierte en una columna, y *Se esconde sola* sigue funcionando.
  - **El dock se hace buscador**: con Alt+Espacio la pieza del dock crece hasta ser el buscador, con su color y sus
    esquinas, y con Esc vuelve a encogerse en el dock. Con el campo vacío salen **accesos rápidos**: Wi-Fi,
    Bluetooth, Sonido, Concentración, Captura y Ajustes, y debajo el **volumen y el brillo** (el brillo, en pantallas
    que lo dejan cambiar). Se manejan con el ratón o con ← → e Intro (RePág y AvPág en los deslizadores).
  - **El buscador convierte unidades** («10 km a millas», «100 f en c», «2 gb a mb»), sin conexión, y encuentra tus
    **archivos recientes**; sin texto, los tres últimos salen bajo las apps que más usas.
  - **Los temas**: Windows Bar (como Windows 11), Aurora, Bosque, Mínimo, Píxel, Sakura y Tokyo, en *Barra → Tema*.
    Cada uno con su **fondo dibujado** dentro del dock: Mica con los colores de tu fondo de pantalla, cintas de
    aurora, pinos con luna y luciérnagas, una rejilla de puntos, una noche de 8 bits, ramas de cerezo, una ciudad con
    lluvia. El dibujo va en los extremos y se aparta detrás de los iconos para que se lean.
  - **Iconos más nítidos**: a 128 px, sin el margen transparente de cada programa (todos del mismo tamaño), y los
    de las apps que corren dentro de otro programa con su icono grande.
  - **Estilo**: rayas finas entre grupos, un punto bajo cada programa abierto y una píldora bajo el activo, el estado
    y la hora en píldoras y una sombra suave (dura en Píxel). *Barra → Lupa*: sin lupa, suave, normal o grande.
  - **Transparencia regulable**, de opaca a transparente, con acrílico que difumina lo de detrás. *Automática*: opaca con
    una ventana maximizada delante y de vidrio sobre el escritorio.
  - **Isla dinámica** dentro del dock: junto a la hora sale lo que está en marcha (micrófono en uso, temporizador o
    pomodoro, concentración, descargas, Turbo, el modo y la música), con su aro de progreso y un punto por cada una de
    las demás. Un clic abre un panel con todas y sus botones.
  - **Órdenes en el buscador**: «turbo 30», «foco 45», «juego», «vol 50», «parar»… salen primero y se hacen con Intro.
  - **Línea de luz**: la raya de acento que se desliza a la ventana activa lleva un halo y late despacio cuando un
    programa pide atención.
  - **Menú corto** en tres secciones: Barra, Isla y Funciones.
  - **Fuera**: los formatos (Barra, Compacta, Isla, Islas, Flotante…; todos pasan solos al dock), la alineación de los
    iconos (el dock va siempre en el centro), las gamas de color y paletas, los preajustes, el tema por hora y por
    programa, la opacidad por tema y los estilos de widgets e iconos. Al actualizar se conservan el tema y la opacidad.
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

## Uso

| Dónde | Qué hace |
|---|---|
| Reloj, volumen o un hueco | Clic derecho: menú de ajustes |
| Programa | Pasar el ratón: vista previa de todas sus ventanas · Clic: activar o minimizar (con varias, elegir) · Rueda: su volumen (si tiene sonido abierto; si no, o con Mayús, pasar de una ventana a otra) · Clic central: abrir otra · Clic derecho: menú con su lista de saltos (tareas y recientes) · Arrastrar: cambiar de sitio · Soltar archivos encima: se abren con él (un momento encima: su ventana pasa delante) |
| Volumen | Con la red y la batería al lado · Clic: panel de control (o el de Windows, en *Funciones*) · Rueda: volumen · Clic central: silencio |
| Reloj | Clic: calendario · Clic central: notificaciones · A su lado, el temporizador en marcha (clic: quitarlo) y la isla del modo y el Turbo (clic: centro de mando); en el dock horizontal, la pastilla de actividades (clic: su panel) |
| Bandeja | Como Windows 11: los iconos van tras la flecha «˄» salvo los que fijes · Clic central en un icono: dejarlo a la vista o guardarlo tras la flecha (también en el menú) · Clic en la flecha: ver los ocultos · Micrófono naranja: algún programa lo está usando (pasar el ratón: cuál; clic: privacidad) |
| Inicio | Clic: menú Inicio · Clic derecho: menú Win+X · Clic central: buscador |

Ajustes en `%LOCALAPPDATA%\barra-temas\ajustes.json`: `tema`, `opacidad` (0–100), `transparencia_auto`,
`modo_juego` y `modos` (el modo, los tuyos, los automáticos y el Turbo; lo de hoy, en `hoy.json`). Errores en `barra.log`, al lado
(ver [Si se cae](#si-se-cae)).

## Atajos de teclado

| Atajo | Qué hace |
|---|---|
| Win+1…0 | Abrir, traer al frente o minimizar ese botón; con varias ventanas, pasar de una a otra |
| Win+Mayús+1…0 | Abrir otra ventana (con Ctrl, como administrador) |
| Win+Ctrl+1…0 | Ir a su última ventana |
| Win+Alt+1…0 | Su menú |
| Alt+Espacio | [Buscar](#buscar) |
| Win+T · Win+B | Elegir un botón · un icono de la bandeja. Flechas para moverse, Intro, Esc, tecla Menú |

Los demás (Win+A, N, S, X, W, E…) son de Windows y siguen igual. El proceso que los atiende solo intercepta teclas con
Windows pulsada o eligiendo con las flechas, y descansa en modo juego. Con una ventana de administrador delante no llegan.

## Buscar

**Alt+Espacio** (o el clic central en Inicio, o la lupa) abre la búsqueda de la barra, en todas las disposiciones y con
los colores del tema: programas, ventanas abiertas, archivos recientes, carpetas, páginas de Configuración, cuentas,
unidades, temas y órdenes. Flechas e Intro para elegir; Esc borra lo escrito y, vacía, la cierra. Se apaga en
Ajustes → «Buscar con Alt + Espacio»: entonces el atajo vuelve a ser de Windows y la lupa abre su búsqueda (Win+S). Si
otro programa ya usa ese atajo, Ajustes lo dice.

El menú Inicio de la barra sigue buscando dentro de él: aplicaciones (también
las de la Tienda y los juegos de Steam), páginas de Configuración, archivos recientes, ventanas abiertas, cuentas
(`2*(3+4)`, `15% de 80`) y unidades («10 km a millas»). Ahí también se escriben temporizadores («5 min», «pomodoro 50/10»)
y órdenes: «turbo 30» (o «turbo off»), «foco 45», «juego», «llamada», «relax» o «normal», «vol 50» y «parar». Todo es
local. La lupa se quita en *Funciones → Barra de búsqueda junto a Inicio*.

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

## Dock y transparencia

La barra es un dock: una pieza en el centro de la pantalla con Inicio, tus programas, la bandeja y la hora, y los iconos
crecen bajo el ratón. Abajo o arriba es una fila; a la izquierda o a la derecha, una columna. Los formatos de antes
(`formatos` en los ajustes) pasan solos al dock. *Cápsulas* (*Barra → Más*) pone cada grupo de la derecha en su píldora.
*Esconderse → Se esconde sola* deja una rayita en el borde: el dock sale al llevar el ratón allí, y las ventanas
maximizadas ocupan toda la pantalla.

*Opacidad* va de opaca a transparente en pasos de 10 (`"opacidad": 70`); lo de detrás se difumina como el acrílico de
Windows (se quita en *Transparencia*). Con *Automática* el dock se vuelve opaco mientras la ventana de delante está
maximizada. Por debajo del 60 % el texto lleva contorno, y si el fondo de pantalla es claro detrás pasa a oscuro.

## Isla dinámica

En el dock, junto a la hora sale una pastilla con lo más importante que está en marcha (`barra/actividades.py`),
en este orden: micrófono en uso, temporizador o pomodoro, concentración, descargas o copias, Turbo con lo que le queda,
el modo activo y la música. Lleva su icono (o la carátula, o el icono del programa), su texto y, si tiene medida, un aro
que se llena; las demás actividades son puntos de su color. Clic: un panel con todas y sus botones (parar, ir, quitar
Turbo, salir del modo, anterior/pausa/siguiente). Rueda sobre la música: su volumen; clic central: pausa. Los avisos
(canción nueva, red, batería, programas que te llaman, el pomodoro hecho) salen en esa misma pastilla, con sus botones,
y se apartan solos (*Isla → Cuánto duran los avisos*). En una columna (dock a un lado) no cabe: los avisos y la música
van dentro de la hora si se elige en *Isla → Avisos*.

## Posición de la barra

Abajo, arriba, a la izquierda o a la derecha: en el menú o arrastrando un hueco vacío del dock hacia ese borde.

## Iconos

El dock va siempre en el centro: Inicio y los programas en medio, y lo demás a los lados. Si no cabe todo, se esconde
primero el título, la música, los widgets y los medidores. Los programas van con su icono original.

## Menú y recursos

Clic derecho en el reloj: el menú de ajustes. A la izquierda, un buscador (o escribe sin más: «opacidad», «reloj»), las
tres secciones y lo rápido (Concentración, Modo juego, Avisos de la isla, Atajos):

- **Barra**: tema, posición, opacidad y transparencia, lupa (cuánto crecen los iconos), esconderse, widgets (tiempo, medidores, campo de búsqueda,
  vista de tareas), iconos y bandeja, animaciones y menús.
- **Isla**: los avisos y cuánto duran, y el anillo del temporizador en la hora.
- **Funciones**: buscador, pomodoro, lo que se ve en los botones (Prisma, progreso, marcas, pilas, la raya que se
  desliza), panel de control, calendario, botón Inicio, estante, espacios y, al final, la versión y las actualizaciones,
  *Arrancar con Windows*, y exportar, importar o restablecer los ajustes.

Arriba, la vista previa sobre tu fondo de escritorio prueba cada opción al pasar el ratón. Tras cada cambio, *Deshacer*
(o Ctrl+Z) durante unos segundos; lo que no se puede probar antes (restablecer) pregunta primero. Las miniaturas de los temas
(el principio del dock) se rehacen con `py barra.pyw --miniaturas`. *Animaciones* regula cuánto se redibuja.

## Si se cae

El vigilante devuelve la barra de Windows al momento y vuelve a abrir esta, como mucho 3 veces en 5 minutos. No la
reabre si la cierras tú, con el atajo de emergencia o con el .bat, ni al apagar el equipo.

En `barra.log` queda cada cierre con su motivo: el código de salida y qué suele querer decir (fallo de memoria, la
cerró otro programa, no respondía…). Si cayó de golpe, debajo va dónde estaba cada hilo (lo deja `faulthandler` en
`barra-fallo.log`). Los errores de Python que no la tiran también se anotan, cada uno como mucho una vez por minuto.

Para probar código nuevo sin que cuente como caída: `py -m barra.vigilante --recargar` la cierra y la vuelve a abrir.

## Para desarrollar

Cada tema es una carpeta en `temas/` con su `tema.json` (colores, letra, radio, el logo, los momentos del día) y, si lo
tiene, `Fondo.qml` (su paisaje). `barra/temas.py` lo convierte en dock (`con_formato`). Para ver cada tema y posición sin
tocar nada: `py barra.pyw --vista CARPETA`.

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
- `barra/iconos.py`: el color propio de cada icono (Prisma).
- `barra/saltos.py`: listas de saltos (IApplicationResolver, IApplicationDocumentLists y CustomDestinations).
- `barra/red.py`: Wi-Fi, conexión y batería. `qml/Calendario.qml`: el calendario. `barra/isla.py`: los avisos sueltos (sin la pastilla de la isla).
- `barra/actividades.py`, `qml/PanelIsla.qml`: las actividades en vivo de la isla dinámica y su panel.
- `barra/programas.py`: nombre real de los programas y agrupación.
- `barra/buscador.py`, `barra/apps.py`: el buscador que crece desde el dock (con los accesos rápidos y el temporizador)
  y la lista de aplicaciones de `shell:AppsFolder`.
- `barra/audio.py`: las sesiones de sonido de cada programa: quién usa el micrófono y el volumen por programa.
- `barra/atencion.py`: programas que piden atención.
- `barra/ajustes.py`: ajustes guardados y programas anclados.

Pruebas: `py -m unittest discover -s tests`

## Privacidad

Sin telemetría. Con quién se conecta, cuándo y cómo quitarlo: [PRIVACIDAD.md](PRIVACIDAD.md).

## Licencia

[MIT](LICENSE). El instalador incluye Python y Qt/PySide6, con sus licencias en `licenses`.

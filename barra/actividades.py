"""Las actividades en vivo de la isla dinámica: lo que está pasando ahora (micrófono, temporizador,
concentración, descargas, Turbo, un modo, música), ordenado de más a menos importante.

La isla enseña la primera en su pastilla y un punto por cada una de las demás; al pulsarla se abre un
panel con todas. Cada actividad es un diccionario que QML lee tal cual:

- id: "microfono", "cuenta", "foco", "descarga", "turbo", "modo" o "musica"
- icono: un glifo de Segoe Fluent Icons; imagen: una url (carátula, icono del programa) o ""
- disco: la carátula recortada en redondo (la música, 2.2) o ""
- texto: lo corto de la pastilla; titulo y detalle: lo del panel
- parte: 0..1 lo que lleva (un aro o una barra), o -1 si no tiene medida
- tono: "acento", "acento2" (descanso), "aviso" (naranja) o "alerta" (rojo)
"""

ORDEN = ("microfono", "cuenta", "foco", "descarga", "turbo", "modo", "musica")
MIC_MUDO = "\uF781"
MIC, RELOJ, LUNA, DESCARGA, RAYO, NOTA = "", "", "", "", "", ""


def _minutos(segundos):
    m = max(1, round(segundos / 60))
    return f"{m // 60} h {m % 60:02d} min" if m >= 60 else f"{m} min"


def juntar(microfono=(), cuenta=None, concentrado=False, progreso=None, modos=None, cancion=None, micro_mudo=False):
    """Las actividades que hay, en el orden de ORDEN.

    `microfono`: nombres de los programas que graban; `cuenta`: barra.cuenta; `progreso`: barra.progresoReloj;
    `modos`: modos.estado; `cancion`: barra.cancion; `micro_mudo`: el micrófono está silenciado en Windows (o a 0)
    mientras alguien graba: nadie te oye. Cualquiera puede faltar o venir vacío."""
    hay = []
    quien = [n for n in microfono or () if n]
    if quien and micro_mudo:
        hay.append({"id": "microfono", "icono": MIC_MUDO, "imagen": "", "mudo": True,
                    "texto": f"Micro silenciado · {quien[0]}" if len(quien) == 1 else "Micro silenciado",
                    "titulo": "Micrófono silenciado", "detalle": ", ".join(quien) + (" lo usa" if len(quien) == 1 else " lo usan")
                    + ", pero no te oye", "parte": -1, "tono": "alerta"})
    elif quien:
        hay.append({"id": "microfono", "icono": MIC, "imagen": "", "texto": f"Micrófono · {quien[0]}" if len(quien) == 1 else f"Micrófono · {len(quien)}",
                    "titulo": "Micrófono en uso", "detalle": ", ".join(quien), "parte": -1, "tono": "aviso"})
    c = cuenta or {}
    if c.get("texto"):
        descanso = c.get("fase") == "descanso"
        nombre = "Descanso" if descanso else "Pomodoro" if c.get("pomodoro") else "Temporizador"
        hay.append({"id": "cuenta", "icono": "" if descanso else RELOJ, "imagen": "",
                    "texto": c["texto"] if c.get("hecho") else f"{nombre} {c['texto']}",
                    "titulo": "¡Tiempo!" if c.get("hecho") else nombre,
                    "detalle": "Hecho" if c.get("hecho") else "quedan " + c["texto"],
                    "parte": float(c.get("parte") or 0), "tono": "acento2" if descanso else "acento"})
    if concentrado:
        hay.append({"id": "foco", "icono": LUNA, "imagen": "", "texto": "Concentración", "titulo": "Concentración",
                    "detalle": "Solo avisos importantes; tiempo, medidores y música escondidos", "parte": -1, "tono": "acento"})
    p = progreso or {}
    if p.get("estado"):
        medido = p["estado"] != "indeterminado"
        valor = max(0, min(100, int(p.get("valor") or 0)))
        estado = {"pausa": " (en pausa)", "error": " (con error)"}.get(p["estado"], "")
        mas = int(p.get("mas") or 0)
        hay.append({"id": "descarga", "icono": DESCARGA, "imagen": p.get("icono") or "",
                    "texto": f"{valor} %" if medido else "Trabajando",
                    "titulo": (p.get("nombre") or "Descarga") + (f" · {valor} %" if medido else ""),
                    "detalle": ("Trabajando" if not medido else "En marcha") + estado + (f" · y {mas} más" if mas else ""),
                    "parte": valor / 100 if medido else -1,
                    "tono": "alerta" if p["estado"] == "error" else "aviso" if p["estado"] == "pausa" else "acento"})
    m = modos or {}
    if m.get("turbo"):
        queda = m.get("turboQueda", -1)
        con_tiempo = isinstance(queda, (int, float)) and queda >= 0
        hay.append({"id": "turbo", "icono": RAYO, "imagen": "", "texto": f"Turbo {_minutos(queda)}" if con_tiempo else "Turbo",
                    "titulo": "Turbo", "detalle": f"quedan {_minutos(queda)}" if con_tiempo else "hasta que lo quites",
                    "parte": float(m.get("turboParte", 1.0)) if con_tiempo else -1, "tono": "alerta"})
    if m.get("activo"):
        hay.append({"id": "modo", "icono": m.get("glifo") or "", "imagen": "", "texto": m.get("nombre") or m["activo"],
                    "titulo": "Modo " + (m.get("nombre") or m["activo"]),
                    "detalle": "puesto solo" if m.get("fuente") == "auto" else "", "parte": -1, "tono": "acento"})
    s = cancion or {}
    if s.get("titulo") and s.get("sonando"):
        hay.append({"id": "musica", "icono": NOTA, "imagen": s.get("portada") or "", "disco": s.get("portadaDisco") or "", "texto": s["titulo"],
                    "titulo": s["titulo"], "detalle": s.get("artista") or "", "parte": -1, "tono": "acento"})
    for a in hay:
        a.setdefault("disco", "")        # la carátula en redondo (solo la música la lleva)
    return sorted(hay, key=lambda a: ORDEN.index(a["id"]))

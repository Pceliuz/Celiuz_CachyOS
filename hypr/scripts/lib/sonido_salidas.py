#!/usr/bin/env python3
"""
hypr/scripts/lib/sonido_salidas.py — por donde sale el sonido y por donde
entra la voz: la lista de salidas y microfonos con nombres que se entienden, y
el cambio de una a otra. Lo usa el panel de sonido (sonido-panel.py) y se puede
llamar a mano. Sin GTK: las pruebas lo ejecutan sin pantalla.

QUE SE ENSEÑA
-------------
Las salidas y entradas DE VERDAD: las de un aparato (`device.id`). Fuera las
virtuales (el `easyeffects_sink`, un sink nulo), los monitores, y las que
tienen todos sus puertos «not available» (el jack de auriculares sin nada
enchufado, la entrada de linea vacia). El nombre no es el del chip («Ryzen HD
Audio Controller Estéreo analógico») sino lo que hay enchufado: «Parlantes» si
el puerto es la linea de salida o el altavoz, «Auriculares (jack)», «Pantalla
GS27QCA» para un HDMI; un aparato USB o Bluetooth, con su nombre.

CAMBIAR DE SALIDA
-----------------
Se cambia la PREDETERMINADA, no la de una app. Con EasyEffects es lo unico que
sirve: las apps suenan por su sink virtual y EasyEffects manda lo procesado a
la predeterminada; mover una app en pavucontrol no dura, EasyEffects la vuelve
a coger (medido el 2026-12-06). Y lo que suene directo a otra salida de verdad
—una app que alguien movio a mano y WirePlumber recuerda— se mueve tambien.
Lo que va a una virtual se deja: esa ya sigue a la predeterminada.

EL MICROFONO SIGUE A LOS AUDIFONOS
----------------------------------
Unos audifonos USB con microfono (el mismo aparato da salida y entrada) se
llevan el microfono al elegirlos, y al dejarlos vuelve el de antes (apuntado en
$XDG_STATE_HOME/celiuz/sonido.json). Los de Bluetooth NO: usar su microfono
pasa el enlace a manos libres, y la musica baja a calidad de telefono.

SI EL BLUETOOTH NO SUENA
------------------------
Unos audifonos pueden estar conectados y no aceptar el audio: el nodo pasa a
«error» y el diario dice «Failure in Bluetooth audio transport» (pasó el
2026-12-06 con unos BlackShark V3 X, con AAC y con SBC). Sin avisar no se oye
NADA y no se sabe por que. `vigilar_error()` lo mira unos segundos despues de
cambiar, y quien cambia vuelve a la salida de antes y lo dice.

USO
---
    sonido_salidas.py ver                 lo que hay, en texto
    sonido_salidas.py salida NOMBRE       usar esa salida (nombre del nodo)
    sonido_salidas.py micro NOMBRE        usar ese microfono
"""

import json
import os
import subprocess
import sys
import time

PLAZO = 5
VIRTUAL = ("true", "1")

# Glifos (Nerd Font)
G_PARLANTE = "\U000F04C3"
G_AURICULAR = "\U000F02CB"
G_CASCO = "\U000F02CE"
G_PANTALLA = "\U000F0379"
G_BT = "\U000F00AF"
G_MICRO = "\U000F036C"
G_WEBCAM = "\U000F0567"


def _pactl_json(*args):
    try:
        r = subprocess.run(["pactl", "-f", "json"] + list(args), capture_output=True,
                           text=True, timeout=PLAZO, env=dict(os.environ, LC_ALL="C"))
    except (OSError, subprocess.TimeoutExpired):
        return None
    if r.returncode != 0:
        return None
    try:
        return json.loads(r.stdout or "null")
    except ValueError:
        return None


def _pactl(*args):
    try:
        return subprocess.run(["pactl"] + list(args), capture_output=True, text=True,
                              timeout=PLAZO).returncode == 0
    except (OSError, subprocess.TimeoutExpired):
        return False


def estados_pw():
    """{node.name: estado} de PipeWire. pactl no dice «error»: lo dice pw-dump."""
    try:
        r = subprocess.run(["pw-dump"], capture_output=True, text=True, timeout=PLAZO)
        objetos = json.loads(r.stdout or "[]")
    except (OSError, subprocess.TimeoutExpired, ValueError):
        return {}
    estados = {}
    for o in objetos:
        if o.get("type") != "PipeWire:Interface:Node":
            continue
        info = o.get("info") or {}
        nombre = (info.get("props") or {}).get("node.name")
        if nombre:
            estados[nombre] = info.get("state") or ""
    return estados


# --- Leer -------------------------------------------------------------------------

def leer():
    """Todo lo que hace falta, de una vez. None si no hay servidor de sonido."""
    info = _pactl_json("info")
    sinks = _pactl_json("list", "sinks")
    sources = _pactl_json("list", "sources")
    if info is None or sinks is None or sources is None:
        return None
    return {
        "salida": info.get("default_sink_name") or "",
        "micro": info.get("default_source_name") or "",
        "sinks": sinks,
        "sources": sources,
        "entradas": _pactl_json("list", "sink-inputs") or [],
        "capturas": _pactl_json("list", "source-outputs") or [],
    }


def _props(n):
    return n.get("properties") or {}


def es_real(n):
    """De un aparato, no virtual ni monitor."""
    p = _props(n)
    if p.get("node.virtual") in VIRTUAL or not p.get("device.id"):
        return False
    if p.get("device.class") == "monitor" or n.get("name", "").endswith(".monitor"):
        return False
    return True


def enchufado(n):
    """False solo si TODOS sus puertos dicen «not available» (nada enchufado)."""
    puertos = n.get("ports") or []
    if not puertos:
        return True
    return any(p.get("availability") != "not available" for p in puertos)


def _puerto(n):
    return (n.get("active_port") or "").lower()


def _desc_puerto(n):
    act = n.get("active_port")
    for p in n.get("ports") or []:
        if p.get("name") == act:
            return p.get("description") or ""
    return ""


def es_hdmi(n):
    return "hdmi" in n.get("name", "").lower() or _puerto(n).startswith(("hdmi", "iec958"))


def dispositivos_con_micro(datos):
    return {_props(s).get("device.id") for s in datos["sources"] if es_real(s)}


def es_casco(n, datos):
    """Unos audifonos con microfono que NO son Bluetooth: el mismo aparato USB
    da salida y entrada (o se anuncia como casco y no es de una tarjeta)."""
    p = _props(n)
    if p.get("device.bus") == "bluetooth" or p.get("device.api") == "bluez5":
        return False
    if p.get("device.form_factor") in ("headset", "headphone") and p.get("device.bus") != "pci":
        return True
    return p.get("device.bus") == "usb" and p.get("device.id") in dispositivos_con_micro(datos)


def nombre_salida(n):
    p = _props(n)
    bus = p.get("device.bus")
    puerto = _puerto(n)
    if es_hdmi(n):
        nick = p.get("node.nick") or ""
        generico = not nick or nick.lower().startswith(("hdmi", "hda", "nvidia", "intel"))
        return "HDMI" if generico else "Pantalla %s" % nick
    if bus == "pci" or (bus not in ("usb", "bluetooth") and puerto.startswith("analog")):
        if "headphone" in puerto:
            return "Auriculares (jack)"
        if "speaker" in puerto or "lineout" in puerto:
            return "Parlantes"
    return p.get("device.description") or n.get("description") or n.get("name", "?")


def nombre_micro(n):
    p = _props(n)
    if p.get("device.bus") == "pci":
        desc = _desc_puerto(n)
        if desc:
            return desc
    return p.get("device.description") or n.get("description") or n.get("name", "?")


def _tipo(n):
    p = _props(n)
    if p.get("device.bus") == "bluetooth" or p.get("device.api") == "bluez5":
        return "Bluetooth"
    if es_hdmi(n):
        return "HDMI"
    if p.get("device.bus") == "usb":
        return "USB"
    return "Jack"


def glifo_salida(n, datos):
    p = _props(n)
    if es_hdmi(n):
        return G_PANTALLA
    if p.get("device.bus") == "bluetooth":
        return G_CASCO if p.get("device.form_factor") == "headset" else G_AURICULAR
    if es_casco(n, datos):
        return G_CASCO
    if "headphone" in _puerto(n) or p.get("device.form_factor") == "headphone":
        return G_AURICULAR
    return G_PARLANTE


def salidas(datos, estados=None):
    """[{nombre, titulo, detalle, glifo, actual, error, volumen, mudo}], la
    actual primero."""
    estados = estados or {}
    filas = []
    for n in datos["sinks"]:
        if not es_real(n) or not enchufado(n):
            continue
        detalle = _tipo(n)
        if es_casco(n, datos):
            detalle += " · con micrófono"
        filas.append({
            "nombre": n["name"],
            "titulo": nombre_salida(n),
            "detalle": detalle,
            "glifo": glifo_salida(n, datos),
            "actual": n["name"] == datos["salida"],
            "error": estados.get(n["name"]) == "error",
            "volumen": volumen(n),
            "mudo": bool(n.get("mute")),
        })
    _desempatar(filas)
    filas.sort(key=lambda f: not f["actual"])
    return filas


def micros(datos):
    filas = []
    for n in datos["sources"]:
        if not es_real(n) or not enchufado(n):
            continue
        p = _props(n)
        detalle = _tipo(n)
        if p.get("device.api") == "bluez5":
            detalle = "Bluetooth · la música baja a calidad de teléfono"
        filas.append({
            "nombre": n["name"],
            "titulo": nombre_micro(n),
            "detalle": detalle,
            "glifo": G_WEBCAM if p.get("device.form_factor") == "webcam" else G_MICRO,
            "actual": n["name"] == datos["micro"],
            "error": False,
            "volumen": volumen(n),
            "mudo": bool(n.get("mute")),
        })
    _desempatar(filas)
    filas.sort(key=lambda f: not f["actual"])
    return filas


def _desempatar(filas):
    """Dos con el mismo titulo (dos HDMI sin nombre, dos «Parlantes») se
    distinguen con el detalle."""
    vistos = {}
    for f in filas:
        vistos.setdefault(f["titulo"], []).append(f)
    for grupo in vistos.values():
        if len(grupo) > 1:
            for i, f in enumerate(grupo, 1):
                f["titulo"] = "%s %d" % (f["titulo"], i)


def volumen(n):
    """El volumen en %, el del primer canal (como lo enseña waybar)."""
    for canal in (n.get("volume") or {}).values():
        txt = str(canal.get("value_percent", "")).strip().rstrip("%")
        try:
            return int(txt)
        except ValueError:
            pass
    return None


def _nodo(lista, nombre):
    for n in lista:
        if n.get("name") == nombre:
            return n
    return None


# --- Lo que se recuerda ---------------------------------------------------------

def _ruta_estado():
    base = os.environ.get("XDG_STATE_HOME") or os.path.expanduser("~/.local/state")
    return os.path.join(base, "celiuz", "sonido.json")


def recuerdo():
    try:
        with open(_ruta_estado()) as f:
            d = json.load(f)
        return d if isinstance(d, dict) else {}
    except (OSError, ValueError):
        return {}


def apuntar(**cambios):
    d = recuerdo()
    d.update(cambios)
    ruta = _ruta_estado()
    try:
        os.makedirs(os.path.dirname(ruta), exist_ok=True)
        tmp = ruta + ".nuevo"
        with open(tmp, "w") as f:
            json.dump(d, f, indent=2)
        os.replace(tmp, ruta)
    except OSError:
        pass


# --- Cambiar ----------------------------------------------------------------------

def _mover(datos, lista, clave_destino, destinos, nuevo, orden):
    """Mueve a `nuevo` los flujos que van a otro nodo REAL. `destinos` es la
    lista de sinks o sources, para saber cual es real."""
    por_indice = {n.get("index"): n for n in destinos}
    for fl in lista:
        p = _props(fl)
        if p.get("application.id") == "org.PulseAudio.pavucontrol":
            continue     # sus medidores de nivel van donde los pone el
        actual = por_indice.get(fl.get(clave_destino))
        if actual is None or not es_real(actual) or actual.get("name") == nuevo:
            continue
        _pactl(orden, str(fl["index"]), nuevo)


def _poner_micro(datos, nombre):
    if datos["micro"] != nombre:
        _pactl("set-default-source", nombre)
        _mover(datos, datos["capturas"], "source", datos["sources"], nombre,
               "move-source-output")


def usar_salida(nombre, datos=None):
    """Pone `nombre` de salida predeterminada (y el microfono que toque).
    Devuelve (ok, mensaje)."""
    datos = datos or leer()
    if datos is None:
        return False, "No contesta el servidor de sonido."
    nueva = _nodo(datos["sinks"], nombre)
    if nueva is None:
        return False, "Esa salida ya no está."
    if not _pactl("set-default-sink", nombre):
        return False, "No pude cambiar la salida."
    _mover(datos, datos["entradas"], "sink", datos["sinks"], nombre, "move-sink-input")

    micro_actual = _nodo(datos["sources"], datos["micro"])
    if es_casco(nueva, datos):
        mic = next((s for s in datos["sources"] if es_real(s) and
                    _props(s).get("device.id") == _props(nueva).get("device.id")), None)
        if mic is not None and mic["name"] != datos["micro"]:
            if micro_actual is not None and not _de_casco(micro_actual, datos):
                apuntar(micro_antes=datos["micro"])
            _poner_micro(datos, mic["name"])
    elif micro_actual is not None and _de_casco(micro_actual, datos):
        # Se dejan los audifonos: vuelve el microfono de antes, si sigue ahi.
        antes = recuerdo().get("micro_antes")
        nodo = _nodo(datos["sources"], antes) if antes else None
        if nodo is not None and es_real(nodo) and enchufado(nodo):
            _poner_micro(datos, antes)
    return True, ""


def _de_casco(fuente, datos):
    """El microfono es de unos audifonos USB (de un aparato que tambien da salida)."""
    dev = _props(fuente).get("device.id")
    return any(es_casco(s, datos) and _props(s).get("device.id") == dev
               for s in datos["sinks"] if es_real(s))


def usar_micro(nombre, datos=None):
    datos = datos or leer()
    if datos is None:
        return False, "No contesta el servidor de sonido."
    nodo = _nodo(datos["sources"], nombre)
    if nodo is None:
        return False, "Ese micrófono ya no está."
    if not _de_casco(nodo, datos):
        apuntar(micro_antes=nombre)
    _poner_micro(datos, nombre)
    return True, ""


def vigilar_error(nombre, segundos=8.0, paso=0.25):
    """True si el nodo pasa a «error» en esos segundos (el Bluetooth que no
    acepta el audio). Solo tiene sentido con algo sonando."""
    limite = time.monotonic() + segundos
    while time.monotonic() < limite:
        if estados_pw().get(nombre) == "error":
            return True
        time.sleep(paso)
    return False


def es_bluetooth(nombre, datos):
    n = _nodo(datos["sinks"], nombre)
    return n is not None and _props(n).get("device.api") == "bluez5"


AVISO_BT = ("%s no reciben el sonido por Bluetooth (falla el enlace). Vuelvo a %s. "
            "Apágalos y préndelos, o usa su dongle USB si tienen.")


def cambiar_con_red(nombre, al_fallar=None):
    """usar_salida y, si es Bluetooth, mirar que suene; si falla, volver a la
    de antes. Devuelve (ok, mensaje). Bloquea hasta ~8 s con Bluetooth."""
    datos = leer()
    if datos is None:
        return False, "No contesta el servidor de sonido."
    antes = datos["salida"]
    ok, msg = usar_salida(nombre, datos)
    if not ok or not es_bluetooth(nombre, datos) or not antes or antes == nombre:
        return ok, msg
    if vigilar_error(nombre):
        usar_salida(antes)
        titulo = next((f["titulo"] for f in salidas(datos) if f["nombre"] == nombre), nombre)
        destino = next((f["titulo"] for f in salidas(datos) if f["nombre"] == antes), antes)
        return False, AVISO_BT % (titulo, destino)
    return True, ""


def poner_volumen(nombre, pct, micro=False):
    return _pactl("set-source-volume" if micro else "set-sink-volume", nombre,
                  "%d%%" % max(0, min(150, int(pct))))


def poner_mudo(nombre, mudo, micro=False):
    return _pactl("set-source-mute" if micro else "set-sink-mute", nombre,
                  "1" if mudo else "0")


# --- La linea de ordenes -----------------------------------------------------------

def ver():
    datos = leer()
    if datos is None:
        print("No contesta el servidor de sonido (pactl).", file=sys.stderr)
        return 1
    estados = estados_pw()
    print("SALIDAS")
    for f in salidas(datos, estados):
        print("  %s %-26s %-28s %s%s%s" % (
            "*" if f["actual"] else " ", f["titulo"], f["detalle"],
            "" if f["volumen"] is None else "%d%%" % f["volumen"],
            " mudo" if f["mudo"] else "", "  [ERROR]" if f["error"] else ""))
        print("      %s" % f["nombre"])
    print("MICRÓFONOS")
    for f in micros(datos):
        print("  %s %-26s %-28s %s%s" % (
            "*" if f["actual"] else " ", f["titulo"], f["detalle"],
            "" if f["volumen"] is None else "%d%%" % f["volumen"],
            " mudo" if f["mudo"] else ""))
        print("      %s" % f["nombre"])
    return 0


def main(argv):
    if argv == ["ver"]:
        return ver()
    if len(argv) == 2 and argv[0] in ("salida", "micro"):
        ok, msg = (cambiar_con_red(argv[1]) if argv[0] == "salida" else usar_micro(argv[1]))
        if msg:
            print(msg, file=sys.stderr)
        return 0 if ok else 1
    print(__doc__.split("USO\n---\n", 1)[-1].rstrip(), file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

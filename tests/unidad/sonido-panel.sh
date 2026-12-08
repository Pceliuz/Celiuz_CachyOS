#!/usr/bin/env bash
# tests/unidad/sonido-panel.sh — el panel de sonido de la barra
# (sonido-panel.py + lib/sonido_salidas.py): que enseñe las salidas y los
# microfonos de verdad con nombres que se entienden, y que cada cambio mande
# las ordenes que tocan. Sin ventana y sin tocar el sonido: pactl y pw-dump son
# de mentira (imitan la PC del autor y un portatil).
#
# QUE VIGILA
# ----------
#   - Fuera lo virtual (el sink de EasyEffects), los monitores y lo que no
#     tiene nada enchufado. «Parlantes» por el puerto, no por el chip; la
#     pantalla por su nombre; un portatil con el jack de auriculares puesto.
#   - Cambiar de salida cambia la PREDETERMINADA y mueve lo que suene directo
#     a otra salida de verdad, pero no lo que va por EasyEffects.
#   - El microfono sigue a unos audifonos USB y vuelve el de antes al dejarlos;
#     a unos Bluetooth no lo sigue (bajaria la musica a calidad de telefono).
#   - Si unos Bluetooth no aceptan el audio (el nodo pasa a «error»), se vuelve
#     a la salida de antes y se dice por que.
#   - El deslizador sale de la paleta.

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$DIR/../lib/comun.sh"

preparar_entorno

DATOS="$TMP/sonido"
mkdir -p "$DATOS"
export DATOS_SONIDO="$DATOS"

binario_falso pactl 0 'if [ "$1" = "-f" ]; then
    shift 2
    case "$*" in
        info) cat "$DATOS_SONIDO/info.json" ;;
        "list sinks") cat "$DATOS_SONIDO/sinks.json" ;;
        "list sources") cat "$DATOS_SONIDO/sources.json" ;;
        "list sink-inputs") cat "$DATOS_SONIDO/entradas.json" ;;
        "list source-outputs") cat "$DATOS_SONIDO/capturas.json" ;;
        *) exit 1 ;;
    esac
fi'
binario_falso pw-dump 0 'cat "$DATOS_SONIDO/pwdump.json" 2>/dev/null || echo "[]"'

LIB="$REPO/hypr/scripts/lib"

# escena <nombre> — escribe los JSON de una maquina en $DATOS.
escena() {
    python3 - "$1" "$DATOS" <<'PYEOF'
import json
import os
import sys

escena, d = sys.argv[1], sys.argv[2]


def nodo(indice, nombre, desc, props, puertos=(), activo=None, vol=50, mudo=False):
    return {"index": indice, "name": nombre, "description": desc, "mute": mudo,
            "volume": {"front-left": {"value_percent": "%d%%" % vol}},
            "properties": props, "ports": [
                {"name": n, "description": dd, "availability": a} for n, dd, a in puertos],
            "active_port": activo}


def dev(i, bus, **extra):
    p = {"device.id": str(i), "device.bus": bus, "device.api": "alsa"}
    p.update(extra)
    return p


RAZER = "alsa_output.usb-Razer_BlackShark_V3_X-01.analog-stereo"
RAZER_MIC = "alsa_input.usb-Razer_BlackShark_V3_X-01.mono-fallback"
RYZEN = "alsa_output.pci-0000_09_00.6.analog-stereo"
HDMI = "alsa_output.pci-0000_01_00.1.hdmi-stereo"
BT = "bluez_output.00_11_22_33_44_55.1"
WEBCAM = "alsa_input.usb-XC-TECH_Web_Camera-02.pro-input-0"

if escena.startswith("pc"):
    sinks = [
        nodo(66, HDMI, "GA107 High Definition Audio Controller Estéreo digital (HDMI) [GS27QCA]",
             dev(47, "pci", **{"node.nick": "GS27QCA", "device.description": "GA107"}),
             [("hdmi-output-0", "HDMI / DisplayPort", "available")], "hdmi-output-0"),
        nodo(68, RAZER, "BlackShark V3 X Estéreo analógico",
             dev(49, "usb", **{"device.description": "BlackShark V3 X"}),
             [("analog-output", "Salida analógica", "availability unknown")], "analog-output"),
        nodo(70, RYZEN, "Ryzen HD Audio Controller Estéreo analógico",
             dev(51, "pci", **{"device.description": "Ryzen HD Audio Controller"}),
             [("analog-output-lineout", "Línea de salida", "available"),
              ("analog-output-headphones", "Auriculares", "not available")],
             "analog-output-lineout", vol=45),
        nodo(203, "easyeffects_sink", "Easy Effects Sink", {"node.virtual": "true"}),
        nodo(300, BT, "BlackShark V3 X BT",
             {"device.id": "225", "device.bus": "bluetooth", "device.api": "bluez5",
              "device.form_factor": "headset", "device.description": "BlackShark V3 X BT"},
             [("headset-output", "Auriculares", "available")], "headset-output"),
    ]
    sources = [
        nodo(166, HDMI + ".monitor", "Monitor of GA107", dict(dev(47, "pci"), **{"device.class": "monitor"})),
        nodo(167, WEBCAM, "Web Camera Pro",
             dev(48, "usb", **{"device.form_factor": "webcam", "device.description": "Web Camera"})),
        nodo(169, RAZER_MIC, "BlackShark V3 X Mono",
             dev(49, "usb", **{"device.description": "BlackShark V3 X"}),
             [("analog-input-mic", "Micrófono", "availability unknown")], "analog-input-mic"),
        nodo(171, "alsa_input.pci-0000_09_00.6.analog-stereo", "Ryzen",
             dev(51, "pci"), [("analog-input-front-mic", "Micrófono frontal", "not available"),
                              ("analog-input-rear-mic", "Micrófono trasero", "not available")],
             "analog-input-front-mic"),
        nodo(204, "easyeffects_source", "Easy Effects Source", {"node.virtual": "true"}),
        nodo(301, "bluez_input.00:11:22:33:44:55", "BlackShark V3 X BT",
             {"device.id": "225", "device.bus": "bluetooth", "device.api": "bluez5",
              "device.form_factor": "headset", "device.description": "BlackShark V3 X BT"}),
    ]
    salida, micro = {"pc-parlantes": (RYZEN, WEBCAM), "pc-razer": (RAZER, RAZER_MIC),
                     "pc-bt": (RYZEN, WEBCAM)}[escena]
    entradas = [
        {"index": 1, "sink": 203, "properties": {"application.name": "Left 4 Dead 2"}},
        {"index": 2, "sink": 70, "properties": {"application.name": "Brave"}},
        {"index": 3, "sink": 70, "properties": {"application.id": "org.PulseAudio.pavucontrol"}},
    ]
    capturas = [
        {"index": 7, "source": 204, "properties": {"application.name": "python"}},
        {"index": 8, "source": 167 if micro == WEBCAM else 169,
         "properties": {"application.name": "Discord"}},
    ]
    estados = [{"type": "PipeWire:Interface:Node",
                "info": {"state": "error" if escena == "pc-bt" else "suspended",
                         "props": {"node.name": BT}}}]
else:   # un portatil con los auriculares en el jack y la HDMI sin nada
    sinks = [
        nodo(1, "alsa_output.pci-0000_00_1f.3.analog-stereo", "Audio interno",
             dev(40, "pci", **{"device.description": "Audio interno"}),
             [("analog-output-speaker", "Altavoces", "available"),
              ("analog-output-headphones", "Auriculares", "available")],
             "analog-output-headphones"),
        nodo(2, "alsa_output.pci-0000_00_1f.3.hdmi-stereo", "Audio interno HDMI",
             dev(40, "pci", **{"node.nick": "HDMI 0"}),
             [("hdmi-output-0", "HDMI", "not available")], "hdmi-output-0"),
    ]
    sources = [nodo(3, "alsa_input.pci-0000_00_1f.3.analog-stereo", "Audio interno",
                    dev(40, "pci"), [("analog-input-internal-mic", "Micrófono interno", "available")],
                    "analog-input-internal-mic")]
    salida, micro = sinks[0]["name"], sources[0]["name"]
    entradas, capturas, estados = [], [], []

for nombre, valor in (("info", {"default_sink_name": salida, "default_source_name": micro}),
                      ("sinks", sinks), ("sources", sources), ("entradas", entradas),
                      ("capturas", capturas), ("pwdump", estados)):
    with open(os.path.join(d, nombre + ".json"), "w") as f:
        json.dump(valor, f)
PYEOF
}

# py <codigo> — ejecuta con el modulo cargado como `ss`, con el pactl falso.
py() {
    PATH="$FALSOS:$PATH" python3 -c "
import sys; sys.path.insert(0, '$LIB')
import sonido_salidas as ss
$1" 2>"$TMP/py.err"
}

LOG="$REGISTRO/pactl.log"
# a_fichero <texto> — lo deja en un fichero y dice su ruta (afirmar_contiene
# pide un fichero de verdad: un <(...) no pasa su `[ -f ]`).
a_fichero() { local f; f="$(mktemp "$TMP/texto.XXXX")"; printf '%s\n' "$1" > "$f"; echo "$f"; }
nuevo_log() { : > "$LOG"; }

# --- 1. Lo que se enseña (la PC) ------------------------------------------------
titulo "Lo que enseña: la PC"
escena pc-parlantes
SAL="$(py 'for f in ss.salidas(ss.leer(), ss.estados_pw()): print("%s|%s|%s" % (f["titulo"], f["detalle"], f["actual"]))')"
codigo=$?
afirmar_igual "0" "$codigo" "salidas: no revienta"
afirmar_igual "" "$(cat "$TMP/py.err")" "salidas: sin nada en stderr"
afirmar_igual "Parlantes|Jack|True" "$(printf '%s\n' "$SAL" | head -1)" "la actual primero, y se llama «Parlantes» por el puerto"
afirmar_contiene "$(a_fichero "$SAL")" "^Pantalla GS27QCA\|HDMI\|False$" "la HDMI por el nombre de la pantalla"
afirmar_contiene "$(a_fichero "$SAL")" "^BlackShark V3 X\|USB · con micrófono\|False$" "los audífonos USB, con micrófono"
afirmar_contiene "$(a_fichero "$SAL")" "^BlackShark V3 X BT\|Bluetooth\|False$" "los de Bluetooth"
afirmar_igual "4" "$(printf '%s\n' "$SAL" | wc -l | tr -d ' ')" "nada más: ni el sink de EasyEffects ni monitores"

MIC="$(py 'for f in ss.micros(ss.leer()): print("%s|%s" % (f["titulo"], f["detalle"]))')"
afirmar_igual "Web Camera|USB" "$(printf '%s\n' "$MIC" | head -1)" "micrófonos: el actual primero"
afirmar_no_contiene "$(a_fichero "$MIC")" "Ryzen|Micrófono frontal" "fuera la entrada de la placa sin nada enchufado"
afirmar_no_contiene "$(a_fichero "$MIC")" "Easy Effects|Monitor" "fuera lo virtual y los monitores"
afirmar_contiene "$(a_fichero "$MIC")" "^BlackShark V3 X BT\|Bluetooth · la música baja" "el de Bluetooth avisa de la calidad"

# --- 2. Lo que se enseña (un portatil) --------------------------------------------
titulo "Lo que enseña: un portátil"
escena portatil
SAL="$(py 'for f in ss.salidas(ss.leer()): print(f["titulo"])')"
afirmar_igual "Auriculares (jack)" "$SAL" "con el jack puesto: «Auriculares (jack)»; la HDMI sin nada, fuera"
MIC="$(py 'for f in ss.micros(ss.leer()): print(f["titulo"])')"
afirmar_igual "Micrófono interno" "$MIC" "el micrófono de la placa, por su puerto"

# --- 3. A los audifonos USB ----------------------------------------------------------
titulo "Cambiar a los audífonos USB"
escena pc-parlantes
nuevo_log
R="$(py 'print(ss.cambiar_con_red("alsa_output.usb-Razer_BlackShark_V3_X-01.analog-stereo"))')"
afirmar_igual "(True, '')" "$R" "cambia sin error"
afirmar_contiene "$LOG" "^set-default-sink alsa_output.usb-Razer" "cambia la PREDETERMINADA"
afirmar_contiene "$LOG" "^move-sink-input 2 alsa_output.usb-Razer" "mueve lo que sonaba directo a los parlantes"
afirmar_no_contiene "$LOG" "^move-sink-input 1 " "no toca lo que va por EasyEffects"
afirmar_no_contiene "$LOG" "^move-sink-input 3 " "ni los medidores de pavucontrol"
afirmar_contiene "$LOG" "^set-default-source alsa_input.usb-Razer" "el micrófono sigue a los audífonos"
afirmar_contiene "$LOG" "^move-source-output 8 alsa_input.usb-Razer" "y lo que grababa la webcam pasa a ellos"
afirmar_no_contiene "$LOG" "^move-source-output 7 " "sin tocar lo que graba de EasyEffects"
afirmar_contiene "$XDG_STATE_HOME/celiuz/sonido.json" '"micro_antes": "alsa_input.usb-XC-TECH' "apunta el micrófono de antes"

# --- 4. De vuelta a los parlantes ---------------------------------------------------
titulo "Volver a los parlantes"
escena pc-razer
nuevo_log
R="$(py 'print(ss.cambiar_con_red("alsa_output.pci-0000_09_00.6.analog-stereo"))')"
afirmar_igual "(True, '')" "$R" "cambia sin error"
afirmar_contiene "$LOG" "^set-default-sink alsa_output.pci-0000_09_00.6" "los parlantes de predeterminada"
afirmar_contiene "$LOG" "^set-default-source alsa_input.usb-XC-TECH" "vuelve el micrófono de antes (la webcam)"
afirmar_no_contiene "$LOG" "set-default-source alsa_input.pci" "y no la entrada vacía de la placa"

# --- 5. Bluetooth -------------------------------------------------------------------
titulo "Bluetooth"
escena pc-parlantes
nuevo_log
py 'print(ss.usar_salida("bluez_output.00_11_22_33_44_55.1"))' >/dev/null
afirmar_contiene "$LOG" "^set-default-sink bluez_output" "cambia a los de Bluetooth"
afirmar_no_contiene "$LOG" "set-default-source" "sin llevarse el micrófono (bajaría la música a calidad de teléfono)"

escena pc-bt
nuevo_log
R="$(py 'ss.vigilar_error.__defaults__ = (1.0, 0.05)
ok, msg = ss.cambiar_con_red("bluez_output.00_11_22_33_44_55.1"); print(ok); print(msg)')"
afirmar_igual "False" "$(printf '%s\n' "$R" | head -1)" "si el Bluetooth no recibe el audio, falla"
afirmar_contiene "$(a_fichero "$R")" "no reciben el sonido por Bluetooth.*Vuelvo a Parlantes" "y lo dice, con a dónde vuelve"
afirmar_igual "alsa_output.pci-0000_09_00.6.analog-stereo" \
    "$(grep '^set-default-sink' "$LOG" | tail -1 | cut -d' ' -f2)" "y vuelve a la salida de antes"

# --- 6. Elegir microfono a mano --------------------------------------------------------
titulo "Micrófono a mano"
escena pc-razer
nuevo_log
rm -f "$XDG_STATE_HOME/celiuz/sonido.json"
py 'print(ss.usar_micro("alsa_input.usb-XC-TECH_Web_Camera-02.pro-input-0"))' >/dev/null
afirmar_contiene "$LOG" "^set-default-source alsa_input.usb-XC-TECH" "pone el elegido"
afirmar_contiene "$XDG_STATE_HOME/celiuz/sonido.json" '"micro_antes": "alsa_input.usb-XC-TECH' "y lo recuerda para cuando se dejen los audífonos"

# --- 7. La linea de ordenes y el estilo ----------------------------------------------
titulo "Línea de órdenes y estilo"
escena pc-parlantes
SALIDA="$(PATH="$FALSOS:$PATH" "$REPO/hypr/scripts/sonido-panel.py" --ver 2>"$TMP/ver.err")"; codigo=$?
afirmar_igual "0" "$codigo" "--ver no revienta"
afirmar_igual "" "$(cat "$TMP/ver.err")" "--ver sin nada en stderr"
afirmar_contiene "$(a_fichero "$SALIDA")" "^\s+\* Parlantes" "--ver marca la actual"

HEX="$(python3 - "$REPO/hypr/scripts" <<'PYEOF'
import importlib.util, re, sys
sys.path.insert(0, sys.argv[1] + "/lib")
spec = importlib.util.spec_from_file_location("panel", sys.argv[1] + "/sonido-panel.py")
p = importlib.util.module_from_spec(spec); spec.loader.exec_module(p)
from panel_estilo import _hex
paleta = {k: (0.0, (i + 1) / 20.0, 0.0) for i, k in enumerate(
    ["abismo", "superficie", "apagado", "violeta", "amatista", "neon", "luz",
     "tenue", "atencion", "alerta"])}
css = p.css_deslizador(paleta)
print(",".join(sorted(set(re.findall(r"#[0-9a-fA-F]{6}\b", css)) - {_hex(x) for x in paleta.values()})) or "-")
PYEOF
)"
afirmar_igual "-" "$HEX" "el deslizador sale de la paleta"

afirmar_intacta_la_casa_real
resumen

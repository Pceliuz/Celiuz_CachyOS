#!/usr/bin/env bash
# ~/dotfiles/hypr/scripts/sesion.sh
#
# El menu de salida (SUPER+SHIFT+P): bloquear, suspender, cerrar sesion,
# reiniciar o apagar.
#
#   sesion.sh            abre el menu
#
# POR QUE EXISTE: antes SUPER+SHIFT+P era un `exit` a secas, y rozar la tecla
# cerraba la sesion de golpe con todo lo abierto. Paso mas de una vez. Ahora ese
# atajo abre este menu, y lo que no tiene vuelta atras (cerrar sesion, reiniciar,
# apagar) pregunta OTRA VEZ.
#
# En la pregunta, la PRIMERA linea es «No»: fuzzel preselecciona la primera, asi
# que un Enter por inercia —que es justo el accidente del que venimos— vuelve
# atras en vez de apagar. Escape tambien cancela, en los dos menus.
#
# Bloquear y suspender no preguntan: no se pierde nada.

set -uo pipefail

DIR="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"

# Cerrar sesion. Si la sesion la lleva uwsm (la de CachyOS, y la que asume el
# `launch-prefix` de fuzzel.ini), se le pide a EL que pare: asi se apagan en
# orden las unidades de systemd de la sesion —las apps lanzadas con `uwsm app`,
# el demonio del Bluetooth— en vez de dejarlas colgando de un compositor muerto.
# Sin uwsm, el `exit` de Hyprland, dicho en el idioma de su config (Lua o
# hyprlang: ver lib/hypr.py).
cerrar_sesion() {
    if command -v uwsm >/dev/null 2>&1 && uwsm check is-active >/dev/null 2>&1; then
        uwsm stop
    else
        "$DIR/despachar.sh" exit
    fi
}

# elegir <titulo> <opcion>... — fuzzel en modo dmenu; imprime el indice elegido
# (desde 0) o nada si se cancelo.
elegir() {
    local titulo="$1"; shift
    local ancho=0 o
    for o in "$@"; do [ "${#o}" -gt "$ancho" ] && ancho="${#o}"; done
    printf '%s\n' "$@" | fuzzel --dmenu --index --prompt "$titulo" \
        --lines "$#" --width $((ancho + 8)) 2>/dev/null
}

# confirmar <verbo> — true solo si se elige explicitamente la segunda linea.
confirmar() {
    local r
    r="$(elegir "¿$1? " "󰜺  No, volver" "󰄬  Sí, $1")"
    [ "$r" = "1" ]
}

if ! command -v fuzzel >/dev/null 2>&1; then
    notify-send -a Sesión "Falta fuzzel" \
        "El menú de salida lo necesita (sudo pacman -S fuzzel)" 2>/dev/null
    exit 1
fi

# hibernar — hiberna SOLO si la memoria usada cabe en la swap libre que queda:
# si no cabe, el kernel aborta a medio camino y la sesion se pierde (2026-11-13).
# Fail-closed: si no se puede leer /proc/meminfo, no hiberna y lo dice.
# MEMINFO se puede apuntar a otro archivo para las pruebas (tests/unidad/sesion.sh).
# Va directo, sin preguntar: la primera vuelta real (13 nov) fallaba al volver
# (el driver NVIDIA en el initramfs, -5 al restaurar) y por eso pedia
# confirmacion; con el driver fuera del initramfs (paso 8c de instalar.sh) el
# ciclo real volvio limpio el 2026-11-18, y la pregunta se quito.
#
# Y antes de nada se le PREGUNTA a logind (CanHibernate). En la laptop la unica
# swap era zram, que vive en la RAM y se borra al apagar: el SwapFree de abajo
# la contaba como sitio, el menu llamaba a `systemctl hibernate` y no pasaba
# nada (2026-12-07). logind contesta "na" en ese caso y tambien cuando la swap
# en disco no da para la memoria. Tres salidas: "na"/"no" no hiberna y dice
# por que; si no se pudo preguntar (sin busctl, sin logind) NO se toma por un
# no: se sigue como antes y decide el kernel.
puede_hibernar() {
    command -v busctl >/dev/null 2>&1 || return 0
    busctl call org.freedesktop.login1 /org/freedesktop/login1 \
        org.freedesktop.login1.Manager CanHibernate 2>/dev/null \
        | sed -n 's/^s "\(.*\)"$/\1/p'
}

hibernar() {
    local meminfo="${MEMINFO:-/proc/meminfo}" usado_kb swap_kb
    case "$(puede_hibernar)" in
        na)
            notify-send -a Sesión "Este equipo no puede hibernar" \
                "No hay swap en disco con sitio para la memoria (la zram vive en la RAM y se borra al apagar). Se arregla con: ./instalar.sh --hibernar" 2>/dev/null
            return 1 ;;
        no)
            notify-send -a Sesión "Hibernar no está permitido" \
                "El sistema no lo deja (logind: CanHibernate = no)" 2>/dev/null
            return 1 ;;
    esac
    usado_kb="$(awk '/^MemTotal:/{t=$2} /^MemAvailable:/{a=$2} END{if (t=="" || a=="") exit 1; print t-a}' "$meminfo")" || usado_kb=""
    swap_kb="$(awk '/^SwapFree:/{print $2}' "$meminfo")" || swap_kb=""
    if [ -z "$usado_kb" ] || [ -z "$swap_kb" ]; then
        notify-send -a Sesión "No hiberno" \
            "No pude leer la memoria usada y la swap libre" 2>/dev/null
        return 1
    fi
    if [ "$usado_kb" -gt "$swap_kb" ]; then
        notify-send -a Sesión "No cabe en la swap" \
            "Hibernar necesita más swap libre ($((swap_kb / 1024)) MB) que la memoria usada ($((usado_kb / 1024)) MB): no hiberno." 2>/dev/null
        return 1
    fi
    exec systemctl hibernate
}

OPCIONES=(
    "󰌾  Bloquear"
    "󰤄  Suspender"
    "󰒲  Hibernar"
    "󰍃  Cerrar sesión"
    "󰜉  Reiniciar"
    "󰐥  Apagar"
)

case "$(elegir "󰐥  " "${OPCIONES[@]}")" in
    0) exec "$DIR/lock.sh" ;;
    1) exec systemctl suspend ;;          # el bloqueo lo pone hypridle (before_sleep_cmd)
    2) hibernar ;;                        # tambien bloquea antes: lo pone hypridle
    3) confirmar "cerrar sesión" && cerrar_sesion ;;
    4) confirmar "reiniciar" && exec systemctl reboot ;;
    5) confirmar "apagar" && exec systemctl poweroff ;;
esac
exit 0

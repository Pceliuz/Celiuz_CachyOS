#!/usr/bin/env bash
# ~/dotfiles/instalar.sh
#
# Deja este escritorio funcionando en una maquina nueva. Se puede volver a
# ejecutar cuantas veces haga falta: no repite lo que ya esta hecho.
#
#   ./instalar.sh                 instala, con la pantalla de inicio de sesion
#                                 (esa parte PIDE TU CONTRASEÑA una vez)
#   ./instalar.sh --sin-sddm      instala todo menos la pantalla de inicio
#   ./instalar.sh --revisar       solo dice que haria, sin tocar nada
#   ./instalar.sh --dock          solo rehace el dock de esta maquina
#   ./instalar.sh --sddm          SOLO la pantalla de inicio de sesion (PIDE SUDO)
#   ./instalar.sh --sddm-quitar   la quita y deja la de antes
#
# Lo OPCIONAL (Celiuz Remoto, la radio y las apps de fuera) se elige en el
# catalogo: `celiuz-catalogo`, o «Catálogo Celiuz» en el lanzador. Esto es lo
# que el catalogo llama por debajo, y vale igual a mano:
#   ./instalar.sh --remoto        Celiuz Remoto: la app y su servicio (apagado)
#   ./instalar.sh --remoto-quitar lo quita (tus ajustes se quedan)
#   ./instalar.sh --remoto-sistema         Celiuz Remoto tras reiniciar (PIDE SUDO)
#   ./instalar.sh --remoto-sistema-quitar  lo quita
#   ./instalar.sh --remoto-todo   TODO lo de Celiuz Remoto de una vez (PIDE SUDO)
#   ./instalar.sh --radio         wifi y Bluetooth sin cortes, si tu equipo lo necesita (PIDE SUDO)
#   ./instalar.sh --radio-quitar  lo quita
#   ./instalar.sh --hibernar      swap en disco para poder hibernar, si solo hay zram (PIDE SUDO)
#   ./instalar.sh --hibernar-quitar  la quita
#
# POR QUE HACE FALTA UN INSTALADOR Y NO VALEN CUATRO `ln`
# ------------------------------------------------------
# Las instrucciones de antes eran `ln -sfn ~/dotfiles/hypr ~/.config/hypr`, y eso
# NO funciona en una instalacion recien hecha: si ~/.config/hypr ya existe como
# carpeta de verdad —y en CachyOS existe—, ln crea el enlace DENTRO, o sea
# ~/.config/hypr/hypr, y tu configuracion no se despliega. Sin ningun error.
# Peor todavia: la carpeta de CachyOS trae un hyprland.lua, y Hyprland 0.56
# prefiere el .lua antes que el .conf, asi que seguias con la config de fabrica
# creyendo que tenias la tuya.
#
# Aqui se aparta lo que haya, se enlaza limpio y se avisa de donde quedo la copia.

set -uo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FECHA="$(date +%Y%m%d-%H%M%S)"
CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}"
DATOS="${XDG_DATA_HOME:-$HOME/.local/share}"

SOLO_REVISAR=0
SOLO_DOCK=0
SOLO_SDDM=0
SIN_SDDM=0
QUITAR_SDDM=0
SOLO_REMOTO_SISTEMA=0
QUITAR_REMOTO_SISTEMA=0
SOLO_REMOTO_TODO=0
SOLO_RADIO=0
QUITAR_RADIO=0
SOLO_HIBERNAR=0
QUITAR_HIBERNAR=0
SOLO_REMOTO=0
QUITAR_REMOTO=0
REVISAR_APP=""
ELEGIR_RADIO=0
DEJAR_RADIO=0
APLICA_RADIO=0
for arg in "$@"; do
    case "$arg" in
        --revisar|-n)  SOLO_REVISAR=1 ;;
        --dock)        SOLO_DOCK=1 ;;
        --sddm)        SOLO_SDDM=1 ;;
        --sin-sddm)    SIN_SDDM=1 ;;
        --sddm-quitar) QUITAR_SDDM=1 ;;
        --remoto-sistema)        SOLO_REMOTO_SISTEMA=1 ;;
        --remoto-sistema-quitar) QUITAR_REMOTO_SISTEMA=1 ;;
        --remoto-todo)           SOLO_REMOTO_TODO=1 ;;
        --radio)                 SOLO_RADIO=1 ;;
        --radio-quitar)          QUITAR_RADIO=1 ;;
        --hibernar)              SOLO_HIBERNAR=1 ;;
        --hibernar-quitar)       QUITAR_HIBERNAR=1 ;;
        --remoto)                SOLO_REMOTO=1 ;;
        --remoto-quitar)         QUITAR_REMOTO=1 ;;
        --remoto-revisar)        REVISAR_APP=remoto ;;
        --radio-elegir)          ELEGIR_RADIO=1 ;;
        --radio-dejar)           DEJAR_RADIO=1 ;;
        --radio-revisar)         REVISAR_APP=radio ;;
        --radio-aplica)          APLICA_RADIO=1 ;;
        -h|--help)     sed -n '2,27p' "${BASH_SOURCE[0]}" | sed 's/^# \?//'; exit 0 ;;
        *) echo "instalar: no entiendo «$arg». Prueba --help" >&2; exit 2 ;;
    esac
done

# Lo que se escribe lleva ~ en vez de tu carpeta personal: se lee mejor, y una
# captura o un mensaje pegado en un chat no enseña tu nombre de usuario.
corto() {
    local t="$*"
    case "$HOME" in ""|/) printf '%s' "$t" ;; *) printf '%s' "${t//$HOME/\~}" ;; esac
}
rojo()  { printf '\033[31m%s\033[0m\n' "$(corto "$*")"; }
verde() { printf '\033[32m%s\033[0m\n' "$(corto "$*")"; }
# Para lo que solo es verdad si de verdad se hizo: en --revisar no se dice
# "hecho" de algo que no se ha tocado.
hecho() { [ "$SOLO_REVISAR" -eq 1 ] || verde "$*"; }
gris()  { printf '\033[90m%s\033[0m\n' "$(corto "$*")"; }
titulo() { printf '\n\033[1m%s\033[0m\n' "$*"; }

amarillo() { printf '\033[1;33m%s\033[0m\n' "$*"; }

# aviso "que pasa" ["orden"]: con orden, sale resaltada debajo y otra vez al
# final, en el recuadro «FALTA EJECUTAR» del resumen. La orden va ENTERA y lista
# para pegar (con su `cd`, ver en_repo): el 2026-11-19 el usuario tardo en saber
# que le faltaba por ejecutar, y un «./instalar.sh» a secas no dice de que
# carpeta es (el de Cell-Cast no es el de los dotfiles).
AVISOS=()
ORDENES=()      # «orden<TAB>que arregla», en el orden en que salieron
aviso() {
    AVISOS+=("$1"); rojo "  ! $1"
    if [ -n "${2:-}" ]; then
        ORDENES+=("$2"$'\t'"$1")
        amarillo "      ▶ $2"
    fi
}
# La carpeta para escribirla en una terminal: con ~, y escapada si hace falta.
ruta_terminal() {
    case "$HOME" in ""|/) printf '%q' "$1"; return ;; esac
    case "$1" in
        "$HOME") printf '~' ;;
        "$HOME"/*) printf '~/%q' "${1#"$HOME"/}" ;;
        *) printf '%q' "$1" ;;
    esac
}
en_repo() { printf 'cd %s && %s' "$(ruta_terminal "$REPO")" "$*"; }

hacer() {
    # Ejecuta, o solo lo cuenta si es --revisar.
    if [ "$SOLO_REVISAR" -eq 1 ]; then
        # Una orden con medio repo detras (el chmod de los scripts) se resume.
        if [ "$#" -gt 6 ]; then
            gris "  (haria) $1 $2 $3 ... (y $(( $# - 3 )) ficheros mas)"
        else
            gris "  (haria) $*"
        fi
        return 0
    fi
    "$@"
}

# --- 1. Dependencias ----------------------------------------------------------
# No se instala nada por cuenta propia: se dice lo que falta y se deja elegir.
# Todo esta en los repos oficiales de CachyOS/Arch; nada viene del AUR.

comprobar_dependencias() {
    titulo "1. Programas necesarios"
    local -A necesarios=(
        [Hyprland]="hyprland"        [waybar]="waybar"
        [fuzzel]="fuzzel"            [hyprlock]="hyprlock"
        [hypridle]="hypridle"        [mpvpaper]="mpvpaper"
        [mako]="mako"                [uwsm]="uwsm"
        [grim]="grim"                [slurp]="slurp"
        [wl-copy]="wl-clipboard"     [ffmpeg]="ffmpeg"
        [notify-send]="libnotify"
    )
    local faltan=()
    for binario in "${!necesarios[@]}"; do
        command -v "$binario" >/dev/null 2>&1 || faltan+=("${necesarios[$binario]}")
    done
    # python-gobject no deja binario: se comprueba importandolo.
    python3 -c "import gi" 2>/dev/null || faltan+=("python-gobject")

    if [ ${#faltan[@]} -eq 0 ]; then
        verde "  todo lo imprescindible esta instalado"
    else
        aviso "faltan paquetes: ${faltan[*]}" "sudo pacman -S ${faltan[*]}"
    fi

    # Los de las teclas de funcion van APARTE de los imprescindibles: sin ellos
    # el escritorio arranca igual y no se rompe nada. Pero hay que decirlo, y por
    # eso no basta con no listarlos: un bind cuyo `exec` no existe NO da error ni
    # avisa por ninguna parte — pulsas la tecla de volumen y no pasa nada, sin
    # una sola pista de por que. Es exactamente el fallo en silencio que este
    # repo evita en todo lo demas.
    local -A teclas=(
        [wpctl]="wireplumber"        # volumen, mute y micro-mute
        [playerctl]="playerctl"      # play/pausa, siguiente, anterior
    )
    # brightnessctl solo hace falta en un portatil: es quien mueve el brillo en
    # conf/teclado-laptop.conf, y ese fichero un sobremesa no lo lee.
    if "$REPO/hypr/scripts/lib/maquina.py" --es-laptop 2>/dev/null; then
        teclas[brightnessctl]="brightnessctl"
    fi

    local sin_teclas=()
    for binario in "${!teclas[@]}"; do
        command -v "$binario" >/dev/null 2>&1 || sin_teclas+=("${teclas[$binario]}")
    done
    if [ ${#sin_teclas[@]} -gt 0 ]; then
        aviso "las teclas de funcion no haran nada sin: ${sin_teclas[*]}" \
              "sudo pacman -S ${sin_teclas[*]}"
    fi

    # Y lo mismo con la grabacion de pantalla: SUPER+R esta puesto en los
    # atajos, pero sin gpu-screen-recorder no graba (grabar.sh lo dice al
    # pulsarlo, pero solo si hay demonio de notificaciones). Antes era
    # wf-recorder; el porque del cambio, en la cabecera de grabar.sh.
    # El escritorio arranca igual, de ahi que sea un aviso y no un error.
    if ! command -v gpu-screen-recorder >/dev/null 2>&1; then
        aviso "SUPER+R (grabar la pantalla) no hara nada sin: gpu-screen-recorder" \
              "sudo pacman -S gpu-screen-recorder"
    fi

    # El overlay de FPS del modo gaming (Supr en la PC, Insert en un portatil) lo
    # dibuja MangoHud. Sin el, el modo arranca Steam con MANGOHUD=1 igual y la
    # tecla no hace NADA, sin un error en ningun sitio: paso en la laptop el
    # 2026-10-20. lib32 hace falta para los juegos de 32 bits.
    if ! command -v mangohud >/dev/null 2>&1; then
        aviso "el overlay de FPS del modo gaming no saldra sin: mangohud lib32-mangohud" \
              "sudo pacman -S mangohud lib32-mangohud"
    fi

    # El QR de «Compartir red» del panel de red sale de qrencode. Sin el, el
    # panel lo dice en su sitio y enseña la contraseña igual: es un aviso.
    if ! command -v qrencode >/dev/null 2>&1; then
        aviso "«Compartir red» del panel de red no podra hacer el QR sin: qrencode" \
              "sudo pacman -S qrencode"
    fi

    # Y el Bluetooth, solo si el equipo tiene: sin adaptador el modulo de la
    # barra se esconde solo y no hay nada que pedir. Con adaptador faltan dos
    # cosas: el «Ajustes avanzados» del panel abre bluetui (sin el, avisa y no
    # abre nada), y sin el servicio de BlueZ no hay icono ni auriculares que se
    # conecten solos.
    if compgen -G '/sys/class/bluetooth/hci*' >/dev/null; then
        if ! command -v bluetui >/dev/null 2>&1; then
            aviso "«Ajustes avanzados» del panel de Bluetooth no hara nada sin: bluetui" \
                  "sudo pacman -S bluetui"
        fi
        if ! systemctl is-active --quiet bluetooth.service 2>/dev/null; then
            aviso "este equipo tiene Bluetooth pero su servicio esta parado" \
                  "sudo systemctl enable --now bluetooth"
        fi
    fi

    # La fuente no es un capricho: sin ella los glifos del dock salen como
    # cuadrados vacios. Se comprueba aparte porque no es un ejecutable.
    #
    # Se guarda la lista en una variable en vez de encadenar `fc-list | grep -q`:
    # con `set -o pipefail`, grep -q cierra la tuberia en cuanto encuentra algo,
    # fc-list muere por SIGPIPE y el pipeline devuelve fallo AUNQUE la fuente
    # estuviera. Daba "falta la fuente" con la fuente instalada.
    local familias
    familias="$(fc-list : family 2>/dev/null || true)"
    case "$familias" in
        *"MesloLGS Nerd Font"*) ;;
        *) aviso "falta la fuente de iconos" "sudo pacman -S ttf-meslo-nerd" ;;
    esac
    # Los kanji del titulo de la pantalla de bloqueo (彼岸花, y el mismo texto en
    # el tema de SDDM). Sin esta fuente no fallan: salen como cuadrados vacios,
    # que es peor, porque parece que la config esta rota y no que falta un
    # paquete. Es un aviso y no un error: quien ponga un titulo en alfabeto
    # latino no la necesita para nada.
    case "$familias" in
        *"Noto Sans CJK"*) ;;
        *) aviso "falta la fuente de los kanji del bloqueo" "sudo pacman -S noto-fonts-cjk"
           gris "    sin ella, el titulo 彼岸花 sale como cuadrados (cambialo en hypr/hyprlock-pantalla.conf)" ;;
    esac
}

# --- 2. Enlaces de configuracion ---------------------------------------------

enlazar() {
    # enlazar <origen-en-el-repo> <destino>
    local origen="$1" destino="$2"

    if [ -L "$destino" ]; then
        if [ "$(readlink -f "$destino")" = "$(readlink -f "$origen")" ]; then
            gris "  ya enlazado: $destino"
            return 0
        fi
        gris "  reemplazando enlace viejo: $destino -> $(readlink "$destino")"
        hacer rm -f "$destino"
    elif [ -e "$destino" ]; then
        # Lo importante de todo el script: NUNCA enlazar sobre una carpeta que
        # existe, o el enlace acaba dentro de ella.
        local copia="$destino.antes-de-dotfiles-$FECHA"
        echo "  aparto lo que habia: $(basename "$destino") -> $(basename "$copia")"
        hacer mv "$destino" "$copia"
        if [ -e "$copia/hyprland.lua" ] || [ -e "$copia/hyprland.conf" ]; then
            aviso "tenias una config de Hyprland en $destino; esta guardada en $copia"
        fi
    fi
    hacer mkdir -p "$(dirname "$destino")"
    hacer ln -s "$origen" "$destino"
    hecho "  enlazado: $destino"
}

desplegar() {
    titulo "2. Configuracion (~/.config)"

    # git guarda el bit de ejecucion, pero se pierde si alguien descarga el repo
    # como .zip desde GitHub en vez de clonarlo. Sin el, los binds y los clics de
    # waybar fallan con "permiso denegado" y, como waybar se traga la salida, no
    # se ve por ningun lado.
    hacer chmod +x "$REPO/instalar.sh" \
                   "$REPO/celiuzpaper/celiuzpaper.py" \
                   "$REPO"/hypr/scripts/*.sh "$REPO"/hypr/scripts/*.py \
                   "$REPO"/waybar/scripts/*.sh

    for pieza in hypr waybar fuzzel mako mpvpaper fastfetch; do
        enlazar "$REPO/$pieza" "$CONFIG/$pieza"
    done

    # fuzzel lanza las apps de terminal (nmtui, vim...) con lo que diga su opcion
    # `terminal`, y ahi no sirve ni una ruta con ~ —no la expande— ni una
    # absoluta —seria la del equipo del autor—. Por el PATH si funciona.
    hacer mkdir -p "$HOME/.local/bin"
    enlazar "$REPO/hypr/scripts/terminal.sh" "$HOME/.local/bin/celiuz-terminal"

    # El historial de notificaciones, tambien por el PATH: no es solo para
    # teclearlo comodo, es la puerta por la que cualquier otro programa puede
    # preguntar que llego hoy sin saber donde esta clonado este repo.
    enlazar "$REPO/hypr/scripts/avisos.py" "$HOME/.local/bin/avisos"

    # El saludo de la terminal (fastfetch con una imagen al azar), por el PATH
    # para que lo pueda llamar cualquier shell. Lo engancha a fish saludo_fish().
    enlazar "$REPO/hypr/scripts/saludo.sh" "$HOME/.local/bin/celiuz-saludo"

    # El selector del portal para grabar una ventana (hypr/xdph.conf), por el
    # PATH por lo mismo que celiuz-terminal: xdph lo lanza con execvp, SIN
    # shell, asi que una ruta con ~ no se expande y el portal contesta «sin
    # seleccion» (paso el 2026-11-16: «Una ventana» daba error y lo demas no).
    enlazar "$REPO/hypr/scripts/grabar-portal.py" "$HOME/.local/bin/celiuz-grabar-portal"

    # La config es LUA desde el 2026-09-25 (hypr/hyprland.lua): Hyprland 0.56 la
    # prefiere a hyprland.conf, y la 0.57 retira la de hyprlang. Un Hyprland mas
    # viejo no sabe leerla y arrancaria con la de hyprlang que queda de puente
    # (o sin nada, cuando el puente se borre), asi que se comprueba la version.
    comprobar_hyprland_lua
}

# saludo_fish — que fish salude con celiuz-saludo en vez del fastfetch a secas
# de CachyOS. config.fish es del usuario, asi que no se enlaza: se le AÑADE una
# linea marcada, al final (la config de CachyOS define fish_greeting dentro del
# `source` del principio, y gana lo ultimo que se define; conf.d/ no sirve
# porque fish lo lee ANTES que config.fish). Si el usuario ya tiene su propio
# fish_greeting escrito ahi, no se toca. Bash y zsh: README.
SALUDO_MARCA="# celiuz-saludo (lo puso instalar.sh; borra estas dos lineas para quitarlo)"
SALUDO_LINEA="function fish_greeting; celiuz-saludo --fish | source; end"
SALUDO_VIEJA="function fish_greeting; celiuz-saludo; end"
saludo_fish() {
    titulo "2b. El saludo de la terminal"
    local fotos
    fotos="$("$REPO/hypr/scripts/saludo.sh" --carpeta)"
    gris "  las imagenes, en el repo: $fotos ($(find "$fotos" -maxdepth 1 -type f 2>/dev/null | wc -l))"
    if ! command -v fastfetch >/dev/null 2>&1; then
        aviso "el saludo de la terminal necesita: fastfetch" \
              "sudo pacman -S fastfetch"
    fi
    command -v fish >/dev/null 2>&1 || { gris "  sin fish: nada que enganchar"; return 0; }
    local conf="${XDG_CONFIG_HOME:-$HOME/.config}/fish/config.fish"
    # La linea de antes del 2026-10-22 llamaba a `celiuz-saludo` a secas; la de
    # ahora deja ademas que fish lo redibuje al cambiar de tamaño la terminal
    # (ver saludo.sh). Solo se cambia NUESTRA linea, tal cual la escribimos.
    if [ -f "$conf" ] && grep -qx "$SALUDO_VIEJA" "$conf"; then
        if [ "$SOLO_REVISAR" -eq 1 ]; then
            gris "  (haria) poner al dia la linea del saludo en $conf"
        else
            sed -i "s/^${SALUDO_VIEJA}\$/${SALUDO_LINEA}/" "$conf"
            hecho "  linea del saludo al dia en $conf"
        fi
    elif [ -f "$conf" ] && grep -qF "celiuz-saludo" "$conf"; then
        gris "  ya enganchado en $conf"
    elif [ -f "$conf" ] && grep -qE '^[[:space:]]*function[[:space:]]+fish_greeting' "$conf"; then
        gris "  tienes tu propio fish_greeting en $conf: no lo toco"
    else
        if [ "$SOLO_REVISAR" -eq 1 ]; then
            gris "  (haria) añadir el saludo al final de $conf"
        else
            mkdir -p "$(dirname "$conf")"
            printf '\n%s\n%s\n' "$SALUDO_MARCA" "$SALUDO_LINEA" >> "$conf"
            hecho "  enganchado en $conf"
        fi
    fi
}

# kitty_iconos — los iconos de Nerd Font a su tamaño en kitty (2026-10-22).
# Como config.fish, kitty.conf es del usuario: se enlaza el script al lado y
# se le AÑADE una linea marcada, una vez. El script elige la fuente cada vez
# que arranca kitty (ver kitty/celiuz-iconos.py).
KITTY_MARCA="# celiuz-iconos (lo puso instalar.sh; borra estas dos lineas para quitarlo)"
KITTY_LINEA="geninclude celiuz-iconos.py"
kitty_iconos() {
    titulo "2c. Los iconos de la terminal (kitty)"
    command -v kitty >/dev/null 2>&1 || { gris "  sin kitty: nada que hacer"; return 0; }
    local dir="${XDG_CONFIG_HOME:-$HOME/.config}/kitty"
    local conf="$dir/kitty.conf" fuente
    hacer mkdir -p "$dir"
    enlazar "$REPO/kitty/celiuz-iconos.py" "$dir/celiuz-iconos.py"
    if [ -f "$conf" ] && grep -qxF "$KITTY_LINEA" "$conf"; then
        gris "  ya enganchado en $conf"
    elif [ "$SOLO_REVISAR" -eq 1 ]; then
        gris "  (haria) añadir los iconos al final de $conf"
    else
        printf '\n%s\n%s\n' "$KITTY_MARCA" "$KITTY_LINEA" >> "$conf"
        hecho "  enganchado en $conf (las terminales nuevas)"
    fi
    fuente="$("$REPO/kitty/celiuz-iconos.py" | awk '{ $1 = $2 = ""; sub(/^ +/, ""); print }')"
    if [ -n "$fuente" ]; then
        gris "    los iconos, de: $fuente"
    else
        aviso "no hay una Nerd Font normal (no Mono): los iconos se quedan pequeños" \
              "sudo pacman -S ttf-nerd-fonts-symbols"
    fi
}

# transparencia — el FONDO de las apps translucido, para ver el wallpaper
# (2026-11-02). Solo el fondo: texto, imagenes y videos quedan solidos (la
# opacidad de ventana entera se probo y se descarto, lava los videos).
#   - GTK 3 y 4: gtk/celiuz-transparente.css, enlazado al lado del gtk.css
#     del usuario y con un @import marcado al final de cada gtk.css.
#   - kitty: kitty/celiuz-transparencia.conf, con un include marcado al final
#     del kitty.conf (gana el ultimo, asi que pisa su background_opacity).
#   - Qt/KDE (Dolphin): el tema Kvantum «Celiuz», que GENERA
#     scripts/gen-kvantum.py desde el KvGnomeDark del paquete kvantum y la
#     paleta; y qt6ct pasa a usar el estilo kvantum.
# El desenfoque de detras se quita en lua/windowrules.lua («fondo-nitido»).
# El tema base de Kvantum: el del paquete (las pruebas le dan uno falso).
KVANTUM_BASE="${KVANTUM_BASE:-/usr/share/Kvantum/KvGnomeDark}"
TRANSP_MARCA="celiuz-transparente (lo puso instalar.sh; borra estas dos lineas para quitarlo)"
KITTY_TRANSP_LINEA="include celiuz-transparencia.conf"
transparencia() {
    titulo "2d. Fondos translucidos (GTK, kitty, Qt)"
    local cfg="${XDG_CONFIG_HOME:-$HOME/.config}" v css linea

    # GTK: el mismo fichero para las dos versiones; el de GTK4 lo importa por
    # su ruta en gtk-3.0 (la relativa a colores.css se resuelve desde ahi).
    hacer mkdir -p "$cfg/gtk-3.0" "$cfg/gtk-4.0"
    enlazar "$REPO/gtk/celiuz-transparente.css" "$cfg/gtk-3.0/celiuz-transparente.css"
    linea="@import url(\"$cfg/gtk-3.0/celiuz-transparente.css\");"
    for v in 3.0 4.0; do
        css="$cfg/gtk-$v/gtk.css"
        if [ -f "$css" ] && grep -qF "celiuz-transparente.css" "$css"; then
            gris "  GTK $v: ya enganchado en $css"
        elif [ "$SOLO_REVISAR" -eq 1 ]; then
            gris "  (haria) añadir el @import al final de $css"
        else
            printf '\n/* %s */\n%s\n' "$TRANSP_MARCA" "$linea" >> "$css"
            hecho "  GTK $v: enganchado en $css (las apps que se abran desde ahora)"
        fi
    done

    # kitty
    if command -v kitty >/dev/null 2>&1; then
        local kdir="$cfg/kitty"
        hacer mkdir -p "$kdir"
        enlazar "$REPO/kitty/celiuz-transparencia.conf" "$kdir/celiuz-transparencia.conf"
        if [ -f "$kdir/kitty.conf" ] && grep -qxF "$KITTY_TRANSP_LINEA" "$kdir/kitty.conf"; then
            gris "  kitty: ya enganchado en $kdir/kitty.conf"
        elif [ "$SOLO_REVISAR" -eq 1 ]; then
            gris "  (haria) añadir la transparencia al final de $kdir/kitty.conf"
        else
            printf '\n# %s\n%s\n' "$TRANSP_MARCA" "$KITTY_TRANSP_LINEA" >> "$kdir/kitty.conf"
            hecho "  kitty: enganchado en $kdir/kitty.conf (las terminales nuevas)"
        fi
    fi

    # VS Code: no se pone solo, porque es parchear los ficheros del programa
    # (scripts/vscode-transparente.py dice por que). Se dice como; y si se
    # eligio y una version nueva de VS Code se llevo el parche, se avisa.
    local vsc="hypr/scripts/vscode-transparente.py"
    "$REPO/$vsc" estado >/dev/null 2>&1
    case $? in
        0) gris "  VS Code: translucido" ;;
        1) aviso "VS Code se actualizo y volvio a ser opaco (luego, ciérralo y ábrelo)" \
                 "$(en_repo "$vsc" aplicar)" ;;
        2) gris "  VS Code: opaco; para verlo translucido: $vsc aplicar" ;;
    esac

    # Qt: Kvantum. Sin el paquete no hay tema base, y las apps Qt siguen opacas.
    if [ ! -f "$KVANTUM_BASE/$(basename "$KVANTUM_BASE").kvconfig" ]; then
        aviso "sin kvantum, Dolphin y las apps Qt se quedan con el fondo opaco" \
              "sudo pacman -S kvantum"
        return 0
    fi
    if [ "$SOLO_REVISAR" -eq 1 ]; then
        if "$REPO/hypr/scripts/gen-kvantum.py" --base "$KVANTUM_BASE" --check 2>/dev/null; then
            gris "  Kvantum: el tema Celiuz esta al dia"
        else
            gris "  (haria) generar el tema Kvantum Celiuz en $cfg/Kvantum/Celiuz"
        fi
    else
        "$REPO/hypr/scripts/gen-kvantum.py" --base "$KVANTUM_BASE" >/dev/null \
            && hecho "  Kvantum: tema Celiuz generado en $cfg/Kvantum/Celiuz" \
            || aviso "gen-kvantum.py fallo: las apps Qt se quedan como estaban"
    fi
    # Que Kvantum use ese tema. Si ya habia elegido OTRO, es del usuario.
    local kv="$cfg/Kvantum/kvantum.kvconfig" actual=""
    [ -f "$kv" ] && actual="$(sed -n 's/^theme=//p' "$kv" | head -1)"
    if [ "$actual" = "Celiuz" ]; then
        gris "  Kvantum: usa el tema Celiuz"
    elif [ -n "$actual" ]; then
        gris "  Kvantum: tienes elegido el tema «$actual»; no lo toco (Celiuz esta disponible)"
    elif [ "$SOLO_REVISAR" -eq 1 ]; then
        gris "  (haria) elegir el tema Celiuz en $kv"
    else
        hacer mkdir -p "$cfg/Kvantum"
        printf '[General]\ntheme=Celiuz\n' > "$kv"
        hecho "  Kvantum: tema Celiuz elegido"
    fi
    # Y que las apps Qt usen Kvantum: por qt6ct, que es como las configura
    # CachyOS (QT_QPA_PLATFORMTHEME=qt6ct). Se copia el qt6ct.conf la primera vez.
    local qt="$cfg/qt6ct/qt6ct.conf"
    if [ ! -f "$qt" ]; then
        gris "  sin $qt: las apps Qt no pasan por qt6ct y siguen con su estilo"
    elif grep -qx 'style=kvantum' "$qt"; then
        gris "  qt6ct: estilo kvantum"
    elif [ "$SOLO_REVISAR" -eq 1 ]; then
        gris "  (haria) poner style=kvantum en $qt"
    else
        [ -f "$qt.antes-celiuz" ] || hacer cp "$qt" "$qt.antes-celiuz"
        sed -i -e 's/^style=.*/style=kvantum/' -e 's/^custom_palette=.*/custom_palette=false/' "$qt"
        hecho "  qt6ct: estilo kvantum (el de antes, en $qt.antes-celiuz)"
    fi
}

# comprobar_hyprland_lua — que el Hyprland instalado lee Lua, y en que idioma
# esta la sesion abierta.
comprobar_hyprland_lua() {
    local version
    version="$(Hyprland --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -1)"
    if [ -z "$version" ]; then
        aviso "no pude saber la version de Hyprland; esta config necesita la 0.56 o mas nueva (Lua)"
    elif ! printf '%s\n' "0.56" "$version" | sort -V -C; then
        aviso "tienes Hyprland $version y esta config es Lua: hace falta la 0.56 o mas nueva"
        gris "    (sudo pacman -Syu). Mientras tanto se usa la config de hyprlang de puente."
    else
        gris "  Hyprland $version: lee la config en Lua (hypr/hyprland.lua)"
    fi

    # Si hay sesion abierta, se le pregunta en que idioma arranco: la que ya
    # estaba al traer los cambios sigue en hyprlang hasta cerrar sesion.
    if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v hyprctl >/dev/null 2>&1; then
        case "$(hyprctl eval 'return 1' 2>/dev/null)" in
            ok) gris "  la sesion abierta ya usa la config en Lua" ;;
            *only\ supported\ with\ the\ lua*)
                aviso "tu sesion abierta aun usa la config vieja (hyprlang): cierra sesion y vuelve a entrar"
                gris "    para pasar a la de Lua. Hasta entonces todo sigue funcionando igual." ;;
        esac
    fi
}

# recargar_sesion — un `hyprctl reload` a la sesion abierta, al final.
#
# No es por cortesia: `git pull` reescribe los ficheros de la config BORRANDOLOS
# y creandolos otra vez, y Hyprland, que vigila esos ficheros, a veces recarga
# justo en el hueco. Sale «Your config has errors: cannot open .../hyprland.lua:
# No such file or directory» y, peor, Hyprland DEJA DE VIGILAR: editar despues
# cualquier fichero de la config no recarga nada, y el aviso se queda puesto.
# Medido en anidado el 2026-10-20; solo lo cura un reload. Como el camino de
# siempre es `git pull && ./instalar.sh`, aqui queda curado justo despues.
recargar_sesion() {
    [ "$SOLO_REVISAR" -eq 1 ] && return 0
    [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] || return 0
    command -v hyprctl >/dev/null 2>&1 || return 0
    titulo "10. La sesion abierta"
    local errores
    if errores="$("$REPO/hypr/scripts/recargar.sh" -q 2>&1)"; then
        hecho "  config recargada, sin errores"
    else
        aviso "la config recargo con avisos o errores:"
        printf '%s\n' "$errores" | sed 's/^/    /'
    fi
}

# --- 3. CeliuzPaper ----------------------------------------------------------

celiuzpaper() {
    titulo "3. CeliuzPaper (selector de fondos)"
    hacer mkdir -p "$HOME/.local/bin" "$DATOS/applications" \
                   "$DATOS/icons/hicolor/scalable/apps"
    enlazar "$REPO/celiuzpaper/celiuzpaper.py"      "$HOME/.local/bin/celiuzpaper"
    enlazar "$REPO/celiuzpaper/celiuzpaper.desktop" "$DATOS/applications/celiuzpaper.desktop"
    enlazar "$REPO/celiuzpaper/celiuzpaper.svg"     "$DATOS/icons/hicolor/scalable/apps/celiuzpaper.svg"

    # El .desktop lanza `celiuzpaper` a secas y eso solo funciona si ~/.local/bin
    # esta en el PATH: las entradas de escritorio no expanden ~ ni $HOME, asi que
    # una ruta absoluta ahi seria la ruta del que hizo el repo (era el fallo:
    # Exec=/home/celiuz/...).
    case ":$PATH:" in
        *":$HOME/.local/bin:"*) ;;
        *) aviso "~/.local/bin no esta en tu PATH: ni el icono de CeliuzPaper ni las apps de terminal del lanzador abriran nada" ;;
    esac

    hacer update-desktop-database "$DATOS/applications" 2>/dev/null
    hacer gtk-update-icon-cache -f -t "$DATOS/icons/hicolor" 2>/dev/null
    hecho "  cachés de iconos y .desktop actualizadas"
}

# --- 4. El dock --------------------------------------------------------------

dock() {
    titulo "4. Dock"
    local gen="$REPO/hypr/scripts/gen-dock.py"
    if [ ! -e "$REPO/waybar/dock-apps.json" ]; then
        echo "  primera vez: busco tu terminal y tu navegador"
        hacer "$gen" seed --no-reload
    else
        gris "  ya tienes tu propio dock-apps.json (no lo toco)"
        # dock.jsonc y dock-icons.css SI se rehacen siempre: llevan las rutas
        # absolutas de los iconos de ESTA maquina.
        hacer "$gen" gen --no-reload
    fi
}

# lua_cadena <texto> — un literal de cadena de Lua (para escribir local.lua).
lua_cadena() {
    local t="$1"
    t="${t//\\/\\\\}"
    t="${t//\"/\\\"}"
    t="${t//$'\n'/ }"
    printf '"%s"' "$t"
}

# --- 5. Lo de esta maquina ----------------------------------------------------
#
# Un solo escritor para local.conf, a proposito: si la terminal y el tipo de
# equipo lo escribieran dos funciones distintas, la segunda borraria lo de la
# primera y el sintoma seria "se me olvida la terminal cada vez que instalo".

maquina_local() {
    titulo "5. Lo de esta maquina"

    local term
    term="$("$REPO/hypr/scripts/lib/apps.py" terminal 2>/dev/null)"
    if [ -z "$term" ]; then
        aviso "no encuentro ninguna terminal conocida; SUPER+RETURN no abrira nada"
        term="kitty"
    fi
    echo "  SUPER+RETURN abrira: $term"

    # Portatil o sobremesa. Lo decide el DMI de la BIOS; ver lib/maquina.py para
    # el porque de cada fuente y por que la bateria sola no basta.
    local tipo motivo conf_maquina
    tipo="$("$REPO/hypr/scripts/lib/maquina.py" tipo 2>/dev/null || echo escritorio)"
    # Se le PREGUNTA el motivo, no se le saca del --json con un sed. Lo de antes
    # era `sed -n 's/.*"motivo": ...'`, y en cuanto el --json crecio con el
    # perfil de teclado —que tambien trae su "motivo"— el patron empezo a casar
    # DOS veces y la linea salia partida en dos. Raspar JSON con sed se rompe
    # solo con anadir un campo.
    motivo="$("$REPO/hypr/scripts/lib/maquina.py" motivo 2>/dev/null)"

    # La distribucion del teclado, por el mismo camino: se le PREGUNTA, no se
    # deduce aqui. En un portatil sale de /etc/vconsole.conf y en un sobremesa se
    # queda la del autor; el porque de esa asimetria esta en maquina.py.
    local kb_layout kb_variant motivo_layout
    kb_layout="$("$REPO/hypr/scripts/lib/maquina.py" layout 2>/dev/null || echo 'us,latam')"
    kb_variant="$("$REPO/hypr/scripts/lib/maquina.py" variante 2>/dev/null || echo 'altgr-intl,')"
    motivo_layout="$(python3 -c 'import sys; sys.path.insert(0, sys.argv[1]); import maquina; print(maquina.perfil_teclado()["motivo_layout"])' "$REPO/hypr/scripts/lib" 2>/dev/null)"

    if [ "$tipo" = "laptop" ]; then
        conf_maquina='$HOME/.config/hypr/conf/teclado-laptop.conf'
        echo "  equipo: portatil  ($motivo)"
        gris "    se carga lua/teclado-laptop.lua: touchpad, tapa, brillo y el"
        gris "    perfil de teclado «completo» (kb_options vacio, o sea que el"
        gris "    Ctrl derecho sigue siendo Ctrl en TODOS los teclados)"
        echo "  teclado: $kb_layout  (la primera arranca activa; SUPER+DEL alterna)"
        gris "    $motivo_layout"
    else
        conf_maquina='$HOME/.config/hypr/conf/nada.conf'
        echo "  equipo: sobremesa  ($motivo)"
        gris "    no se carga nada de portatil"
        # Un sobremesa se queda con el perfil «sin-altgr», que es el teclado del
        # autor (ANSI de 75%, sin AltGr). A quien clone el repo con un teclado
        # completo eso le quita el Ctrl derecho a cambio de nada, y sin decirlo
        # en ningun sitio se pasa media hora buscando el fallo. No se detecta
        # sola —un teclado se enchufa y se desenchufa, y kb_options se lee al
        # arrancar—, asi que lo que toca es AVISAR.
        gris "    perfil de teclado «sin-altgr»: el Ctrl derecho hace de AltGr"
        gris "    (si tu teclado ya tiene AltGr no te hace falta: pon en tu"
        gris "    lua/personal.lua  hl.config({ input = { kb_options = \"\" } })"
    fi

    if [ "$SOLO_REVISAR" -eq 0 ]; then
        cat > "$REPO/hypr/conf/local.conf" <<EOF
# hypr/conf/local.conf — GENERADO por instalar.sh. NO se versiona.
#
# Lo de esta maquina y solo de esta. Se carga antes que keybinds.conf porque las
# variables de hyprlang son sustitucion de texto: si se definieran despues, los
# binds ya se habrian leido con el valor viejo.
#
# Para cambiar de terminal: edita la linea y recarga con SUPER+SHIFT+R.
\$terminal = $term

# Portatil o sobremesa, segun el DMI de la BIOS (scripts/lib/maquina.py).
# Este fichero lo carga hyprland.conf EL ULTIMO, para que corrija a input.conf y
# a keybinds.conf en vez de que ellos lo pisen a el.
#
# Detectado aqui: $tipo — $motivo
#
# Si se detecto mal, cambia esta linea a mano y recarga con SUPER+SHIFT+R; el
# siguiente ./instalar.sh la volvera a calcular.
\$conf_maquina = $conf_maquina

# La distribucion del teclado de ESTA maquina. La primera es la que arranca
# activa; SUPER+DEL alterna entre las dos.
#
# $motivo_layout
#
# Si no es la tuya, cambiala aqui y recarga con SUPER+SHIFT+R. Los nombres
# validos salen de: localectl list-x11-keymap-layouts
\$kb_layout = $kb_layout
\$kb_variant = $kb_variant
EOF
        hecho "  escrito hypr/conf/local.conf (el de la config vieja, de puente)"

        # Lo mismo para la config en Lua, que es la que usa Hyprland 0.56+.
        # local.conf se sigue escribiendo mientras exista el puente de hyprlang:
        # una sesion que arranco con el lo relee al recargar.
        local portatil=false
        [ "$tipo" = "laptop" ] && portatil=true
        cat > "$REPO/hypr/lua/local.lua" <<EOF
-- hypr/lua/local.lua — GENERADO por instalar.sh. NO se versiona.
--
-- Lo de esta maquina y solo de esta. Lo lee lua/maquina.lua, que pone los
-- valores de fabrica para lo que falte aqui.
--
-- Si algo no es lo tuyo, cambialo aqui y recarga con SUPER+SHIFT+R; el siguiente
-- ./instalar.sh lo volvera a calcular.
return {
    -- La terminal de SUPER+RETURN (scripts/lib/apps.py).
    terminal = $(lua_cadena "$term"),

    -- Portatil o sobremesa, segun el DMI de la BIOS (scripts/lib/maquina.py).
    -- Con true se carga lua/teclado-laptop.lua: touchpad, tapa, brillo y el
    -- teclado «completo».
    -- Detectado aqui: $tipo — $motivo
    portatil = $portatil,
    motivo = $(lua_cadena "$tipo — $motivo"),

    -- La distribucion del teclado de ESTA maquina. La primera es la que arranca
    -- activa; SUPER+DEL alterna entre las dos. Los nombres validos salen de:
    -- localectl list-x11-keymap-layouts
    -- $motivo_layout
    kb_layout = $(lua_cadena "$kb_layout"),
    kb_variant = $(lua_cadena "$kb_variant"),
}
EOF
        hecho "  escrito hypr/lua/local.lua"
    fi

    # --- Tu fichero, el que el repo no toca nunca ---
    #
    # Se crea VACIO si no existe, y no se pisa jamas si ya esta: aqui es donde
    # pones lo tuyo (un exec-once de un programa que solo tienes tu, un bind para
    # algo que no viene en este repo, un ajuste que prefieres distinto). Va el
    # ultimo en hyprland.conf, asi que desde ahi puedes pisar cualquier cosa.
    #
    # Existe porque hyprlang avisa por un `source` que no encuentra, y este repo
    # se toma en serio que `hyprctl configerrors` salga limpio en una instalacion
    # recien hecha.
    if [ ! -e "$REPO/hypr/conf/personal.conf" ]; then
        if [ "$SOLO_REVISAR" -eq 0 ]; then
            cat > "$REPO/hypr/conf/personal.conf" <<'EOF'
# hypr/conf/personal.conf — TUYO. No se versiona, y el repo no lo pisa nunca.
#
# Se carga el ULTIMO de todos, asi que aqui puedes anadir lo que quieras y
# tambien pisar cualquier ajuste o atajo del repo: en hyprlang gana el ultimo.
#
#   exec-once = mi-programa
#   bind = SUPER, G, exec, otra-cosa
#   bind = SUPER, Q, killactive     # pisar uno que ya existe
EOF
            hecho "  creado hypr/conf/personal.conf (vacio, para tus cosas)"
        else
            aviso "falta hypr/conf/personal.conf (lo crea el instalador)"
        fi
    else
        gris "  hypr/conf/personal.conf ya esta (no se toca)"
    fi

    # --- Lo tuyo, en la config Lua ---
    #
    # lua/personal.lua es el personal.conf de la config en Lua: tuyo, sin
    # versionar, cargado el ultimo. Si no existe y tu personal.conf tiene algo,
    # se TRADUCE (lib/migrar_personal.py): sin esto, al volver a entrar con la
    # config en Lua perderias en silencio lo que tuvieras — en la laptop del
    # autor, la escala 1.5 del televisor. Lo que no se sabe traducir se deja
    # comentado y se avisa. personal.conf NO se toca: la sesion que arranco con
    # la config vieja lo sigue leyendo hasta cerrar sesion.
    local personal_lua="$REPO/hypr/lua/personal.lua"
    local personal_conf="$REPO/hypr/conf/personal.conf"
    if [ -e "$personal_lua" ]; then
        gris "  hypr/lua/personal.lua ya esta (no se toca)"
    elif [ "$SOLO_REVISAR" -ne 0 ]; then
        aviso "falta hypr/lua/personal.lua (lo crea el instalador)"
    elif [ -e "$personal_conf" ] && grep -qvE '^[[:space:]]*(#|$)' "$personal_conf"; then
        local avisos_migracion
        if avisos_migracion="$(python3 "$REPO/hypr/scripts/lib/migrar_personal.py" \
                "$personal_conf" 2>&1 >"$personal_lua.nuevo")"; then
            mv "$personal_lua.nuevo" "$personal_lua"
            hecho "  traducido tu conf/personal.conf a hypr/lua/personal.lua"
            if [ -n "$avisos_migracion" ]; then
                aviso "hay lineas de personal.conf que no se tradujeron solas; estan comentadas en lua/personal.lua:"
                sed 's/^/      /' <<<"$avisos_migracion"
            fi
        else
            rm -f "$personal_lua.nuevo"
            aviso "no pude traducir conf/personal.conf: $avisos_migracion"
        fi
    else
        cat > "$personal_lua" <<'EOF'
-- hypr/lua/personal.lua — TUYO. No se versiona, y el repo no lo pisa nunca.
--
-- Se carga el ULTIMO de todos, asi que aqui puedes anadir lo que quieras y
-- tambien pisar cualquier ajuste o atajo del repo: gana el ultimo que habla.
--
--   hl.on("hyprland.start", function() hl.exec_cmd("mi-programa") end)
--   hl.bind("SUPER + G", hl.dsp.exec_cmd("otra-cosa"))
--   hl.monitor({ output = "DP-1", mode = "2560x1440@144", position = "0x0", scale = 1 })
--   hl.config({ input = { kb_options = "" } })
--
-- Mas ejemplos, con su porque, en los modulos de hypr/lua/.
EOF
        hecho "  creado hypr/lua/personal.lua (vacio, para tus cosas)"
    fi

    # --- El lado derecho de la barra, y el sensor de temperatura ---
    #
    # Las dos cosas van al mismo fichero generado (waybar/local.jsonc) porque las
    # dos son de esta caja y de ninguna otra, y porque waybar solo mira el PRIMER
    # sitio donde aparece cada clave: si esto se repartiera en dos generados
    # habria que vigilar el orden de los include.
    #
    # El sensor: la ruta del hwmon de la CPU depende del procesador (k10temp en
    # AMD, coretemp en Intel) y no se puede versionar. La averigua sensores.py.
    # Si no reconoce ninguno se deja la clave fuera a proposito y waybar cae a
    # su thermal_zone0: mejor su valor por defecto que una ruta inventada.
    local sensor_ruta sensor_entrada
    sensor_ruta="$("$REPO/hypr/scripts/lib/sensores.py" ruta 2>/dev/null || true)"
    sensor_entrada="$("$REPO/hypr/scripts/lib/sensores.py" entrada 2>/dev/null || true)"
    if [ -n "$sensor_ruta" ]; then
        gris "    sensor de CPU: $(basename "$(dirname "$sensor_ruta")") ($sensor_ruta)"
    else
        aviso "no reconozco el sensor de temperatura de esta CPU"
        gris "    la barra usara el thermal_zone0 de waybar, que puede no ser la CPU"
        gris "    mira que hay con: hypr/scripts/lib/sensores.py"
    fi
    #
    # La bateria solo tiene sentido en un portatil, y en un sobremesa no basta
    # con que "no se vea": el modulo dejaria un hueco vacio en la barra, porque
    # waybar crea el widget igual aunque no encuentre ninguna bateria (solo deja
    # un aviso "No batteries." en el log). Asi que se decide aqui, sacando el
    # modulo de la lista.
    #
    # La lista NO se escribe a mano en dos sitios: se lee de waybar/derecha.jsonc
    # —la versionada, la del sobremesa— y se le mete "battery" delante de las
    # notificaciones. Quien anada un modulo alli lo tendra en las dos maquinas
    # sin tocar este script.
    if [ "$SOLO_REVISAR" -eq 0 ]; then
        if BATERIA="$( [ "$tipo" = "laptop" ] && echo si || echo no )" \
           SENSOR_RUTA="$sensor_ruta" SENSOR_ENTRADA="$sensor_entrada" \
           python3 - "$REPO/waybar/derecha.jsonc" "$REPO/waybar/local.jsonc" \
                     "$REPO/waybar/sensores.jsonc" <<'PY'
import json, os, re, sys

origen, destino, origen_sensores = sys.argv[1], sys.argv[2], sys.argv[3]
con_bateria = os.environ.get("BATERIA") == "si"

def leer_jsonc(ruta):
    """Un .jsonc del repo, ya sin comentarios.

    json no entiende los comentarios de un .jsonc. Se quitan solo los que ocupan
    la linea entera: quitarlos en cualquier posicion se llevaria por delante
    cualquier "//" que apareciera dentro de una cadena.
    """
    crudo = open(ruta, encoding="utf-8").read()
    limpio = "\n".join(l for l in crudo.splitlines() if not l.lstrip().startswith("//"))
    return json.loads(limpio)

modulos = leer_jsonc(origen)["modules-right"]

if con_bateria and "battery" not in modulos:
    # Junto a los otros indicadores de estado y antes de las notificaciones. Si
    # algun dia ese modulo no esta, va al final: nunca se pierde.
    pos = modulos.index("custom/notificaciones") if "custom/notificaciones" in modulos else len(modulos)
    modulos.insert(pos, "battery")

# El modulo de temperatura sale del versionado y solo se le anade la ruta del
# sensor de esta caja. Asi lo que se ve (formato, iconos, umbral) se toca en un
# solo sitio —waybar/sensores.jsonc— y llega aqui en el siguiente ./instalar.sh.
salida = {"modules-right": modulos}
ruta_sensor = os.environ.get("SENSOR_RUTA", "").strip()
entrada_sensor = os.environ.get("SENSOR_ENTRADA", "").strip()
if ruta_sensor and entrada_sensor:
    temperatura = leer_jsonc(origen_sensores)["temperature"]
    # Delante, para que se lean antes que el resto al abrir el fichero: son lo
    # unico de aqui que no vale en otra maquina.
    salida["temperature"] = dict(
        {"hwmon-path-abs": ruta_sensor, "input-filename": entrada_sensor},
        **temperatura)

cabecera = (
    "// waybar/local.jsonc — GENERADO por instalar.sh. NO se versiona.\n"
    "//\n"
    "// Lo de ESTA maquina: el lado derecho de la barra y la ruta del sensor de\n"
    "// temperatura de la CPU. Lo carga config.jsonc por \"include\", y va el\n"
    "// primero: en waybar gana el primero que define una clave, asi que esto\n"
    "// manda sobre waybar/derecha.jsonc y waybar/sensores.jsonc.\n"
    "//\n"
    "// Equipo detectado: %s.\n"
    "// Sensor de CPU: %s.\n"
    "// Si te lo detecto mal, mira el motivo en hypr/conf/local.conf (el equipo)\n"
    "// o pasa hypr/scripts/lib/sensores.py (el sensor), y repite ./instalar.sh.\n"
    % ("portatil (lleva bateria)" if con_bateria else "sobremesa (sin bateria)",
       ("%s (%s)" % (ruta_sensor, entrada_sensor)) if ruta_sensor
       else "ninguno reconocido; waybar caera a thermal_zone0")
)
with open(destino, "w", encoding="utf-8") as f:
    f.write(cabecera + json.dumps(salida, indent=4, ensure_ascii=False) + "\n")
PY
        then
            hecho "  escrito waybar/local.jsonc"
        else
            aviso "no se pudo generar waybar/local.jsonc"
            gris "    la barra se queda con waybar/derecha.jsonc, sin bateria"
        fi
    fi
}

# --- 6. Fondo de pantalla ----------------------------------------------------

fondo() {
    titulo "6. Fondo de pantalla"
    if [ -e "$REPO/hypr/wallpapers/current" ]; then
        verde "  ya hay uno elegido: $(basename "$(readlink -f "$REPO/hypr/wallpapers/current")")"
    else
        echo "  todavia no hay ninguno (los videos no se versionan, pesan mucho)"
        gris "    elige uno con: celiuzpaper"
        gris "    o a mano con:  hypr/scripts/set-wallpaper.sh <ruta-al-video>"
    fi
    # La carpeta de videos del sistema, que es un modulo mas del selector. Se
    # pregunta a la libreria para no repetir aqui la logica de XDG.
    local videos
    videos=$(python3 -c "
import sys; sys.path.insert(0, '$REPO/hypr/scripts/lib')
import wallpapers as wp
print(wp.carpeta_videos() or '')" 2>/dev/null)
    if [ -n "$videos" ]; then
        gris "  tu carpeta de videos: $videos  (sale como modulo en celiuzpaper)"
    fi
}

# --- 7. La pantalla -----------------------------------------------------------
# No hay nada que instalar: se mide en caliente cada vez. Se ensena para que se
# vea CON QUE numeros va a trabajar el escritorio en este equipo, que es de donde
# salen las medidas del bloqueo y del selector de fondos.

pantalla() {
    titulo "7. Pantalla"
    local resumen codigo
    # Lo que decide si esto fue bien es el CODIGO DE SALIDA, no que haya salido
    # texto. Antes era `2>/dev/null` con un `-z` delante, y esa pareja tiene un
    # punto ciego: un fallo A MEDIA IMPRESION deja la variable con lo ya escrito
    # —o sea, no vacia—, asi que no saltaba el aviso, el traceback se iba al
    # limbo y el instalador terminaba diciendo «sin pendientes» con esta seccion
    # cortada por la mitad. Paso de verdad, y duro dos sesiones.
    resumen=$("$REPO/hypr/scripts/lib/pantalla.py" 2>&1)
    codigo=$?
    [ -n "$resumen" ] && printf '%s\n' "$resumen" | sed '/^$/d' | sed 's/^/  /'
    if [ "$codigo" -ne 0 ]; then
        aviso "lib/pantalla.py fallo al medir (codigo $codigo): lo de arriba esta incompleto"
        return
    fi
    if [ -z "$resumen" ]; then
        aviso "no se pudo medir la pantalla (lib/pantalla.py)"
        return
    fi
    if printf '%s' "$resumen" | grep -q "NO detectada"; then
        aviso "sin pantalla detectada: se usan medidas de reserva (1920x1080)"
    fi
}

# --- 8. Pantalla de inicio de sesion (SDDM) ----------------------------------
# ES EL UNICO PASO DE LA INSTALACION NORMAL QUE PIDE ROOT: un tema de SDDM no
# tiene equivalente por usuario, tiene que vivir en /usr/share/sddm/themes.
#
# Hasta el 2026-11-05 iba solo aparte (--sddm), para que `./instalar.sh` no
# pidiera contraseña nunca. Salio mal en la practica: quien instalaba el repo
# (a mano o pidiendoselo a Claude Code) se quedaba sin pantalla de inicio y
# tenia que saber que existia otra orden. Ahora la instalacion normal la pone
# si falta o si la copia instalada es vieja, pidiendo la contraseña UNA vez:
# en la terminal si hay una, y si no (Claude Code) en una tarjeta
# (hypr/scripts/pedir-clave.py). Si ya esta al dia no pide nada, y
# --sin-sddm se la salta. Decir «Ahora no» deja el resto instalado igual.
#
# No es imprescindible: sin ella el escritorio funciona igual y solo te falta
# la pantalla del arranque.

SDDM_TEMA="/usr/share/sddm/themes/celiuz"
SDDM_DROPIN="/etc/sddm.conf.d/10-celiuz.conf"
# Que Ctrl+Alt+Shift+Esc no saque SDDM encima del bloqueo (la cabecera del
# fichero cuenta lo que paso). Va con el tema porque es SDDM quien atiende la
# tecla, y la copia se compara con la del repo como las de --radio.
SDDM_SAK_ORIGEN="$REPO/sistema/logind/celiuz-sin-sak.conf"
SDDM_SAK="${CELIUZ_LOGIND_RAIZ:-}/etc/systemd/logind.conf.d/celiuz-sin-sak.conf"
# La carpeta del fondo del login. Es tuya y la lee el grupo `sddm`; ver
# preparar_fondo_sddm para por que existe y por que va con setgid.
SDDM_COMPARTIDA="${SDDM_COMPARTIDA:-/var/lib/sddm-celiuz}"

# Segundos del video que se copian. El greeter se ve unos segundos y el fichero
# acaba en /usr/share, que no es sitio para los 700 MB de un fondo largo. Se
# puede subir:  SDDM_SEGUNDOS=60 ./instalar.sh --sddm
SDDM_SEGUNDOS="${SDDM_SEGUNDOS:-30}"

# Hacer algo como root, contandolo antes. En --revisar no pide contrasena ni
# toca nada, para que se pueda mirar que haria sin dar permisos.
raiz() {
    if [ "$SOLO_REVISAR" -eq 1 ]; then
        gris "  (haria, como root) $*"
        return 0
    fi
    if [ "$(id -u)" -eq 0 ]; then
        "$@"
    elif [ "${SUDO_TARJETA:-0}" -eq 1 ]; then
        sudo -A "$@"
    else
        sudo "$@"
    fi
}

# pedir_permiso "MOTIVO" → 0 si ya se puede usar `raiz` sin que vuelva a
# preguntar. La contraseña se pide UNA vez (sudo -v) y sudo la recuerda unos
# minutos para este proceso. Donde se pide:
#   - con terminal: alli, despues de un «¿lo hago ahora? [S/n]»;
#   - sin terminal pero con sesion grafica (Claude Code, un atajo): en la
#     tarjeta de pedir-clave.py, que tiene su «Ahora no»;
#   - sin ninguna de las dos: no se pide, se avisa (1).
# OJO: `raiz` no puede ir detras de una tuberia (`algo | raiz tee`): eso lo
# corre en un subproceso, sudo lo ve como otro y volveria a preguntar.
SUDO_TARJETA=0
pedir_permiso() {
    local motivo="$1" resp
    [ "$(id -u)" -eq 0 ] && return 0
    sudo -n true 2>/dev/null && return 0
    if [ -t 0 ]; then
        echo "  $motivo necesita tu contraseña (la de sudo)."
        printf '  ¿Lo hago ahora? [S/n] '
        read -r resp || resp=n
        case "$resp" in [nN]*) return 1 ;; esac
        sudo -v
        return
    fi
    if [ -n "${WAYLAND_DISPLAY:-}" ] && [ -x "$REPO/hypr/scripts/pedir-clave.py" ]; then
        echo "  $motivo necesita tu contraseña: te la pido en una ventana"
        export SUDO_ASKPASS="$REPO/hypr/scripts/pedir-clave.py"
        export CELIUZ_CLAVE_MOTIVO="Para $motivo: instalar.sh tiene que copiar ficheros en carpetas del sistema. Se pide una sola vez."
        if sudo -A -v 2>/dev/null; then
            SUDO_TARJETA=1
            return 0
        fi
        return 1
    fi
    return 1
}

# El fondo del arranque NO se copia a /usr/share, y esa es toda la gracia.
#
# La primera version si lo copiaba, y salio mal en cuanto se uso de verdad:
# /usr/share es de root, asi que cada cambio de fondo obligaba a volver a pasar
# `--sddm` y teclear la contrasena. Quien cambia de fondo a menudo simplemente
# se quedaba con el login enseñando un fondo viejo.
#
# Ahora se crea UNA VEZ una carpeta compartida —tuya, legible por el usuario
# `sddm`— y los dos ficheros del tema pasan a ser ENLACES a ella. El QML los
# carga por ruta relativa y no se entera. A partir de ese momento el fondo del
# login lo rehace `hypr/scripts/sddm-fondo.sh` sin permisos de ninguna clase,
# solo, cada vez que fijas un fondo.
#
# El 2750 es lo que hace que funcione: setgid + grupo `sddm`. Los ficheros que
# crees dentro nacen con ese grupo y el greeter puede leerlos. Sin el setgid
# nacerian con TU grupo y el greeter se encontraria un permiso denegado, que en
# el arranque se ve como "el fondo no sale" y nada mas.
preparar_fondo_sddm() {
    local origen="$1"

    echo "  carpeta compartida -> $SDDM_COMPARTIDA"
    if [ "$SOLO_REVISAR" -eq 1 ]; then
        gris "  (haria, como root) install -d -m 2750 -o $USER -g sddm $SDDM_COMPARTIDA"
        gris "  (haria, como root) enlazar fondo.jpg y fondo.mp4 del tema ahi"
        gris "  (haria) generar el fondo con hypr/scripts/sddm-fondo.sh"
        return 0
    fi

    if ! getent group sddm >/dev/null 2>&1; then
        aviso "no existe el grupo sddm: no puedo dejar el fondo automatico"
        return 1
    fi

    raiz install -d -m 2750 -o "$USER" -g sddm "$SDDM_COMPARTIDA"

    # Los enlaces. Se rehacen siempre: si una instalacion vieja dejo ficheros de
    # verdad aqui, hay que sustituirlos o seguirian ganando ellos.
    local f
    for f in fondo.jpg fondo.mp4; do
        raiz ln -sfn "$SDDM_COMPARTIDA/$f" "$SDDM_TEMA/$f"
    done
    hecho "  el tema apunta a la carpeta compartida"

    echo "  fondo: $(basename "$origen")"
    "$REPO/hypr/scripts/sddm-fondo.sh" --forzar
    if [ -f "$SDDM_COMPARTIDA/fondo.jpg" ]; then
        hecho "  fondo generado ($(du -sh "$SDDM_COMPARTIDA" | cut -f1))"
    else
        aviso "no se pudo generar el fondo del login (ffmpeg?)"
    fi
    gris "    a partir de ahora se rehace solo al cambiar de fondo"
}

# El titulo del paso 8 sale una vez aunque pasen por el dos funciones.
SDDM_TITULO=0
sddm_titulo() {
    [ "$SDDM_TITULO" -eq 1 ] && return 0
    SDDM_TITULO=1
    titulo "8. Pantalla de inicio de sesion (SDDM)"
}

sddm_instalar() {
    sddm_titulo

    # El nombre de la funcion NO es `sddm` a proposito: `command -v sddm`
    # encontraria la funcion en vez del programa y esta comprobacion diria que si
    # siempre, hasta en un equipo sin SDDM.
    if ! command -v sddm >/dev/null 2>&1; then
        aviso "SDDM no esta instalado: este tema es solo para el"
        gris "    si usas greetd, ly o gdm, esta pantalla no te sirve"
        gris "    para SDDM:  sudo pacman -S sddm && sudo systemctl enable sddm"
        return
    fi

    # Estar instalado no es estar arrancando.
    if ! systemctl is-enabled sddm.service >/dev/null 2>&1; then
        aviso "SDDM no esta habilitado: el tema se instala, pero no lo veras hasta activarlo" \
              "sudo systemctl enable sddm.service"
    fi

    # El modulo QML de video. Se busca la carpeta y no se pregunta a pacman a
    # proposito: asi la comprobacion sigue diciendo la verdad en una distro que
    # no sea Arch.
    if [ ! -d /usr/lib/qt6/qml/QtMultimedia ] && [ ! -d /usr/lib64/qt6/qml/QtMultimedia ]; then
        aviso "falta el modulo QML de video: el fondo saldra quieto (fotograma)" \
              "sudo pacman -S qt6-multimedia qt6-multimedia-ffmpeg"
    fi

    # Un `Current=` en /etc/sddm.conf GANA sobre el drop-in, asi que si hay uno
    # el tema se instalaria y no se veria. Mas vale decirlo que dejar a alguien
    # buscando por que no cambia nada.
    if grep -qE '^[[:space:]]*Current[[:space:]]*=' /etc/sddm.conf 2>/dev/null; then
        aviso "/etc/sddm.conf ya fija un tema y ese manda sobre el drop-in"
        gris "    quita esa linea Current= o ponla a: Current=celiuz"
    fi

    echo "  tema -> $SDDM_TEMA"
    raiz install -d -m 755 "$SDDM_TEMA"
    local f
    for f in Main.qml FondoVideo.qml Colores.qml theme.conf metadata.desktop; do
        if [ ! -f "$REPO/sddm/celiuz/$f" ]; then
            aviso "falta $f en el repo: el tema quedaria a medias"
            return
        fi
        raiz install -m 644 "$REPO/sddm/celiuz/$f" "$SDDM_TEMA/$f"
    done
    hecho "  tema copiado"

    local origen=""
    [ -e "$REPO/hypr/wallpapers/current" ] && \
        origen="$(readlink -f "$REPO/hypr/wallpapers/current")"
    if [ -n "$origen" ] && [ -f "$origen" ]; then
        preparar_fondo_sddm "$origen"
    else
        gris "  todavia no hay fondo elegido: la pantalla usara su degradado"
        gris "    elige uno con celiuzpaper y vuelve a pasar ./instalar.sh --sddm"
    fi

    # El drop-in, y no /etc/sddm.conf: ese fichero puede tener ya cosas tuyas
    # (autologin, por ejemplo) y machacarlo seria justo la clase de sorpresa que
    # este repo evita. Un fichero propio se quita borrandolo.
    if [ "$SOLO_REVISAR" -eq 1 ]; then
        gris "  (haria, como root) escribir $SDDM_DROPIN con Current=celiuz"
    else
        raiz install -d -m 755 /etc/sddm.conf.d
        # Con < <(...) y no con una tuberia: ver pedir_permiso.
        raiz tee "$SDDM_DROPIN" >/dev/null < <(printf '%s\n' \
            "# GENERADO por $REPO/instalar.sh" \
            "# Se quita con: ./instalar.sh --sddm-quitar" \
            "[Theme]" \
            "Current=celiuz")
        hecho "  $SDDM_DROPIN escrito"
    fi

    # logind lo relee con un reload (SIGHUP), sin cerrar ninguna sesion.
    raiz install -D -m 644 -o root -g root "$SDDM_SAK_ORIGEN" "$SDDM_SAK"
    raiz systemctl reload systemd-logind
    hecho "  Ctrl+Alt+Shift+Esc ya no saca SDDM encima del bloqueo ($SDDM_SAK)"

    echo
    gris "  pruebalo SIN reiniciar:"
    gris "    sddm-greeter-qt6 --test-mode --theme $SDDM_TEMA"
    gris "  si algo saliera mal en el arranque: Ctrl+Alt+F2, entra por consola y"
    gris "    sudo rm $SDDM_DROPIN"
}

sddm_quitar() {
    titulo "Quitar la pantalla de inicio de sesion"
    raiz rm -f "$SDDM_DROPIN"
    raiz rm -f "$SDDM_SAK"
    raiz systemctl reload systemd-logind
    raiz rm -rf "$SDDM_TEMA"
    # La compartida tambien: si no, quedaria una carpeta con tu fondo dentro de
    # /var/lib que ya no usa nadie y que nadie relacionaria con esto.
    raiz rm -rf "$SDDM_COMPARTIDA"
    hecho "  quitado: SDDM vuelve a su tema de siempre en el proximo arranque"
}

# sddm_pendiente → 0 si hay SDDM y al tema le falta algo: no esta, la copia
# es vieja (un git pull con QML o colores nuevos no llega solo, lo vio la
# laptop el 2026-10-21), falta lo de logind o la carpeta del fondo.
sddm_pendiente() {
    command -v sddm >/dev/null 2>&1 || return 1
    [ -f "$SDDM_TEMA/Main.qml" ] || return 0
    local f
    for f in Main.qml FondoVideo.qml Colores.qml theme.conf metadata.desktop; do
        cmp -s "$REPO/sddm/celiuz/$f" "$SDDM_TEMA/$f" || return 0
    done
    cmp -s "$SDDM_SAK_ORIGEN" "$SDDM_SAK" || return 0
    [ -d "$SDDM_COMPARTIDA" ] || return 0
    return 1
}

# El paso 8 de la instalacion normal: si hay algo que poner, se pide la
# contraseña y se pone; si no (o dijiste que no), se dice como esta.
sddm_paso() {
    if [ "$SIN_SDDM" -eq 0 ] && [ "$SOLO_REVISAR" -eq 0 ] && sddm_pendiente; then
        sddm_titulo
        if pedir_permiso "la pantalla de inicio de sesion"; then
            sddm_instalar
            return
        fi
        gris "  sin contraseña no se toca: el resto se instala igual"
    fi
    sddm_estado
}

# Como esta, sin tocar nada (--revisar, --sin-sddm, o si dijiste que no).
sddm_estado() {
    sddm_titulo
    if [ -f "$SDDM_TEMA/Main.qml" ]; then
        verde "  el tema celiuz esta puesto"
        # Lo que se ve al arrancar es una COPIA: un git pull con colores o QML
        # nuevos no llega solo (lo vio la laptop, 2026-10-21).
        local f vieja=""
        for f in Main.qml FondoVideo.qml Colores.qml theme.conf metadata.desktop; do
            cmp -s "$REPO/sddm/celiuz/$f" "$SDDM_TEMA/$f" || vieja="$vieja $f"
        done
        [ -z "$vieja" ] || aviso "el tema instalado es una copia VIEJA (${vieja# }) (pide tu contraseña)" "$(en_repo ./instalar.sh)"
        cmp -s "$SDDM_SAK_ORIGEN" "$SDDM_SAK" \
            || aviso "Ctrl+Alt+Shift+Esc puede sacar SDDM encima del bloqueo (pide tu contraseña)" "$(en_repo ./instalar.sh)"
        if [ -d "$SDDM_COMPARTIDA" ]; then
            gris "    el fondo se rehace solo al cambiar de fondo"
        else
            aviso "el fondo del login NO se actualiza solo (instalacion antigua; pide tu contraseña)" \
                  "$(en_repo ./instalar.sh)"
        fi
    else
        if command -v sddm >/dev/null 2>&1; then
            aviso "la pantalla de inicio de sesion no esta puesta (pide tu contraseña)" "$(en_repo ./instalar.sh)"
        else
            echo "  este equipo no usa SDDM: no hay nada que poner"
        fi
    fi
}

# --- 8b. Gancho del USB al despertar ----------------------------------------
#
# El controlador xHCI del chipset AMD 500 (0000:02:00.0) es el de los puertos
# de atras, donde esta el receptor del teclado inalambrico 2.4G. Al despertar el
# kernel lo reinicia y el receptor no vuelve solo: hay que desenchufarlo y
# volverlo a enchufar (2026-11-13). Un gancho de systemd-sleep lo recupera solo
# en cada despertar, y cuando el fallo no aparece no toca nada (mira el diario
# antes de actuar). Es sistema/systemd-sleep/celiuz-usb-resume.sh.

SLEEP_DIR="/etc/systemd/system-sleep"
GANCHO_USB="$REPO/sistema/systemd-sleep/celiuz-usb-resume.sh"
GANCHO_USB_PUESTO="$SLEEP_DIR/celiuz-usb-resume.sh"

usb_pendiente() {
    cmp -s "$GANCHO_USB" "$GANCHO_USB_PUESTO" && return 1
    return 0
}

usb_instalar() {
    titulo "8b. Teclado USB al volver de suspender o hibernar"
    raiz install -D -m 755 -o root -g root "$GANCHO_USB" "$GANCHO_USB_PUESTO"
    hecho "  puesto $GANCHO_USB_PUESTO"
    gris "  si el controlador 0000:02:00.0 se reinicia al despertar, lo vuelve a"
    gris "  enlazar solo: el teclado inalambrico ya no hay que reconectarlo"
}

# El paso 8b de la instalacion normal: si hay algo que poner, se pide la
# contraseña y se pone; si no (o dijiste que no), se dice como esta.
usb_paso() {
    if [ "$SOLO_REVISAR" -eq 0 ] && usb_pendiente; then
        if pedir_permiso "el gancho del teclado USB al despertar"; then
            usb_instalar
            return
        fi
        gris "  sin contraseña no se toca: el resto se instala igual"
    fi
    usb_estado
}

usb_estado() {
    if [ ! -f "$GANCHO_USB_PUESTO" ]; then
        aviso "el teclado inalambrico puede no volver al despertar (pide tu contraseña)" "$(en_repo ./instalar.sh)"
    elif ! cmp -s "$GANCHO_USB" "$GANCHO_USB_PUESTO"; then
        aviso "el gancho del USB al despertar es una copia vieja (pide tu contraseña)" "$(en_repo ./instalar.sh)"
    else
        gris "  teclado USB al despertar: gancho puesto"
    fi
}

# --- 8c. Hibernar con NVIDIA ---------------------------------------------------
#
# Con el driver de NVIDIA dentro del initramfs (chwd lo mete para el arranque
# temprano) hibernar NO vuelve: al restaurar, el driver del arranque se niega a
# congelarse (`nv_pmops_freeze returns -5`) y el kernel tira la imagen y arranca
# de cero. Medido en la PC el 2026-11-18. El arreglo es sacarlo del initramfs con
# sistema/mkinitcpio/99-celiuz-hibernar-nvidia.conf; el porque entero, ahi.
# Solo hace falta en un equipo con NVIDIA.

HIBERNAR_CONF="$REPO/sistema/mkinitcpio/99-celiuz-hibernar-nvidia.conf"
HIBERNAR_CONF_PUESTO="/etc/mkinitcpio.conf.d/99-celiuz-hibernar-nvidia.conf"

hibernar_aplica() {
    [ -d /sys/module/nvidia ] || lspci 2>/dev/null | grep -qi 'vga.*nvidia\|3d.*nvidia'
}

hibernar_pendiente() {
    hibernar_aplica || return 1
    cmp -s "$HIBERNAR_CONF" "$HIBERNAR_CONF_PUESTO" && return 1
    return 0
}

hibernar_instalar() {
    titulo "8c. Hibernar con NVIDIA"
    raiz install -D -m 644 -o root -g root "$HIBERNAR_CONF" "$HIBERNAR_CONF_PUESTO"
    hecho "  puesto $HIBERNAR_CONF_PUESTO"
    # Con Limine (CachyOS) `mkinitcpio -P` no sirve: no hay presets y se para a
    # preguntar si correr limine-mkinitcpio (visto en la PC el 2026-11-18). Ese
    # es el que regenera los initramfs que arranca Limine, de todos los kernels.
    local regenerar="mkinitcpio -P"
    command -v limine-mkinitcpio >/dev/null 2>&1 && regenerar="limine-mkinitcpio"
    gris "  regenerando el initramfs ($regenerar), tarda un poco..."
    # shellcheck disable=SC2086
    if raiz $regenerar </dev/null >/dev/null 2>&1; then
        hecho "  initramfs sin el driver de NVIDIA: hibernar ya puede volver"
    else
        aviso "$regenerar fallo: córrelo tú y mira el error" "sudo $regenerar"
    fi
}

hibernar_paso() {
    if [ "$SOLO_REVISAR" -eq 0 ] && hibernar_pendiente; then
        if pedir_permiso "sacar el driver de NVIDIA del initramfs para que hibernar vuelva"; then
            hibernar_instalar
            return
        fi
        gris "  sin contraseña no se toca: el resto se instala igual"
    fi
    hibernar_estado
}

hibernar_estado() {
    if ! hibernar_aplica; then
        gris "  hibernar: sin NVIDIA, nada que ajustar"
    elif [ ! -f "$HIBERNAR_CONF_PUESTO" ]; then
        aviso "con NVIDIA, hibernar no vuelve (arranca de cero) (pide tu contraseña)" "$(en_repo ./instalar.sh)"
    elif ! cmp -s "$HIBERNAR_CONF" "$HIBERNAR_CONF_PUESTO"; then
        aviso "el ajuste de hibernar es una copia vieja (pide tu contraseña)" "$(en_repo ./instalar.sh)"
    else
        gris "  hibernar con NVIDIA: driver fuera del initramfs"
    fi
}

# --- 8d. Hibernar: swap en disco (--hibernar) -----------------------------------
#
# Para hibernar, la memoria se escribe en una swap que sobreviva al apagado. La
# de fabrica de CachyOS es zram, que vive EN la RAM: con solo eso logind dice
# CanHibernate = "na" y la opcion Hibernar del menu no hace nada. Le paso a la
# laptop el 2026-12-07; la PC ya tenia su swap en disco (puesta a mano).
#
# Lo que decide NO es portatil o sobremesa, ni Intel o AMD: es si hay swap en
# disco. Con graficos integrados (i915, amdgpu) hibernar no pide nada mas; con
# NVIDIA hace falta ademas el paso 8c. Por eso un equipo que ya tiene su swap en
# disco (la PC) no se toca: el paso dice que esta y se va.
#
# No entra en la instalacion normal: son GB de disco (tantos como RAM) y no
# todo el mundo hiberna. La normal solo dice como esta; se pone a proposito con
# `./instalar.sh --hibernar`, que PIDE TU CONTRASEÑA.
#
# El fichero va en /swap/swapfile. En btrfs, /swap es un subvolumen propio: btrfs
# no deja fotografiar un subvolumen con una swap activa dentro (snapper y
# limine-snapper-sync se pararian), y uno anidado queda fuera de las fotos de @.

SWAP_UNIDAD="$REPO/sistema/hibernar/swap-swapfile.swap"
# CELIUZ_SWAP_UNIDAD y PROC_SWAPS solo los cambian las pruebas (unidad/hibernar-swap).
SWAP_UNIDAD_PUESTA="${CELIUZ_SWAP_UNIDAD:-/etc/systemd/system/swap-swapfile.swap}"
SWAP_DIR="/swap"
SWAP_FICHERO="$SWAP_DIR/swapfile"
PROC_SWAPS="${PROC_SWAPS:-/proc/swaps}"

# swap_disco_kb — KB de swap activa que NO es zram. Falla si no se puede leer.
swap_disco_kb() {
    [ -r "$PROC_SWAPS" ] || return 1
    awk 'NR > 1 && $1 !~ /^\/dev\/zram/ { s += $3 } END { print s + 0 }' "$PROC_SWAPS"
}

# swap_hibernar_gib — tanta swap como RAM, redondeada hacia arriba a GiB. La
# imagen va comprimida y suele ocupar menos, pero lo que ya este en la swap de
# disco cuenta tambien, y quedarse corto aborta la hibernacion.
swap_hibernar_gib() {
    awk '/^MemTotal:/ { print int(($2 + 1048575) / 1048576) }' /proc/meminfo
}

# lo que contesta logind (yes / na / no / challenge), o nada si no se pudo preguntar
logind_puede_hibernar() {
    busctl call org.freedesktop.login1 /org/freedesktop/login1 \
        org.freedesktop.login1.Manager CanHibernate 2>/dev/null \
        | sed -n 's/^s "\(.*\)"$/\1/p'
}

hibernar_swap_estado() {
    local kb
    if ! kb="$(swap_disco_kb)"; then
        gris "  hibernar: no pude leer $PROC_SWAPS"
    elif [ "$kb" -gt 0 ]; then
        gris "  hibernar: hay swap en disco ($((kb / 1024)) MB)"
    else
        gris "  hibernar: solo hay zram (swap en la RAM), así que Hibernar no funciona;"
        gris "  si lo quieres: ./instalar.sh --hibernar (crea $SWAP_FICHERO, pide tu contraseña)"
    fi
}

hibernar_swap_instalar() {
    titulo "8d. Hibernar: swap en disco"
    local kb gib fs libre
    kb="$(swap_disco_kb)" || kb=0
    if [ "$kb" -gt 0 ] && [ ! -f "$SWAP_UNIDAD_PUESTA" ]; then
        gris "  ya hay swap en disco ($((kb / 1024)) MB) y no es la de aqui: no se toca"
        return 0
    fi
    gib="$(swap_hibernar_gib)"
    fs="$(findmnt -no FSTYPE /)"
    if [ ! -e "$SWAP_FICHERO" ]; then
        case "$fs" in
            btrfs|ext4|xfs) ;;
            *) aviso "no sé crear la swap en un sistema de ficheros $fs: hazla a mano"; return 1 ;;
        esac
        libre="$(df --output=avail -BG / | tail -1 | tr -dc 0-9)"
        if [ "${libre:-0}" -lt $((gib + 10)) ]; then
            aviso "hibernar necesita $gib GB en el disco y solo hay ${libre:-?} GB libres: no la creo"
            return 1
        fi
    fi
    if [ "$SOLO_REVISAR" -eq 0 ] && ! pedir_permiso "crear la swap en disco para hibernar"; then
        aviso "sin contraseña no se creó la swap para hibernar"
        return 1
    fi
    if [ ! -e "$SWAP_FICHERO" ]; then
        gris "  creando $SWAP_FICHERO de $gib GB ($fs)..."
        if [ "$fs" = btrfs ]; then
            if [ ! -d "$SWAP_DIR" ]; then raiz btrfs subvolume create "$SWAP_DIR"; fi
            raiz btrfs filesystem mkswapfile --size "${gib}g" "$SWAP_FICHERO"
        else
            raiz mkdir -p "$SWAP_DIR"
            raiz fallocate -l "${gib}G" "$SWAP_FICHERO"
            raiz chmod 600 "$SWAP_FICHERO"
            raiz mkswap "$SWAP_FICHERO"
        fi || { aviso "no se pudo crear $SWAP_FICHERO"; return 1; }
    fi
    if ! cmp -s "$SWAP_UNIDAD" "$SWAP_UNIDAD_PUESTA"; then
        raiz install -D -m 644 -o root -g root "$SWAP_UNIDAD" "$SWAP_UNIDAD_PUESTA"
        raiz systemctl daemon-reload
    fi
    raiz systemctl enable --now swap-swapfile.swap 2>/dev/null \
        || { aviso "systemctl no pudo encender swap-swapfile.swap: mira «systemctl status swap-swapfile.swap»"; return 1; }
    [ "$SOLO_REVISAR" -eq 1 ] && return 0
    case "$(logind_puede_hibernar)" in
        yes|challenge) hecho "  swap en disco puesta: Hibernar ya funciona (SUPER+SHIFT+P)" ;;
        "") hecho "  swap en disco puesta (no pude preguntar a logind si ya se puede hibernar)" ;;
        *) aviso "la swap está puesta pero logind sigue sin dejar hibernar (CanHibernate = $(logind_puede_hibernar))" ;;
    esac
}

hibernar_swap_quitar() {
    titulo "Quitar la swap de hibernar"
    if [ ! -f "$SWAP_UNIDAD_PUESTA" ] && [ ! -e "$SWAP_FICHERO" ]; then
        gris "  no estaba puesta"
        return 0
    fi
    if [ "$SOLO_REVISAR" -eq 0 ] && ! pedir_permiso "quitar la swap de hibernar"; then
        aviso "sin contraseña no se quitó la swap de hibernar"
        return 1
    fi
    raiz systemctl disable --now swap-swapfile.swap >/dev/null 2>&1
    raiz rm -f "$SWAP_UNIDAD_PUESTA"
    raiz systemctl daemon-reload
    raiz rm -f "$SWAP_FICHERO"
    if [ "$(findmnt -no FSTYPE /)" = btrfs ] && [ -d "$SWAP_DIR" ]; then
        raiz btrfs subvolume delete "$SWAP_DIR" >/dev/null
    else
        raiz rmdir "$SWAP_DIR" 2>/dev/null
    fi
    hecho "  quitada: Hibernar deja de estar disponible"
}

# --- 9. Celiuz Remoto --------------------------------------------------------
#
# Se deja TODO puesto (la CLI, la app de la PC, su icono y la unidad de
# systemd) pero NO se enciende: abrir un «apagar» hacia fuera es decision de
# cada uno, y se toma desde la app de la PC (remoto/DISEÑO.md). Por eso lo que
# le falte al equipo no es un aviso mientras este apagado: es opcional.

remoto() {
    titulo "9a. Celiuz Remoto (manejar el equipo desde el celular)"
    local unidades="$HOME/.config/systemd/user"
    hacer mkdir -p "$HOME/.local/bin" "$DATOS/applications" \
                   "$DATOS/icons/hicolor/scalable/apps" "$unidades"
    enlazar "$REPO/remoto/servidor/celiuz-remoto.py"          "$HOME/.local/bin/celiuz-remoto"
    enlazar "$REPO/remoto/escritorio/celiuz-remoto-config.py" "$HOME/.local/bin/celiuz-remoto-config"
    enlazar "$REPO/remoto/escritorio/celiuz-remoto.desktop"   "$DATOS/applications/celiuz-remoto.desktop"
    enlazar "$REPO/remoto/escritorio/celiuz-remoto.svg"       "$DATOS/icons/hicolor/scalable/apps/celiuz-remoto.svg"
    # La unidad se COPIA, no se enlaza: con una unidad enlazada a un fichero de
    # fuera, `systemctl --user disable` (el boton de apagar de la app) BORRA
    # el enlace, y despues ya no habia servicio que volver a encender. Medido
    # el 2026-10-20. La copia se refresca aqui cada vez que cambie en el repo.
    local nombre unidad
    for nombre in celiuz-remoto.service celiuz-remoto-anclaje.service; do
        unidad="$unidades/$nombre"
        if [ -L "$unidad" ] || ! cmp -s "$REPO/remoto/servidor/$nombre" "$unidad"; then
            hacer rm -f "$unidad"
            hacer install -m 0644 "$REPO/remoto/servidor/$nombre" "$unidad"
            hacer systemctl --user daemon-reload 2>/dev/null
            hecho "  unidad de systemd puesta al dia: $unidad"
        else
            gris "  unidad de systemd al dia: $nombre"
        fi
    done
    # El del anclaje USB SI se enciende: no escucha por la red y solo le pide
    # internet a un celular que ya se lo daba a esta PC (anclaje.py).
    if ! systemctl --user is-enabled --quiet celiuz-remoto-anclaje.service 2>/dev/null; then
        if hacer systemctl --user enable --now celiuz-remoto-anclaje.service 2>/dev/null \
           && [ "$SOLO_REVISAR" -eq 0 ]; then
            hecho "  encendido: que vuelva el internet del celular por USB al reiniciar"
        fi
    fi
    local falta_anclaje
    falta_anclaje="$(python3 -c 'import json,sys; sys.path.insert(0, sys.argv[1])
from celiuz_remoto import anclaje
print("\n".join(anclaje.revisar()["falta"]))' "$REPO/remoto/servidor" 2>/dev/null)"
    if [ -n "$falta_anclaje" ]; then
        while IFS= read -r linea; do
            aviso "internet del celular por USB tras reiniciar: $linea"
        done <<< "$falta_anclaje"
    fi

    local faltan
    faltan="$(python3 "$REPO/remoto/servidor/celiuz-remoto.py" revisar --json 2>/dev/null \
              | python3 -c 'import json,sys; print(" ".join(json.load(sys.stdin)["faltan"]))' 2>/dev/null)"
    if systemctl --user is-enabled --quiet celiuz-remoto.service 2>/dev/null; then
        if systemctl --user is-active --quiet celiuz-remoto.service; then
            verde "  encendido (se apaga desde la app Celiuz Remoto)"
        else
            aviso "Celiuz Remoto esta encendido pero no corre: journalctl --user -u celiuz-remoto"
        fi
        [ -n "$faltan" ] && aviso "a Celiuz Remoto le falta $faltan (pide tu contraseña)" \
                                 "$(en_repo ./instalar.sh --remoto-todo)"
    else
        echo "  apagado (es opcional: se enciende desde la app Celiuz Remoto)"
        [ -n "$faltan" ] && gris "    para usarlo hace falta $faltan: ./instalar.sh --remoto-todo (pide sudo)"
    fi
    local opcionales
    opcionales="$(python3 "$REPO/remoto/servidor/celiuz-remoto.py" revisar --json 2>/dev/null \
                  | python3 -c 'import json,sys; print(" ".join(json.load(sys.stdin)["opcionales_faltan"]))' 2>/dev/null)"
    [ -n "$opcionales" ] && gris "    opcional (miniaturas, ver la pantalla): $opcionales — entra en ./instalar.sh --remoto-todo"
    remoto_sistema_estado
    hacer update-desktop-database "$DATOS/applications" 2>/dev/null
    hacer gtk-update-icon-cache -f -t "$DATOS/icons/hicolor" 2>/dev/null
}

# --- 9b. Celiuz Remoto tras reiniciar (PIDE SUDO, aparte) --------------------
#
# Con la PC en la pantalla de inicio (tras un reinicio) el servicio, que es del
# usuario y nunca root, no puede dos cosas: apagarla (sin sesion, polkit pide
# contraseña) y entrar (escribir un autologin de un solo uso en
# /etc/sddm.conf.d y reiniciar SDDM). Esto deja lo minimo para las dos, y nada
# mas (remoto/DISEÑO.md, «Tras reiniciar»):
#   - la regla de polkit, con TU usuario: apagar/reiniciar/suspender, y arrancar
#     UNA unidad, celiuz-remoto-entrar@<tu usuario>.service;
#   - esa unidad y su programa, COPIADOS y de root: si la unidad apuntara al
#     repo, cualquier programa tuyo podria editar lo que ejecuta root;
#   - una linea de tmpfiles que borra el autologin al arrancar, por si un corte
#     de luz lo dejo puesto.
# Como el tema de SDDM: opcional, y lo unico (con --sddm) que pide contraseña.

RS_RAIZ="${CELIUZ_REMOTO_RAIZ_SISTEMA:-}"
RS_PROGRAMA="$RS_RAIZ/usr/local/lib/celiuz-remoto/entrar"
RS_UNIDAD="$RS_RAIZ/etc/systemd/system/celiuz-remoto-entrar@.service"
RS_TMPFILES="$RS_RAIZ/etc/tmpfiles.d/celiuz-remoto.conf"
RS_POLKIT="$RS_RAIZ/etc/polkit-1/rules.d/50-celiuz-remoto.rules"
RS_SDDM_CONF="$RS_RAIZ/etc/sddm.conf"

# El [Autologin] Session= que deja el instalador de CachyOS en /etc/sddm.conf
# pisa la sesion de entrar desde el celular (se entraba SIN uwsm). Lo decide
# remoto/sistema/sddm_conf.py; aqui solo se guarda copia y se pone con sudo.
remoto_sddm_conf() {
    local nuevo codigo
    nuevo="$(mktemp)"
    python3 "$REPO/remoto/sistema/sddm_conf.py" "$RS_SDDM_CONF" > "$nuevo"; codigo=$?
    case "$codigo" in
        0)
            echo "  $RS_SDDM_CONF: se comenta el Session= de [Autologin] (entraria sin uwsm)"
            raiz cp -n "$RS_SDDM_CONF" "$RS_SDDM_CONF.antes-celiuz-remoto"
            raiz install -m 644 -o root -g root "$nuevo" "$RS_SDDM_CONF"
            gris "    la copia de antes: $RS_SDDM_CONF.antes-celiuz-remoto" ;;
        2)  aviso "$RS_SDDM_CONF tiene un autologin tuyo en [Autologin]: no lo toco; al entrar desde el celular mandara SU Session=" ;;
    esac
    rm -f "$nuevo"
}

remoto_sistema_instalar() {
    titulo "Celiuz Remoto tras reiniciar (apagar y entrar desde la pantalla de inicio)"
    if [ "$(id -u)" -eq 0 ]; then
        # La regla lleva TU usuario: con sudo delante, $USER seria root.
        aviso "pásalo como tu usuario, sin sudo delante (ya lo pide él)"
        return
    fi
    if ! command -v sddm >/dev/null 2>&1; then
        aviso "SDDM no esta instalado: apagar sin sesion funcionara, entrar no"
    fi
    local f
    for f in entrar.py celiuz-remoto-entrar@.service celiuz-remoto.tmpfiles celiuz-remoto.rules.in; do
        if [ ! -f "$REPO/remoto/sistema/$f" ]; then
            aviso "falta remoto/sistema/$f en el repo"
            return
        fi
    done
    local regla
    regla="$(mktemp)"
    sed "s/@USUARIO@/$USER/g" "$REPO/remoto/sistema/celiuz-remoto.rules.in" > "$regla"
    raiz install -D -m 755 -o root -g root "$REPO/remoto/sistema/entrar.py" "$RS_PROGRAMA"
    raiz install -D -m 644 -o root -g root "$REPO/remoto/sistema/celiuz-remoto-entrar@.service" "$RS_UNIDAD"
    raiz install -D -m 644 -o root -g root "$REPO/remoto/sistema/celiuz-remoto.tmpfiles" "$RS_TMPFILES"
    raiz install -D -m 644 -o root -g root "$regla" "$RS_POLKIT"
    rm -f "$regla"
    raiz systemctl daemon-reload
    remoto_sddm_conf
    hecho "  puesto: polkit para $USER, la unidad celiuz-remoto-entrar@$USER y su programa"
    gris "    se quita con: ./instalar.sh --remoto-sistema-quitar"
    gris "    para que arranque sin entrar: enciende el servicio desde la ventana (linger)"
}

remoto_sistema_quitar() {
    titulo "Quitar Celiuz Remoto tras reiniciar"
    raiz rm -f "$RS_POLKIT" "$RS_UNIDAD" "$RS_TMPFILES" "$RS_PROGRAMA" \
               "$RS_RAIZ/etc/sddm.conf.d/zz-celiuz-remoto-entrar.conf"
    raiz rmdir "$(dirname "$RS_PROGRAMA")" 2>/dev/null
    raiz systemctl daemon-reload
    hecho "  quitado: sin sesion abierta ya no se puede apagar ni entrar desde el celular"
}

# En la instalacion normal: solo se dice como esta, y si la copia de root se
# quedo vieja respecto al repo (una copia que se separa no avisa sola).
remoto_sistema_estado() {
    if [ ! -f "$RS_UNIDAD" ]; then
        aviso "Celiuz Remoto aún no puede apagar ni entrar tras reiniciar (pide tu contraseña)" \
              "$(en_repo ./instalar.sh --remoto-sistema)"
        return
    fi
    if ! cmp -s "$REPO/remoto/sistema/entrar.py" "$RS_PROGRAMA" || \
       ! cmp -s "$REPO/remoto/sistema/celiuz-remoto-entrar@.service" "$RS_UNIDAD" || \
       ! cmp -s "$REPO/remoto/sistema/celiuz-remoto.tmpfiles" "$RS_TMPFILES"; then
        aviso "la parte de root de Celiuz Remoto está vieja" "$(en_repo ./instalar.sh --remoto-sistema)"
    elif python3 "$REPO/remoto/sistema/sddm_conf.py" "$RS_SDDM_CONF" >/dev/null 2>&1; then
        aviso "$RS_SDDM_CONF fija la sesion sin uwsm para el autologin" "$(en_repo ./instalar.sh --remoto-sistema)"
    else
        gris "    tras reiniciar: apagar y entrar desde SDDM, puesto"
    fi
}

# --- 9c. Celiuz Remoto, todo de una vez (PIDE SUDO, aparte) -----------------
#
# Al clonar el repo en un equipo nuevo, ir de paquete en paquete según lo pide
# cada pantalla es justo lo que se quiere evitar. Esto deja lo que hace falta
# para usarlo y para compilar la app del celular en una sola pasada:
#   1. los paquetes (la lista es de `celiuz-remoto.py paquetes`, no de aqui:
#      una copia de la lista se separaria sola);
#   2. tailscaled encendido y con el equipo, y la sesion de Tailscale iniciada
#      si aun no lo esta (sale un enlace para abrir en el navegador);
#   3. lo de tras reiniciar (remoto_sistema_instalar).
# NO enciende el servicio: eso se decide en la ventana (remoto/DISEÑO.md).
# El SDK de Android tampoco: no esta en los repos (Android Studio).

remoto_todo() {
    titulo "Celiuz Remoto: todo lo que necesita, de una vez"
    if [ "$(id -u)" -eq 0 ]; then
        aviso "pásalo como tu usuario, sin sudo delante (ya lo pide él)"
        return
    fi
    local paquetes
    paquetes="$(python3 "$REPO/remoto/servidor/celiuz-remoto.py" paquetes)" || {
        aviso "no pude leer la lista de paquetes de celiuz-remoto.py"
        return
    }
    # Lo de tu usuario primero (la app, su icono, la unidad): «todo» es todo.
    anunciada celiuz-remoto || { remoto; anunciar celiuz-remoto "$REPO/remoto"; }
    echo "  paquetes: $paquetes"
    # Sin terminal (desde el catalogo) pacman no tiene a quien preguntar «¿Seguir?»,
    # lee un fin de fichero y lo toma por un NO. El si ya se dio en la ventana.
    local sin_preguntar=()
    [ -t 0 ] || sin_preguntar=(--noconfirm)
    # shellcheck disable=SC2086  # la lista va partida a proposito
    raiz pacman -S --needed $paquetes "${sin_preguntar[@]}" || { aviso "pacman no pudo instalar los paquetes"; return; }

    raiz systemctl enable --now tailscaled || aviso "no pude encender tailscaled"
    if [ "$SOLO_REVISAR" -eq 0 ] && ! tailscale ip -4 >/dev/null 2>&1; then
        echo "  Tailscale sin sesion: abre el enlace que sale y entra con TU cuenta"
        echo "  (la misma que pondras en el celular)"
        raiz tailscale up || aviso "Tailscale sigue sin sesion" "sudo tailscale up"
    fi
    tailscale ip -4 >/dev/null 2>&1 && hecho "  Tailscale conectado: $(tailscale ip -4 | head -1)"

    remoto_sistema_instalar

    titulo "Lo que queda (no pide sudo)"
    if [ -d "${ANDROID_HOME:-$HOME/Android/Sdk}/platforms" ]; then
        echo "  1. compila la app del celular:  remoto/app/compilar.sh"
    else
        echo "  1. instala el SDK de Android (Android Studio) y compila: remoto/app/compilar.sh"
    fi
    echo "  2. abre «Celiuz Remoto», enciende el servicio y conecta el celular por cable"
}

# --- 9d. Wifi y Bluetooth sin cortes (PIDE SUDO, aparte) --------------------
#
# Dos arreglos de ahorro de energia que no son de este repo sino del HARDWARE,
# y por eso viven en /etc y se COPIAN (los de sistema/radio/):
#   - wifi Realtek de controlador rtw88 (RTL8821CE y familia): se atascaba al
#     salir del ahorro de energia, con cortes de segundos (2026-10-21);
#   - Bluetooth USB: con la suspension automatica, unos auriculares se cortaban
#     a ratos (2026-10-22). En esa laptop el Bluetooth es el mismo chip.
# Solo se instala lo que el equipo tiene: el ahorro del wifi apagado no le
# hace falta a una tarjeta que no se atasca, y en un portatil gasta bateria.
# Lo que se mira (en caliente, cada vez):
#   rtw88 → algun dispositivo PCI con un controlador rtw88_*
#   btusb → alguna interfaz USB atada al controlador btusb
# Un equipo sin nada de eso: no se instala nada y no se avisa.
RADIO_RAIZ="${CELIUZ_RADIO_RAIZ:-}"            # para las pruebas: /etc de mentira
RADIO_SYS="${CELIUZ_RADIO_SYS:-/sys}"          # y un /sys de mentira
RADIO_DIR="$REPO/sistema/radio"
# fichero del repo → donde va
radio_destinos() {
    local que="$1"
    case "$que" in
        rtw88) printf '%s\n' \
            "rtw88-sin-ahorro.conf $RADIO_RAIZ/etc/modprobe.d/rtw88-sin-ahorro.conf" \
            "wifi-sin-ahorro.conf $RADIO_RAIZ/etc/NetworkManager/conf.d/wifi-sin-ahorro.conf" ;;
        btusb) printf '%s\n' \
            "btusb-sin-ahorro.conf $RADIO_RAIZ/etc/modprobe.d/btusb-sin-ahorro.conf" ;;
    esac
}

# radio_necesita → «rtw88», «btusb», las dos (una por linea) o nada.
radio_necesita() {
    local d
    for d in "$RADIO_SYS"/bus/pci/drivers/rtw88_*/; do
        compgen -G "${d}0000:*" >/dev/null && { echo rtw88; break; }
    done
    compgen -G "$RADIO_SYS/bus/usb/drivers/btusb/*:*" >/dev/null && echo btusb
    return 0
}

radio_instalar() {
    titulo "Wifi y Bluetooth sin cortes"
    local que lineas origen destino alguno=0
    for que in $(radio_necesita); do
        alguno=1
        while read -r origen destino; do
            raiz install -D -m 644 -o root -g root "$RADIO_DIR/$origen" "$destino"
            hecho "  puesto: $destino"
        done < <(radio_destinos "$que")
        case "$que" in
            rtw88)
                # El ahorro de NetworkManager vale desde la siguiente conexion;
                # el del controlador, al reiniciar (no se recarga el modulo: te
                # quedarias sin red a media instalacion).
                raiz nmcli general reload conf 2>/dev/null
                gris "    wifi: el del controlador hace efecto al reiniciar" ;;
            btusb)
                # El modulo ya cargado lo lee al reiniciar; mientras, se despierta
                # a mano cada adaptador (lo que la opcion hara sola despues).
                local intf disp
                for intf in "$RADIO_SYS"/bus/usb/drivers/btusb/*:*; do
                    disp="$(dirname "$(readlink -f "$intf")")"
                    [ -e "$disp/power/control" ] && raiz tee "$disp/power/control" >/dev/null <<< on
                done
                gris "    Bluetooth: despierto ya, y asi seguira al reiniciar" ;;
        esac
    done
    if [ "$alguno" -eq 1 ]; then
        anunciar radio "$RADIO_DIR"
    else
        gris "  este equipo no tiene ni wifi rtw88 ni Bluetooth USB: nada que poner"
    fi
    gris "    se quita con: ./instalar.sh --radio-quitar"
}

radio_quitar() {
    titulo "Quitar los arreglos del wifi y el Bluetooth"
    local que origen destino
    for que in rtw88 btusb; do
        while read -r origen destino; do
            [ -e "$destino" ] && raiz rm -f "$destino" && hecho "  quitado: $destino"
        done < <(radio_destinos "$que")
    done
    desanunciar radio
    gris "    vuelve el ahorro de energia al reiniciar"
}

# En la instalacion normal: solo se dice como esta. Un fichero de /etc que no
# es igual al del repo cuenta como no puesto (una copia que se separa no avisa).
radio_estado() {
    titulo "9b. Wifi y Bluetooth"
    local que origen destino falta
    local hay
    hay="$(radio_necesita)"
    if [ -z "$hay" ]; then
        gris "  ni wifi rtw88 ni Bluetooth USB: nada que arreglar"
        return
    fi
    for que in $hay; do
        falta=0
        while read -r origen destino; do
            cmp -s "$RADIO_DIR/$origen" "$destino" || falta=1
        done < <(radio_destinos "$que")
        case "$que" in
            rtw88) [ "$falta" -eq 0 ] && gris "  wifi rtw88: sin ahorro de energia, puesto" \
                   || aviso "el wifi (rtw88) se corta con el ahorro de energia (pide tu contraseña)" "$(en_repo ./instalar.sh --radio)" ;;
            btusb) [ "$falta" -eq 0 ] && gris "  Bluetooth USB: sin suspension automatica, puesto" \
                   || aviso "el Bluetooth corta los auriculares con la suspension automatica (pide tu contraseña)" "$(en_repo ./instalar.sh --radio)" ;;
        esac
    done
}

# --- 9e. Las apps del catalogo ------------------------------------------------
#
# Celiuz Remoto y la radio ya no se instalan con todo lo demas: se ELIGEN en el
# catalogo (hypr/scripts/catalogo-apps.py, CATALOGO.md), igual que las apps de
# fuera. Quien instala los dotfiles se lleva la base; lo opcional, solo si lo
# quiere. Lo elegido lo marca un ANUNCIO: el enlace apps.d/<id> -> la carpeta
# de la app (lib/fichas.py), el mismo que deja una app de fuera al instalarse.
#
# Estas funciones viven dentro del tramo que carga tests/unidad/radio.sh, y por
# eso no usan `hacer` ni dan $DATOS por definida.

apps_d() { echo "${DATOS:-${XDG_DATA_HOME:-$HOME/.local/share}}/celiuz/apps.d"; }

# anunciada ID → 0 si esta elegida (el enlace existe y lleva a su ficha)
anunciada() { [ -L "$(apps_d)/$1" ] && [ -f "$(apps_d)/$1/celiuz-app.json" ]; }

anunciar() {
    local id="$1" raiz="$2" d
    d="$(apps_d)"
    [ "$(readlink -f "$d/$id" 2>/dev/null)" = "$(readlink -f "$raiz")" ] && return 0
    if [ "${SOLO_REVISAR:-0}" -eq 1 ]; then
        gris "  (haria) marcar $id como elegida en el catalogo"
        return 0
    fi
    mkdir -p "$d" && ln -sfn "$raiz" "$d/$id"
}

desanunciar() {
    local d
    d="$(apps_d)"
    [ -L "$d/$1" ] || return 0
    if [ "${SOLO_REVISAR:-0}" -eq 1 ]; then
        gris "  (haria) quitar $1 de las elegidas"
        return 0
    fi
    rm -f "$d/$1"
}

# Un equipo que YA tenia Celiuz Remoto o la radio de antes del catalogo (todo
# se instalaba siempre) no los pierde al actualizar: quedan como elegidos, y
# se quitan desde el catalogo si no se usan.
remoto_de_antes() {
    [ "$(readlink -f "$HOME/.local/bin/celiuz-remoto" 2>/dev/null)" = \
      "$(readlink -f "$REPO/remoto/servidor/celiuz-remoto.py")" ] || [ -f "$RS_UNIDAD" ]
}

radio_de_antes() {
    local que origen destino
    for que in rtw88 btusb; do
        while read -r origen destino; do
            [ -e "$destino" ] && return 0
        done < <(radio_destinos "$que")
    done
    return 1
}

# --remoto-revisar: 0 si Celiuz Remoto esta listo para usarse; si no, dice que
# falta, una cosa por linea (lo enseña el catalogo).
remoto_revisar() {
    local mal=0 nombre faltan
    anunciada celiuz-remoto || { echo "no esta elegido en el catalogo"; mal=1; }
    [ "$(readlink -f "$HOME/.local/bin/celiuz-remoto" 2>/dev/null)" = \
      "$(readlink -f "$REPO/remoto/servidor/celiuz-remoto.py")" ] \
        || { echo "falta la orden celiuz-remoto"; mal=1; }
    for nombre in celiuz-remoto.service celiuz-remoto-anclaje.service; do
        cmp -s "$REPO/remoto/servidor/$nombre" "$HOME/.config/systemd/user/$nombre" \
            || { echo "la unidad $nombre falta o esta vieja"; mal=1; }
    done
    faltan="$(python3 "$REPO/remoto/servidor/celiuz-remoto.py" revisar --json 2>/dev/null \
              | python3 -c 'import json,sys; print(" ".join(json.load(sys.stdin)["faltan"]))' 2>/dev/null)"
    [ -n "$faltan" ] && { echo "faltan paquetes: $faltan (con contraseña)"; mal=1; }
    if [ ! -f "$RS_UNIDAD" ]; then
        echo "falta lo de apagar y entrar tras reiniciar (con contraseña)"; mal=1
    elif ! cmp -s "$REPO/remoto/sistema/entrar.py" "$RS_PROGRAMA" || \
         ! cmp -s "$REPO/remoto/sistema/celiuz-remoto-entrar@.service" "$RS_UNIDAD"; then
        echo "lo de tras reiniciar esta viejo (con contraseña)"; mal=1
    fi
    return "$mal"
}

remoto_quitar() {
    titulo "Quitar Celiuz Remoto"
    local unidades="$HOME/.config/systemd/user" nombre f
    for nombre in celiuz-remoto.service celiuz-remoto-anclaje.service; do
        if [ -e "$unidades/$nombre" ]; then
            hacer systemctl --user disable --now "$nombre" 2>/dev/null
            hacer rm -f "$unidades/$nombre"
            hecho "  apagada y quitada: $nombre"
        fi
    done
    hacer systemctl --user daemon-reload 2>/dev/null
    # Solo lo que es un enlace a ESTE repo: un fichero tuyo con el mismo nombre
    # no se toca.
    for f in "$HOME/.local/bin/celiuz-remoto" "$HOME/.local/bin/celiuz-remoto-config" \
             "$DATOS/applications/celiuz-remoto.desktop" \
             "$DATOS/icons/hicolor/scalable/apps/celiuz-remoto.svg"; do
        if [ -L "$f" ] && case "$(readlink -f "$f")" in "$REPO"/*) true ;; *) false ;; esac; then
            hacer rm -f "$f"
        fi
    done
    desanunciar celiuz-remoto
    hacer update-desktop-database "$DATOS/applications" 2>/dev/null
    hecho "  quitado: la app, su icono y sus servicios"
    gris "    tus ajustes y celulares emparejados se quedan (~/.config/celiuz/remoto*)"
    [ -f "$RS_UNIDAD" ] && gris "    lo del sistema sigue puesto: ./instalar.sh --remoto-sistema-quitar (pide sudo)"
    return 0
}

# --radio-revisar: 0 si no hay nada que arreglar o ya esta todo puesto.
radio_revisar() {
    local que origen destino mal=0
    for que in $(radio_necesita); do
        while read -r origen destino; do
            cmp -s "$RADIO_DIR/$origen" "$destino" || { echo "falta $destino (con contraseña)"; mal=1; }
        done < <(radio_destinos "$que")
    done
    return "$mal"
}

# --radio-aplica: 0 si este equipo tiene algo que arreglar, y dice que.
radio_aplica() {
    local hay
    hay="$(radio_necesita)"
    if [ -z "$hay" ]; then
        echo "este equipo no tiene ni wifi rtw88 ni Bluetooth USB: no le hace falta"
        return 1
    fi
    echo "este equipo tiene $(sed 's/rtw88/wifi rtw88/; s/btusb/Bluetooth USB/' <<< "$hay" | paste -sd'|' | sed 's/|/ y /')"
    return 0
}

# La instalacion normal: el catalogo y el estado de lo elegido.
apps_opcionales() {
    titulo "9. Apps opcionales (el catalogo)"
    hacer mkdir -p "$HOME/.local/bin" "$DATOS/applications" "$DATOS/icons/hicolor/scalable/apps"
    enlazar "$REPO/hypr/scripts/catalogo-apps.py" "$HOME/.local/bin/celiuz-catalogo"
    enlazar "$REPO/apps/celiuz-catalogo.desktop"  "$DATOS/applications/celiuz-catalogo.desktop"
    enlazar "$REPO/apps/celiuz-catalogo.svg"      "$DATOS/icons/hicolor/scalable/apps/celiuz-catalogo.svg"
    echo "  lo opcional se elige en el catalogo: celiuz-catalogo, o «Catálogo Celiuz» en el lanzador"

    if ! anunciada celiuz-remoto && remoto_de_antes; then
        anunciar celiuz-remoto "$REPO/remoto"
        gris "  Celiuz Remoto ya estaba instalado: queda elegido (se quita desde el catalogo)"
    fi
    if anunciada celiuz-remoto || { [ "$SOLO_REVISAR" -eq 1 ] && remoto_de_antes; }; then
        remoto
    else
        gris "  Celiuz Remoto: no elegido"
    fi

    if ! anunciada radio && radio_de_antes; then
        anunciar radio "$RADIO_DIR"
        gris "  el arreglo del wifi y el Bluetooth ya estaba puesto: queda elegido"
    fi
    if anunciada radio || { [ "$SOLO_REVISAR" -eq 1 ] && radio_de_antes; }; then
        radio_estado
    else
        local motivo
        if motivo="$(radio_aplica)"; then
            gris "  ${motivo#este equipo tiene }: si se corta, «Wifi y Bluetooth sin cortes» en el catalogo"
        fi
    fi

    local id raiz
    while IFS=$'\t' read -r id raiz; do
        [ -n "$id" ] || continue
        case "$id" in celiuz-remoto|radio) continue ;; esac
        gris "  $id: instalada en $raiz (se revisa y se actualiza desde el catalogo)"
    done < <(python3 "$REPO/hypr/scripts/lib/fichas.py" instaladas 2>/dev/null)
    # Las de fuera a medias, con la orden que las completa (Remoto y la radio
    # ya lo dicen arriba, en sus secciones).
    local nombre faltas orden
    while IFS=$'\t' read -r id nombre faltas orden; do
        [ -n "$id" ] && aviso "a $nombre le falta: $faltas" "$orden"
    done < <(python3 "$REPO/hypr/scripts/lib/apps_catalogo.py" pendientes --fuera 2>/dev/null)

    hacer update-desktop-database "$DATOS/applications" 2>/dev/null
    hacer gtk-update-icon-cache -f -t "$DATOS/icons/hicolor" 2>/dev/null
}

# --- Adelante ----------------------------------------------------------------

if [ "$SOLO_REVISAR" -eq 1 ]; then
    printf '\033[1mREVISION — no se va a tocar nada\033[0m\n'
fi

# Las ordenes del catalogo que contestan con su codigo de salida: sin resumen
# ni «cierra la sesion» detras.
if [ "$REVISAR_APP" = remoto ]; then
    remoto_revisar; exit $?
elif [ "$REVISAR_APP" = radio ]; then
    radio_revisar; exit $?
elif [ "$APLICA_RADIO" -eq 1 ]; then
    radio_aplica; exit $?
elif [ "$ELEGIR_RADIO" -eq 1 ]; then
    if radio_aplica >/dev/null; then
        anunciar radio "$RADIO_DIR"; echo "elegido: falta ponerlo en el sistema (./instalar.sh --radio)"
        exit 0
    fi
    radio_aplica; exit 1
elif [ "$DEJAR_RADIO" -eq 1 ]; then
    desanunciar radio; exit 0
fi

if [ "$SOLO_REMOTO" -eq 1 ]; then
    remoto
    anunciar celiuz-remoto "$REPO/remoto"
elif [ "$QUITAR_REMOTO" -eq 1 ]; then
    remoto_quitar
elif [ "$SOLO_RADIO" -eq 1 ]; then
    radio_instalar
elif [ "$QUITAR_RADIO" -eq 1 ]; then
    radio_quitar
elif [ "$SOLO_HIBERNAR" -eq 1 ]; then
    hibernar_swap_instalar
elif [ "$QUITAR_HIBERNAR" -eq 1 ]; then
    hibernar_swap_quitar
elif [ "$SOLO_REMOTO_TODO" -eq 1 ]; then
    remoto_todo
elif [ "$QUITAR_REMOTO_SISTEMA" -eq 1 ]; then
    remoto_sistema_quitar
elif [ "$SOLO_REMOTO_SISTEMA" -eq 1 ]; then
    remoto_sistema_instalar
elif [ "$QUITAR_SDDM" -eq 1 ]; then
    sddm_quitar
elif [ "$SOLO_SDDM" -eq 1 ]; then
    if [ "$SOLO_REVISAR" -eq 1 ] || pedir_permiso "la pantalla de inicio de sesion"; then
        sddm_instalar
    else
        sddm_titulo
        aviso "sin contraseña no se instalo la pantalla de inicio de sesion"
    fi
elif [ "$SOLO_DOCK" -eq 1 ]; then
    dock
else
    comprobar_dependencias
    desplegar
    saludo_fish
    kitty_iconos
    transparencia
    celiuzpaper
    dock
    maquina_local
    fondo
    pantalla
    sddm_paso
    usb_paso
    hibernar_paso
    hibernar_swap_estado
    apps_opcionales
    recargar_sesion
fi

titulo "Resumen"
if [ ${#AVISOS[@]} -eq 0 ]; then
    verde "  sin pendientes"
else
    for a in "${AVISOS[@]}"; do rojo "  ! $a"; done
fi
# Lo que hay que ejecutar, aparte y bien a la vista: cada orden una vez, con lo
# que arregla debajo.
if [ ${#ORDENES[@]} -gt 0 ]; then
    echo
    printf '\033[1;30;43m  FALTA EJECUTAR — copia cada orden tal cual en una terminal  \033[0m\n'
    declare -A vista=()
    for o in "${ORDENES[@]}"; do
        orden="${o%%$'\t'*}"
        [ -n "${vista[$orden]:-}" ] && continue
        vista[$orden]=1
        echo
        amarillo "  $orden"
        for p in "${ORDENES[@]}"; do
            [ "${p%%$'\t'*}" = "$orden" ] && gris "      ↳ ${p#*$'\t'}"
        done
    done
fi
echo
echo "Cierra la sesion y vuelve a entrar para que Hyprland lea todo esto."
gris "(recargar con SUPER+SHIFT+R no basta la primera vez: los exec-once solo"
gris " corren al arrancar la sesion)"

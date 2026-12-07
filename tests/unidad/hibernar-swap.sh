#!/usr/bin/env bash
# tests/unidad/hibernar-swap.sh — `./instalar.sh --hibernar` pone swap en disco
# SOLO si el equipo no tiene ninguna.
#
# QUE VIGILA, Y POR QUE
# ---------------------
# La laptop no hibernaba: su unica swap era zram, que vive en la RAM y se borra
# al apagar (2026-12-07). `--hibernar` le crea /swap/swapfile. Lo que no puede
# pasar es que lo haga en la PC, que hiberna bien con su propia swap en disco:
# ahi el paso tiene que decir «no se toca» y no hacer nada como root.
#
# Todo va con --revisar (no pide contraseña ni toca nada: `raiz` solo cuenta lo
# que haria) y con un /proc/swaps de mentira (PROC_SWAPS). La unidad «puesta»
# apunta a un temporal (CELIUZ_SWAP_UNIDAD) para no depender de si ESTA maquina
# ya la tiene.

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$DIR/../lib/comun.sh"

preparar_entorno

SOLO_ZRAM="$TMP/swaps-zram"
cat > "$SOLO_ZRAM" <<'EOF'
Filename				Type		Size		Used		Priority
/dev/zram0                              partition	7896060		3247104		100
EOF

CON_DISCO="$TMP/swaps-disco"
cat > "$CON_DISCO" <<'EOF'
Filename				Type		Size		Used		Priority
/dev/zram0                              partition	32499708	0		100
/swap/swapfile                          file		33554428	0		-2
EOF

export CELIUZ_SWAP_UNIDAD="$TMP/no-puesta.swap"
# El codigo de salida se guarda en la MISMA linea, y del instalador, no de un sed.
correr() {
    salida="$(PROC_SWAPS="$1" "$REPO/instalar.sh" --revisar "${@:2}" 2>&1)"; codigo=$?
    salida="$(printf '%s' "$salida" | sed 's/\x1b\[[0-9;]*m//g')"
}

titulo "1. Solo zram (la laptop): --hibernar pone la unidad de swap"
correr "$SOLO_ZRAM" --hibernar
afirmar_igual "0" "$codigo" "termina bien"
afirmar "pone la unidad swap-swapfile.swap" grep -q "(haria, como root) install .*swap-swapfile.swap" <<< "$salida"
afirmar "y la enciende" grep -q "(haria, como root) systemctl enable --now swap-swapfile.swap" <<< "$salida"
afirmar "no dice que no se toca" bash -c '! grep -q "no se toca" <<< "$1"' _ "$salida"

titulo "2. Ya hay swap en disco (la PC): no hace nada como root"
correr "$CON_DISCO" --hibernar
afirmar_igual "0" "$codigo" "termina bien"
afirmar "dice que no se toca" grep -q "no se toca" <<< "$salida"
afirmar "ni una orden como root" bash -c '! grep -q "como root" <<< "$1"' _ "$salida"

titulo "3. La unidad del repo apunta al fichero que crea el paso"
# El nombre de una unidad .swap TIENE que ser el de su ruta: si no casan,
# systemd la rechaza.
afirmar "What=/swap/swapfile" grep -qx "What=/swap/swapfile" "$REPO/sistema/hibernar/swap-swapfile.swap"
if command -v systemd-escape >/dev/null 2>&1; then
    afirmar_igual "swap-swapfile.swap" "$(systemd-escape -p --suffix=swap /swap/swapfile)" "el nombre sale de la ruta"
fi
afirmar "y por debajo de zram (100)" grep -qx "Priority=10" "$REPO/sistema/hibernar/swap-swapfile.swap"

afirmar_intacta_la_casa_real
resumen

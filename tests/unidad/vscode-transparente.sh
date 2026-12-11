#!/usr/bin/env bash
# tests/unidad/vscode-transparente.sh — VS Code con el fondo translucido
# (scripts/vscode-transparente.py, 2026-12-11).
#
# POR QUE EXISTE ESTA PRUEBA
# --------------------------
# El script toca dos cosas que no son del repo: un fichero del PROGRAMA
# (el mainImpl.js de VS Code) y el settings.json del USUARIO. Los fallos que
# importan, todos callados:
#
#   1. Parchear a ciegas una version que crea la ventana de otra forma: VS
#      Code dejaria de arrancar. Si no casa exactamente una vez, no se toca.
#   2. Ensuciar en cada pasada: el enganche dos veces, o la copia del
#      original pisada por una ya parcheada (y `quitar` ya no devolveria nada).
#   3. Pisar los colores que puso el usuario, o borrarlos al quitar.
#   4. Reescribir un settings.json con comentarios: se perderian.
#   5. Una copia de la paleta (ver transparencia.sh): paleta VERDE.
# Aqui VS Code es una carpeta de mentira con el trozo de codigo que se busca.

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$DIR/../lib/comun.sh"

preparar_entorno
SCRIPT="$REPO/hypr/scripts/vscode-transparente.py"

CODE="$TMP/VSCode-linux-x64"
OUT="$CODE/resources/app/out"
mkdir -p "$OUT"
printf '{"nameShort": "Code", "nameLong": "Visual Studio Code"}\n' > "$CODE/resources/app/product.json"
cat > "$OUT/mainImpl.js" <<'EOF'
import Tw from"electron";function Ql(i,n){let r=i.get(Gi),c={backgroundColor:r.getBackgroundColor(),minWidth:400,title:"x"};return new Tw.BrowserWindow(c)}
class K{updateBackgroundColor(e,t){for(let r of Ji())if(r.id===e){r.setBackgroundColor(t.colorInfo.background);break}}}
//# sourceMappingURL=https://main.vscode-cdn.net/sourcemaps/x/core/mainImpl.js.map
EOF
cp "$OUT/mainImpl.js" "$TMP/original.js"

cat > "$TMP/colores.conf" <<'EOF'
$negro          = rgba(000000ff)
$abismo         = rgba(001100ff)
$apagado        = rgba(003300ff)
$violeta        = rgba(00aa00ff)
$amatista       = rgba(00cc00ff)
$tenue          = rgba(668866ff)
EOF
AJUSTES="$XDG_CONFIG_HOME/Code/User/settings.json"
ELEGIDO="$XDG_CONFIG_HOME/celiuz/vscode-transparente.json"
mkdir -p "$(dirname "$AJUSTES")"
printf '{"files.autoSave": "afterDelay", "workbench.colorCustomizations": {"editor.background": "#123456"}}\n' > "$AJUSTES"

corre() { "$SCRIPT" "$@" --code "$CODE" --paleta "$TMP/colores.conf"; }
estado() { "$SCRIPT" estado --code "$CODE" >/dev/null 2>&1; echo $?; }
clave() { python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["workbench.colorCustomizations"].get(sys.argv[2]))' "$AJUSTES" "$1"; }

titulo "1. Sin elegir"
afirmar_igual "2" "$(estado)" "estado: 2 (opaco, sin elegir)"
afirmar_igual "3" "$("$SCRIPT" estado --code "$TMP/no-existe" >/dev/null 2>&1; echo $?)" "sin VS Code: 3"

titulo "2. Aplicar"
corre aplicar >/dev/null 2>"$TMP/err"; codigo=$?
afirmar "sale con 0" test "$codigo" -eq 0
afirmar "sin nada en stderr" test ! -s "$TMP/err"
afirmar_igual "1" "$(grep -o 'transparent:!0,backgroundColor:"#00000000"' "$OUT/mainImpl.js" | wc -l)" "la ventana se crea transparente"
afirmar "y el cambio de tema ya no le pone fondo" grep -qF 'r.setBackgroundColor("#00000000")' "$OUT/mainImpl.js"
afirmar "el enganche del CSS, al final" grep -qF 'insertCSS' "$OUT/mainImpl.js"
afirmar "el CSS sale de la paleta (el tinte, de \$abismo verde)" grep -qF 'rgba(0, 17, 0, 0.40)' "$OUT/mainImpl.js"
afirmar "el original, guardado" cmp -s "$OUT/mainImpl.js.antes-celiuz" "$TMP/original.js"
if command -v node >/dev/null 2>&1; then
    cp "$OUT/mainImpl.js" "$TMP/parcheado.mjs"
    afirmar "el parcheado sigue siendo JavaScript valido" node --check "$TMP/parcheado.mjs"
fi
afirmar_igual "#123456" "$(clave editor.background)" "el color que puso el usuario no se pisa"
afirmar_igual "#00000000" "$(clave sideBar.background)" "los demas fondos, transparentes"
afirmar_igual "#00aa0033" "$(clave tab.activeBackground)" "la pestaña abierta, de \$violeta (verde)"
afirmar_igual "afterDelay" "$(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["files.autoSave"])' "$AJUSTES")" "y el resto de sus ajustes sigue"
afirmar_no_contiene "$AJUSTES" "b16cff|6a00f4|0d0418" "ni un violeta del autor con la paleta verde"
# Los «plomitos» (2026-12-11): cada color puesto sale de la paleta o es
# transparente. Un gris o un azul de fabrica copiado aqui se veria igual de mal.
ajenos="$(python3 - "$AJUSTES" <<'PY'
import json, sys
paleta = {"000000", "001100", "003300", "00aa00", "00cc00", "668866"}
cc = json.load(open(sys.argv[1]))["workbench.colorCustomizations"]
print(" ".join(sorted("%s=%s" % (k, v) for k, v in cc.items()
                      if k != "editor.background" and v != "#00000000" and v[1:7] not in paleta)))
PY
)"
afirmar_igual "" "$ajenos" "cada color, de la paleta (ni grises ni azules de fabrica)"
afirmar_igual "#003300eb" "$(clave terminalStickyScroll.background)" "lo que va ENCIMA del texto (la linea fija de la terminal), casi opaco y de \$apagado (con \$abismo salia negro)"
afirmar_igual "#00aa002e" "$(clave list.hoverBackground)" "el raton encima de un fichero, en violeta (verde) flojo"
afirmar_no_contiene "$OUT/mainImpl.js" "b16cff|6a00f4|0d0418|13, 4, 24" "tampoco en el CSS"
afirmar_igual "0" "$(estado)" "estado: 0"

titulo "3. Aplicar otra vez no ensucia"
corre aplicar >/dev/null 2>&1
afirmar_igual "1" "$(grep -c 'insertCSS' "$OUT/mainImpl.js")" "el enganche, una sola vez"
afirmar "la copia sigue siendo la original" cmp -s "$OUT/mainImpl.js.antes-celiuz" "$TMP/original.js"

titulo "3a. Otra paleta: el CSS se rehace desde el original"
sed -i 's/001100/002200/' "$TMP/colores.conf"
corre aplicar >/dev/null 2>&1
afirmar "con el tinte nuevo" grep -qF 'rgba(0, 34, 0, 0.40)' "$OUT/mainImpl.js"
afirmar_no_contiene "$OUT/mainImpl.js" "rgba\\(0, 17, 0, 0.40\\)" "sin el viejo"
afirmar_igual "1" "$(grep -c 'insertCSS' "$OUT/mainImpl.js")" "y un solo enganche"
afirmar "la copia sigue siendo la original" cmp -s "$OUT/mainImpl.js.antes-celiuz" "$TMP/original.js"
sed -i 's/002200/001100/' "$TMP/colores.conf"
corre aplicar >/dev/null 2>&1

titulo "3b. Una clave nuestra que ya no se pone, se quita (si sigue siendo nuestra)"
python3 - "$AJUSTES" "$ELEGIDO" <<'PY'
import json, sys
for ruta in sys.argv[1:]:
    d = json.load(open(ruta))
    cc = d["workbench.colorCustomizations"] if "workbench.colorCustomizations" in d else d["claves"]
    cc["clave.vieja"] = "#00aa0011"
    json.dump(d, open(ruta, "w"))
PY
corre aplicar >/dev/null 2>&1
afirmar_igual "None" "$(clave clave.vieja)" "la vieja, fuera"

titulo "4. Una actualizacion de VS Code se lleva el parche"
cp "$TMP/original.js" "$OUT/mainImpl.js"
afirmar_igual "1" "$(estado)" "estado: 1 (elegido, pero falta)"
corre aplicar >/dev/null 2>&1
afirmar_igual "0" "$(estado)" "aplicar lo vuelve a poner"

titulo "5. Quitar"
corre quitar >/dev/null 2>"$TMP/err"; codigo=$?
afirmar "sale con 0" test "$codigo" -eq 0
afirmar "vuelve el original" cmp -s "$OUT/mainImpl.js" "$TMP/original.js"
afirmar "sin la copia" test ! -e "$OUT/mainImpl.js.antes-celiuz"
afirmar_igual "#123456" "$(clave editor.background)" "el color del usuario se queda"
afirmar_igual "None" "$(clave sideBar.background)" "los nuestros se van"
afirmar "y lo elegido tambien" test ! -e "$ELEGIDO"
afirmar_igual "2" "$(estado)" "estado: 2"

titulo "6. Una version que crea la ventana de otra forma no se toca"
printf 'import e from"electron";new e.BrowserWindow({show:!1})\n' > "$OUT/mainImpl.js"
cp "$OUT/mainImpl.js" "$TMP/otra.js"
corre aplicar >/dev/null 2>"$TMP/err"; codigo=$?
afirmar "sale con error" test "$codigo" -ne 0
afirmar "diciendo por que" grep -q "otra forma" "$TMP/err"
afirmar "sin tocar el fichero" cmp -s "$OUT/mainImpl.js" "$TMP/otra.js"
cp "$TMP/original.js" "$OUT/mainImpl.js"

titulo "7. Un settings.json con comentarios no se reescribe"
printf '{\n    // mi comentario\n    "files.autoSave": "off"\n}\n' > "$AJUSTES"
cp "$AJUSTES" "$TMP/ajustes.antes"
corre aplicar >/dev/null 2>"$TMP/err"; codigo=$?
afirmar "sale con error" test "$codigo" -ne 0
afirmar "el settings.json, intacto" cmp -s "$AJUSTES" "$TMP/ajustes.antes"
afirmar "y VS Code sin parchear" cmp -s "$OUT/mainImpl.js" "$TMP/original.js"
afirmar_contiene "$TMP/err" "workbench.colorCustomizations" "dice que poner a mano"

afirmar_intacta_la_casa_real
resumen

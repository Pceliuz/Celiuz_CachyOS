#!/usr/bin/env python3
"""
~/dotfiles/hypr/scripts/vscode-transparente.py — VS Code con el FONDO
translucido, para que se vea el wallpaper detras (2026-12-11), como kitty y
Dolphin. Solo el fondo: el texto, los menus y los desplegables quedan solidos.

    vscode-transparente.py aplicar      parchea VS Code y pone los colores
    vscode-transparente.py quitar       lo deja como estaba
    vscode-transparente.py estado       0 puesto · 1 elegido pero falta (se
                                        actualizo VS Code) · 2 sin elegir ·
                                        3 no hay VS Code o no se puede
    ... --code DIR --paleta FICHERO     otra carpeta y otra paleta (las pruebas)

Hace falta CERRAR VS Code entero y volver a abrirlo: lo que se parchea es el
proceso principal, que solo se lee al arrancar.

POR QUE UN PARCHE Y NO UNA OPCION
---------------------------------
VS Code es Electron, y una ventana de Electron solo es transparente si se crea
con `transparent: true`; eso no lo expone ningun ajuste ni ninguna opcion de
la linea de ordenes (Brave y Steam se dieron por perdidos por lo mismo). Las
extensiones que lo hacen (GlassIt, Vibrancy) son de Windows/macOS o de X11.
Lo que queda es cambiar UNA linea del proceso principal
(resources/app/out/mainImpl.js; main.js en las versiones viejas):

  1. al crear la ventana: `transparent: true` y fondo #00000000;
  2. al cambiar de tema VS Code le vuelve a poner el fondo a la ventana: ese
     tambien a #00000000, o se volveria opaca al primer cambio de tema;
  3. al final, un enganche que mete el CSS de abajo en cada ventana
     (`insertCSS`, en `dom-ready`): el marco de la interfaz nueva
     («modern-ui») lleva un fondo que no sale de ningun color del tema.

mainImpl.js NO esta entre los ficheros que VS Code comprueba al arrancar
(`checksums` de product.json), asi que no sale el aviso de «instalacion
corrupta». Medido en la 1.140 sobre Wayland (2026-12-11, una copia en una
pantalla virtual con el wallpaper detras).

Y el resto son COLORES del tema, en el settings.json del usuario
(`workbench.colorCustomizations`): editor, barras, paneles y terminal a
#00000000. El minimapa y la terminal se pintan en un canvas con el color del
tema, y un CSS no les llega. Solo se añaden las claves que el usuario no
tenga ya, y se apuntan para que `quitar` borre esas y ninguna mas.

LO QUE SE PIERDE AL ACTUALIZAR VS CODE
--------------------------------------
Una version nueva trae su mainImpl.js sin parche. `instalar.sh --revisar`
lo dice con la orden (estado 1), porque lo elegido se apunta en
~/.config/celiuz/vscode-transparente.json. Si una version cambia el codigo
que se busca, `aplicar` se planta diciendolo y no toca nada.

El desenfoque de Hyprland detras se quita en lua/windowrules.lua
(«fondo-nitido»): con el blur el fondo salia lechoso.
"""

import argparse
import importlib.util
import json
import os
import re
import shutil
import sys
from pathlib import Path

AQUI = Path(os.path.realpath(__file__)).parent
PALETA = AQUI.parent / "conf" / "colores.conf"

MARCA = "celiuz-transparente"
COPIA = ".antes-celiuz"
CONFIG = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config")
ELEGIDO = CONFIG / "celiuz" / "vscode-transparente.json"

# Cuanto se ve el fondo: lo mismo que kitty y GTK (0.40 de $abismo encima).
TINTE = 0.40

# Donde suele estar VS Code si `code` no lleva a el (paquetes de Arch).
SITIOS = ("/opt/visual-studio-code", "/usr/share/code", "/usr/lib/code")

# 1 y 2 de la cabecera. Los nombres de las variables cambian en cada version
# (el codigo va minificado): se busca la forma, no el nombre.
CREAR = re.compile(r"(\w+)=\{backgroundColor:(\w+)\.getBackgroundColor\(\),")
TEMA = re.compile(r"(\w+)\.setBackgroundColor\((\w+)\.colorInfo\.background\)")
TRANSPARENTE = "#00000000"


def paleta(ruta=PALETA):
    """{nombre: 'rrggbb'} desde colores.conf, con el lector de gen-colores."""
    spec = importlib.util.spec_from_file_location("gen_colores", AQUI / "gen-colores.py")
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return {nombre: crudo[:6] for nombre, _, crudo, _ in mod.leer_paleta(ruta)}


def rgba(hex6, alfa):
    return "rgba(%d, %d, %d, %.2f)" % (int(hex6[0:2], 16), int(hex6[2:4], 16),
                                       int(hex6[4:6], 16), alfa)


# Los colores, por grupos. Los grises del tema de fabrica (2026-12-11, el
# usuario: «sale este plomito» al pasar el puntero por los archivos y la
# terminal) se buscaron con un barrido: el raton por toda la ventana de una
# copia de prueba, apuntando cada elemento con fondo gris bajo el puntero, y la
# lista de las variables --vscode-* grises del tema. Cada gris va a su grupo:
#
#   fondo     transparente: lo que tapa el wallpaper (editor, barras, paneles)
#   suave     el raton encima: violeta flojo, como el boton de GTK con hover
#   elegido   lo seleccionado o activo (fichero, pestaña, boton pulsado)
#   capa      lo que se abre o se queda pegado ENCIMA de otras lineas (menus,
#             sugerencias, avisos, las lineas fijas del sticky scroll): casi
#             opaco, que transparente sobre texto no se lee
#   campo     cajas de texto y desplegables, como los campos de GTK
#   borde     las rayitas de 1 px entre partes: el violeta oscuro de la paleta
#   acento    la rayita de lo activo y el borde del foco: $amatista
#   boton     botones, insignias y lo elegido en la paleta: $violeta (y al
#             pasar el raton, $amatista)
#
# Los nombres son los de VS Code (Theme Color reference); uno que una version
# no conozca no hace nada.
GRUPOS = {
    "fondo": (
        "editor.background", "editorGutter.background", "minimap.background",
        "editorPane.background", "breadcrumb.background",
        "editorGroupHeader.tabsBackground", "editorGroupHeader.noTabsBackground",
        "editorGroupHeader.connectedTabsBackground",
        "tab.inactiveBackground", "tab.unfocusedInactiveBackground",
        "sideBar.background", "sideBarSectionHeader.background",
        "sideBarTitle.background", "activityBar.background", "auxiliaryBar.background",
        "panel.background", "panelSectionHeader.background", "terminal.background",
        "titleBar.activeBackground", "titleBar.inactiveBackground",
        "statusBar.background", "statusBar.noFolderBackground",
        "statusBar.inactiveBackground", "editor.lineHighlightBorder"),
    "suave": (
        "list.hoverBackground", "toolbar.hoverBackground", "tab.hoverBackground",
        "tab.unfocusedHoverBackground", "modernTab.hoverBackground",
        "modernEditorTab.hoverBackground", "modernEditorTab.activeHoverBackground",
        "modernEditorTab.hoverActionBackground",
        "modernEditorTab.activeHoverActionBackground",
        "modernActivityBarItem.hoverBackground", "statusBarItem.hoverBackground",
        "statusBarItem.compactHoverBackground", "statusBarItem.errorHoverBackground",
        "statusBarItem.warningHoverBackground", "statusBarItem.offlineHoverBackground",
        "menubar.selectionBackground",
        "button.secondaryHoverBackground", "extensionButton.hoverBackground",
        "inputOption.hoverBackground", "radio.inactiveHoverBackground",
        "commandCenter.activeBackground", "agentsNewSessionButton.hoverBackground",
        "chat.requestBubbleHoverBackground", "notebook.cellStatusBarItemHoverBackground",
        "welcomePage.tileHoverBackground", "settings.focusedRowBackground",
        "terminal.hoverHighlightBackground", "editor.hoverHighlightBackground",
        "editor.rangeHighlightBackground", "editor.findRangeHighlightBackground",
        "editorGutter.itemBackground", "keybindingLabel.background",
        "diffEditor.unchangedCodeBackground", "chat.requestBubbleBackground",
        "banner.background", "tree.tableOddRowsBackground",
        "keybindingTable.rowsBackground", "keybindingTable.headerBackground"),
    "elegido": (
        "list.inactiveSelectionBackground", "list.activeSelectionBackground",
        "list.focusBackground", "tab.selectedBackground", "modernTab.activeBackground",
        "modernEditorTab.activeBackground", "modernEditorTab.activeActionBackground",
        "modernEditorTab.selectedActionBackground", "activityBar.activeBackground",
        "modernActivityBarItem.activeBackground", "actionBar.toggledBackground",
        "inputOption.activeBackground", "radio.activeBackground",
        "toolbar.activeBackground", "statusBarItem.activeBackground",
        "editorSuggestWidget.selectedBackground", "editorActionList.focusBackground",
        "notebook.selectedCellBackground", "terminal.inactiveSelectionBackground",
        "editorGroup.dropBackground", "sideBar.dropBackground",
        "panelSection.dropBackground", "terminal.dropBackground"),
    "capa": (
        "editorStickyScroll.background", "editorStickyScrollHover.background",
        "sideBarStickyScroll.background", "panelStickyScroll.background",
        "terminalStickyScroll.background", "terminalStickyScrollHover.background",
        "editorWidget.background", "editorHoverWidget.background",
        "editorHoverWidget.statusBarBackground", "editorSuggestWidget.background",
        "menu.background", "quickInput.background", "quickInputTitle.background",
        "notifications.background", "notificationCenterHeader.background",
        "dropdown.listBackground", "breadcrumbPicker.background",
        "listFilterWidget.background", "editorActionList.background",
        "inlineChat.background", "peekViewEditor.background",
        "peekViewEditorGutter.background", "peekViewResult.background",
        "peekViewTitle.background", "peekViewEditorStickyScroll.background",
        "peekViewEditorStickyScrollGutter.background", "debugToolBar.background",
        "editorGroup.dropIntoPromptBackground", "agentFeedbackEditorWidget.background",
        "multiDiffEditor.headerBackground", "textCodeBlock.background",
        "textBlockQuote.background", "textPreformat.background",
        "welcomePage.tileBackground"),
    "campo": (
        "input.background", "dropdown.background", "checkbox.background",
        "checkbox.selectBackground", "commandCenter.background",
        "settings.textInputBackground", "settings.numberInputBackground",
        "settings.checkboxBackground", "settings.dropdownBackground",
        "inlineChatInput.background", "agentsChatInput.background",
        "editorCommentsWidget.replyInputBackground"),
    "borde": (
        "activityBar.border", "modernActivityBar.border", "editor.border",
        "editorGroupHeader.tabsBorder",
        "editorOverviewRuler.border", "editorStickyScroll.border",
        "menu.border",
        "menu.separatorBackground", "notificationCenter.border",
        "notifications.border", "panel.border",
        "modernPanel.border", "panelSection.border", "panelSectionHeader.border",
        "peekView.border", "pickerGroup.border", "sideBar.border",
        "sideBarActivityBarTop.border", "sideBarSectionHeader.border",
        "statusBar.border", "statusBar.noFolderBorder", "surface.border",
        "tab.border", "tab.lastPinnedBorder", "tab.unfocusedActiveBorder",
        "terminal.border", "terminalOverviewRuler.border", "textBlockQuote.border",
        "titleBar.border", "multiDiffEditor.border",
        "agentsPanel.border", "inputOption.activeBorder", "radio.activeBorder"),
    "borde_campo": (
        "input.border", "dropdown.border", "button.secondaryBorder",
        "extensionButton.border", "commandCenter.border", "commandCenter.activeBorder",
        "settings.textInputBorder", "settings.numberInputBorder",
        "settings.dropdownBorder", "searchEditor.textInputBorder",
        "agentsChatInput.border", "inlineChatInput.border", "panelInput.border",
        "tab.activeBorder",
        # el borde de lo que flota (ayuda, sugerencias, avisos): que se vea
        # donde acaba la capa violeta
        "editorSuggestWidget.border", "editorWidget.border", "notificationToast.border",
        "widget.border", "editorHoverWidget.border"),
    # La rayita que marca lo activo (la pestaña «Terminal» del panel, el icono
    # de la barra de la izquierda) y la de arrastrar: gris claro de fabrica.
    "acento": (
        "panelTitle.activeBorder", "activityBar.activeBorder",
        "activityBarTop.activeBorder", "activityBar.dropBorder",
        "panel.dropBorder", "tab.dragAndDropBorder", "focusBorder",
        "menu.selectionBorder", "tab.activeBorderTop", "tab.selectedBorderTop",
        "tab.activeModifiedBorder", "list.focusOutline", "list.focusAndSelectionOutline"),
    # El azul de fabrica de botones, insignias y la esquina de la barra de
    # estado: en violeta, que es el acento del repo. Los azules que SIGNIFICAN
    # algo (informacion, depuracion) se quedan.
    "boton": (
        "button.background", "button.border", "extensionButton.prominentBackground",
        "badge.background", "activityBarBadge.background", "panelTitleBadge.background",
        "agentsBadge.background", "agentsUnreadBadge.background",
        "extensionBadge.remoteBackground", "statusBarItem.remoteBackground",
        "statusBarItem.prominentBackground", "quickInputList.focusBackground",
        "menu.selectionBackground"),
    "boton_raton": (
        "button.hoverBackground", "extensionButton.prominentHoverBackground",
        "statusBarItem.prominentHoverBackground", "statusBarItem.remoteHoverBackground"),
}


def colores(p):
    """Las claves de workbench.colorCustomizations que se ponen."""
    def c(nombre, alfa):
        return "#%s%02x" % (p[nombre], alfa)
    valor = {
        "fondo": TRANSPARENTE,
        "suave": c("violeta", 0x2e),
        "elegido": c("violeta", 0x4d),
        # $apagado y no $abismo (2026-12-11): con $abismo casi opaco la ayuda
        # al pasar el puntero y la linea fija de la terminal eran bloques
        # NEGROS («feito», el usuario). Comparadas tres en vivo; esta tapa el
        # codigo de detras y se ve violeta.
        "capa": c("apagado", 0xeb),
        "campo": c("abismo", 0x8c),
        "borde": c("apagado", 0xff),
        "borde_campo": c("amatista", 0x8c),
        "acento": c("amatista", 0xff),
        "boton": c("violeta", 0xff),
        "boton_raton": c("amatista", 0xb3),
    }
    claves = {k: valor[g] for g, nombres in GRUPOS.items() for k in nombres}
    claves.update({
        # La pestaña abierta y la linea del cursor, en violeta: en gris opaco
        # eran dos parches sobre el fondo.
        "tab.activeBackground": c("violeta", 0x33),
        "tab.unfocusedActiveBackground": c("violeta", 0x22),
        "editor.lineHighlightBackground": c("violeta", 0x1f),
        # Lo seleccionado en el codigo (de fabrica, azul).
        "editor.selectionBackground": c("violeta", 0x73),
        "editor.inactiveSelectionBackground": c("violeta", 0x40),
        "editor.selectionHighlightBackground": c("violeta", 0x33),
        "terminal.selectionBackground": c("violeta", 0x73),
        # Las barritas de desplazamiento (y la del minimapa), de $amatista.
        "scrollbarSlider.background": c("amatista", 0x40),
        "scrollbarSlider.hoverBackground": c("amatista", 0x66),
        "scrollbarSlider.activeBackground": c("amatista", 0x8c),
        "minimapSlider.background": c("amatista", 0x33),
        "minimapSlider.hoverBackground": c("amatista", 0x4d),
        "minimapSlider.activeBackground": c("amatista", 0x66),
        # Las guias de sangria y la marca de cada orden en la terminal.
        "editorIndentGuide.background1": c("tenue", 0x40),
        "editorIndentGuide.activeBackground1": c("amatista", 0x99),
        "terminalCommandDecoration.defaultBackground": c("tenue", 0x99),
        "progressBar.background": c("amatista", 0xff),
        "profileBadge.background": c("violeta", 0xff),
        "list.dropBetweenBackground": c("amatista", 0xff),
    })
    return claves


def css(p):
    """El CSS del enganche (3 de la cabecera)."""
    return (
        ".monaco-workbench{--modern-ui-shell-background:transparent!important;"
        "background-color:%s!important;text-shadow:0 1px 2px %s}"
        ".monaco-workbench .monaco-grid-view,.monaco-workbench .part.titlebar,"
        ".monaco-workbench .part.statusbar,.monaco-workbench .tabs-and-actions-container"
        "{background-color:transparent!important}"
        # La ayuda al pasar el puntero lleva el fondo en DOS capas, una dentro
        # de otra: translucidas, se suman y salia casi negra. Solo la de fuera.
        ".monaco-workbench .monaco-resizable-hover .monaco-hover,"
        ".monaco-workbench .monaco-resizable-hover .monaco-hover :not(code):not(pre)"
        "{background-color:transparent!important}"
        % (rgba(p["abismo"], TINTE), rgba(p["negro"], 0.85)))


def enganche(texto_css):
    return ('\n/* %s: el CSS de vscode-transparente.py, en cada ventana */\n'
            'import("electron").then(({default:e})=>{const c=%s;'
            'e.app.on("browser-window-created",(_,w)=>{w.webContents.on("dom-ready",'
            '()=>{w.webContents.insertCSS(c).catch(()=>{})})})}).catch(()=>{});\n'
            % (MARCA, json.dumps(texto_css)))


# --- Donde esta VS Code ------------------------------------------------------------

def instalacion(forzada=None):
    """La carpeta de VS Code (la que tiene resources/app), o None."""
    candidatas = []
    if forzada:
        candidatas.append(Path(forzada))
    else:
        binario = shutil.which("code")
        if binario:
            real = Path(os.path.realpath(binario)).parent
            candidatas += [real, real.parent]
        candidatas += [Path(s) for s in SITIOS]
    for c in candidatas:
        if (c / "resources" / "app" / "product.json").is_file():
            return c
    return None


def principal(dir_code):
    """El fichero del proceso principal: mainImpl.js, o main.js si no hay."""
    out = dir_code / "resources" / "app" / "out"
    for nombre in ("mainImpl.js", "main.js"):
        if (out / nombre).is_file():
            return out / nombre
    return None


def producto(dir_code):
    try:
        return json.loads((dir_code / "resources" / "app" / "product.json").read_text())
    except (OSError, ValueError):
        return {}


def ajustes_usuario(dir_code):
    """El settings.json del perfil de fabrica (Code, VSCodium...)."""
    nombre = producto(dir_code).get("nameShort") or "Code"
    return CONFIG / nombre / "User" / "settings.json"


def parcheado(fichero):
    try:
        return MARCA in fichero.read_text()
    except OSError:
        return False


# --- aplicar / quitar --------------------------------------------------------------

def leer_ajustes(ruta):
    """(dict, None) o (None, motivo). Con comentarios no se toca: se perderian."""
    if not ruta.exists():
        return {}, None
    texto = ruta.read_text()
    if not texto.strip():
        return {}, None
    try:
        datos = json.loads(texto)
    except ValueError:
        return None, ("%s lleva comentarios o comas de mas y no lo reescribo "
                      "(se perderian)" % ruta)
    if not isinstance(datos, dict):
        return None, "%s no es un objeto JSON" % ruta
    return datos, None


def escribir_json(ruta, datos):
    ruta.parent.mkdir(parents=True, exist_ok=True)
    tmp = ruta.with_name(ruta.name + ".nuevo")
    tmp.write_text(json.dumps(datos, indent=4, ensure_ascii=False) + "\n")
    os.replace(tmp, ruta)


def aplicar(dir_code, ruta_paleta=PALETA):
    fichero = principal(dir_code)
    if not fichero:
        print("vscode-transparente: no encuentro el proceso principal en %s" % dir_code, file=sys.stderr)
        return 3
    if not os.access(fichero, os.W_OK):
        print("vscode-transparente: no puedo escribir %s (es del sistema; esto no "
              "pide contraseña)" % fichero, file=sys.stderr)
        return 3
    p = paleta(ruta_paleta)

    # Primero los ajustes: si no se pueden tocar, no se parchea nada.
    ruta = ajustes_usuario(dir_code)
    datos, motivo = leer_ajustes(ruta)
    if datos is None:
        print("vscode-transparente: %s" % motivo, file=sys.stderr)
        print("  añade a mano en \"workbench.colorCustomizations\":", file=sys.stderr)
        print(json.dumps(colores(p), indent=4), file=sys.stderr)
        return 1

    texto = fichero.read_text()
    copia = Path(str(fichero) + COPIA)
    if MARCA in texto and enganche(css(p)) not in texto and copia.is_file():
        # Parcheado con otro CSS (otra version de este script, otra paleta):
        # se rehace desde el original.
        texto = copia.read_text()
    recien = MARCA not in texto
    if recien:
        if len(CREAR.findall(texto)) != 1:
            print("vscode-transparente: esta version de VS Code crea la ventana de "
                  "otra forma; no toco nada", file=sys.stderr)
            return 1
        # La copia es siempre del ORIGINAL: al rehacer, ya existe y no se pisa.
        if MARCA not in fichero.read_text():
            shutil.copy2(fichero, copia)
        texto = CREAR.sub(r'\1={transparent:!0,backgroundColor:"%s",' % TRANSPARENTE, texto)
        texto = TEMA.sub(r'\1.setBackgroundColor("%s")' % TRANSPARENTE, texto)
        fichero.write_text(texto + enganche(css(p)))
        print("VS Code: parcheado %s (el original, en %s%s)" % (fichero, fichero.name, COPIA))
    else:
        print("VS Code: ya estaba parcheado")

    previo = {}
    try:
        previo = json.loads(ELEGIDO.read_text()).get("claves", {})
    except (OSError, ValueError):
        pass
    cc = datos.get("workbench.colorCustomizations")
    if not isinstance(cc, dict):
        cc = {}
    puestas = {}
    nuevas = colores(p)
    # Una clave que pusimos antes y ya no se pone: fuera, si sigue siendo la nuestra.
    for clave, valor in previo.items():
        if clave not in nuevas and cc.get(clave) == valor:
            del cc[clave]
    for clave, valor in nuevas.items():
        # Las del usuario no se pisan; las nuestras de antes, si (la paleta).
        if clave not in cc or (clave in previo and cc[clave] == previo[clave]):
            cc[clave] = valor
            puestas[clave] = valor
    datos["workbench.colorCustomizations"] = cc
    escribir_json(ruta, datos)
    escribir_json(ELEGIDO, {"instalacion": str(dir_code), "ajustes": str(ruta), "claves": puestas})
    print("VS Code: %d colores en %s" % (len(puestas), ruta))
    if recien:
        print("Cierra VS Code entero y vuelve a abrirlo.")
    else:
        print("Los colores ya se ven en el VS Code abierto.")
    return 0


def quitar(dir_code):
    elegido = {}
    try:
        elegido = json.loads(ELEGIDO.read_text())
    except (OSError, ValueError):
        pass
    fichero = principal(dir_code) if dir_code else None
    if fichero:
        copia = Path(str(fichero) + COPIA)
        if parcheado(fichero) and copia.is_file():
            os.replace(copia, fichero)
            print("VS Code: devuelto el original de %s" % fichero.name)
        elif copia.is_file():
            copia.unlink()  # de una version vieja: la nueva ya vino sin parche
    ruta = Path(elegido["ajustes"]) if elegido.get("ajustes") else (
        ajustes_usuario(dir_code) if dir_code else None)
    if ruta:
        datos, _ = leer_ajustes(ruta)
        cc = (datos or {}).get("workbench.colorCustomizations")
        if isinstance(cc, dict):
            for clave, valor in (elegido.get("claves") or {}).items():
                if cc.get(clave) == valor:
                    del cc[clave]
            if not cc:
                del datos["workbench.colorCustomizations"]
            escribir_json(ruta, datos)
            print("VS Code: quitados los colores de %s" % ruta)
    try:
        ELEGIDO.unlink()
    except OSError:
        pass
    return 0


def estado(dir_code):
    if not dir_code or not principal(dir_code):
        print("sin VS Code")
        return 3
    if not ELEGIDO.exists():
        print("VS Code: opaco (sin elegir)")
        return 2
    if parcheado(principal(dir_code)):
        print("VS Code: translucido")
        return 0
    print("VS Code: elegido translucido pero sin parche (¿se actualizo?)")
    return 1


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[1])
    ap.add_argument("orden", choices=("aplicar", "quitar", "estado"))
    ap.add_argument("--code", help="la carpeta de VS Code")
    ap.add_argument("--paleta", default=str(PALETA), help="el colores.conf")
    a = ap.parse_args()
    dir_code = instalacion(a.code)
    if a.orden == "estado":
        return estado(dir_code)
    if a.orden == "quitar":
        return quitar(dir_code)
    if not dir_code:
        print("vscode-transparente: no encuentro VS Code", file=sys.stderr)
        return 3
    return aplicar(dir_code, Path(a.paleta))


if __name__ == "__main__":
    sys.exit(main())

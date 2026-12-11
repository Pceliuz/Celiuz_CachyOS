# Notas para Claude Code

Este repo es el escritorio de Hyprland de Parzival (`Pceliuz/Celiuz_CachyOS`),
sobre CachyOS. **Es público (lo clonan amigos del usuario) y se usa en más
de un equipo**: una PC de sobremesa y
una laptop. Casi todo lo que sigue existe por esa razón.

> **Desde el 2026-11-09 este repo es de Celiuz** (decisión de Parzival; D11 en
> `Celiuz-CachyOS/docs/ROADMAP_INTEGRACION_OS.md`). Ella lo crea, lo edita y lo
> sube, coordinando antes con él. Trabaja **en su laboratorio de dotfiles** —un
> `git worktree` aparte, `./tests/run.sh` en verde antes de integrar y una
> etiqueta `respaldo/antes-de-…`— y nunca sobre este checkout, que es el
> escritorio vivo. Claude Code entra para lo avanzado. Antes de cada subida se
> busca cualquier secreto: el repo es público.

---

# Dónde va la cosa (al 2026-10-20)

Lee esto primero y sabrás en qué punto está el escritorio sin tener que
reconstruirlo. El detalle largo está en **`SIGUIENTE.md`** (por dónde seguir,
se actualiza cada sesión) y las crónicas de cada cambio, con todo lo medido, en
**`HISTORIAL.md`**. El resto de este fichero cuenta *cómo* se trabaja aquí, y
eso no caduca.

**Antes de escribir nada: `./tests/run.sh`** (63 pruebas, no hace falta que
Hyprland esté corriendo). Si falla de entrada, cambió el sistema por debajo, no
lo que vayas a escribir tú.

## Las dos máquinas

| | PC de sobremesa | Laptop |
|---|---|---|
| Nombre | `Celiuz-CachyOS` | — |
| GPU | **NVIDIA RTX 3050 6 GB** (GA107) | — |
| Pantalla | **dos** (2026-11-02): Gigabyte GS27QCA en DP-1, 2560x1440 **@180 Hz**, a la izquierda y con el escritorio 1; TES TE-2412S en HDMI-A-1, 1920x1080 @100 Hz, a su derecha. Fijado en su `personal.lua` | + televisor a la derecha, escala 1.5 |
| Teclado | `us,latam`, perfil «sin-altgr» (Ctrl derecho hace de AltGr) | el suyo |
| Atajos | **70** (69 del repo + `SUPER+A` suyo, de `personal.lua`; 9 escritorios desde el 2026-10-22, `SUPER+SHIFT+Q` desde el 24, `SUPER+P` desde el 27, modo estudio desde el 10 de noviembre, `SUPER+CTRL+R` desde el 16) | 74 |

## El estado, en cuatro frases

1. **La config de Hyprland es Lua** desde el 2026-09-25 (`hypr/hyprland.lua` +
   `hypr/lua/`), antes de que la 0.57 retire hyprlang. Esto **cambia el idioma
   de `hyprctl`**: hay una sección entera abajo («La config es Lua») y es de
   lectura obligada antes de escribir cualquier script que le hable a Hyprland.
2. **Los `.conf` viejos siguen ahí a propósito** («El puente», en
   `SIGUIENTE.md`). No se editan. Se borran cuando las dos máquinas hayan
   entrado con Lua: **la PC ya entró; falta confirmar la laptop.**
3. **Lo último que se añadió** (octubre): el panel del Bluetooth, los paneles
   de la barra que se excluyen, el saludo de la terminal con imágenes, y cada
   teclado con su distribución (`teclados.py`). Antes, en septiembre: menú de
   salida (`SUPER+SHIFT+P`), portapapeles (`SUPER+SHIFT+V`) y el OSD del
   volumen. El detalle, en `SIGUIENTE.md`.
4. **La PC está verificada al 2026-10-22**: 62/62 pruebas, `hyprctl
   configerrors` vacío, `instalar.sh --revisar` sin más pendientes que `--sddm` y `--radio` (piden sudo), 66 atajos, los
   100 Hz y el tema de SDDM puesto. El menú, el portapapeles y el OSD se
   probaron en vivo el 2026-09-25. **No hay que repetir esa comprobación.**

## Lo siguiente: el MODO GAMING (en construcción)

**El diseño está cerrado con el usuario** y escrito en `SIGUIENTE.md` («Modo
gaming: el diseño»): léelo entero antes de tocar nada, que cada punto salió de
una conversación. Hecho (2026-09-25/26), todo probado en anidado y con
pruebas: `lib/catalogo.py`, el dock sin juegos, `modo-gaming.py` + tarjeta
(`SUPER+G`) + vigilante de escritorios, `biblioteca.py`, `menu-rapido.py`
(`SUPER+code:49`, Select+Start), el overlay de MangoHud y la cola de shaders.
Falta medir el rendimiento con un juego de verdad y **probarlo todo en la
sesión real**, que aún no se ha hecho: la lista está en `SIGUIENTE.md`.

**Y su primo de trabajo, el MODO PROGRAMADOR (`SUPER+P`, 2026-10-27)**:
`modo-programador.py` + `lib/programador.py` (catálogo de apps de trabajo por
secciones) + `programador-inicio.py` (lanzador a pantalla completa) +
`programador-menu.py` (menú rápido; hereda de `menu-rapido.py`, que le pasa el
testigo con la misma tecla). Se apoya en `modo-gaming.py` (lo importa) y NO
cierra nada: guarda lo ajeno en `special:modo-programador`. Su tema vive solo
en `lib/programador.py` (`TEMA_FABRICA`), aparte de la paleta del repo a
propósito. Los dos modos se excluyen. Prueba: `tests/unidad/modo-programador.sh`.
Las pantallas tienen `--png RUTA`: se dibujan a un fichero sin crear ventana,
que es como se mira su aspecto con la sesión ocupada. Pendiente: probarlo en la
sesión real (lista en `SIGUIENTE.md`).

**Aquí no se nombra al asistente del usuario** (la regla es de cuando el repo era público, y sigue). Él llama a
`modo-gaming.py` y engancha lo suyo en `~/.config/celiuz/modo-gaming.d/`.

Lo que ya existía y en lo que se apoya (no dupliques):

- **`hypr/scripts/lib/juegos.py` ya sabe decir si algo es un juego**, por cuatro
  capas —Steam, ananicy, flatpak de juego, pantalla completa— más las
  excepciones a mano de `hypr/congelar-excepciones.json`. Lo usa `lock.sh` para
  no congelarte una partida al bloquear. **Cualquier modo gaming debería
  apoyarse aquí, no inventarse otra detección.** Míralo con:
  `hypr/scripts/lib/juegos.py`.
- **`hypr/scripts/wallpaper-pause.py` ya libera la GPU**: mata mpvpaper entero
  mientras corra algo de `~/.config/mpvpaper/stoplist` (ahora mismo solo
  `gamescope`) y lo levanta al salir — ~430 MB de RAM y la VRAM. Añadir un juego
  al modo puede ser tan simple como añadirlo a esa lista.
- **El bloqueo ya no te corta una partida**: `hypridle.conf` tiene
  `ignore_dbus_inhibit = false` y `ignore_systemd_inhibit = false`, así que
  respeta los inhibidores que levantan Steam y los reproductores.
- **Lo que NO está hecho** y suele quererse en un modo así: barras fuera
  (`waybar-autohide.py` es por donde mirar), avisos en «no molestar»
  (`avisos.py`), y `hypr/lua/env.lua`, que **sigue vacío** y es el sitio de las
  variables de Nvidia. Ojo con esto último: las listas de variables que circulan
  por los foros llevan años obsoletas y algunas **empeoran** el rendimiento; se
  comprueba cuál hace falta de verdad, una por una.

**Y una trampa que no vive en este repo pero muerde justo aquí:** el teclado
X820UItra (`3151:5002`) de la PC se anuncia como joystick, y por eso SDL
enumeraba un mando fantasma que dejaba **todos** los juegos sin mando. Está
arreglado con `/etc/udev/rules.d/99-fix-fake-joystick.rules`,
`~/.local/share/mando-check/aplicar-fix.sh` y el comando `mando-check`. Nada de
eso se versiona aquí: **se pierde al reinstalar el sistema.** Si un mando «deja
de funcionar», corre `mando-check` antes de sospechar del repo, y mide **qué
enumera SDL**, no si el device existe.

**Y otra de juegos, también fuera del repo (2026-11-13):** «pantalla negra y
no carga» puede ser una ventana **fuera de la pantalla** (Wuthering Waves:
su launcher salía en x = -1614) o un juego que **Steam borró al actualizar**.
Antes de culpar a Proton, `hyprctl clients -j` (¿hay ventana y dónde está?) y
`~/.local/share/Steam/logs/content_log.txt` (busca `deleted files`). Lo de la
ventana fuera ya lo corrige `lua/windowrules.lua` para toda flotante (y ojo:
`hl.get_monitor_at` devuelve la pantalla MÁS CERCANA, no nil). La historia
entera, en `SIGUIENTE.md`. Y una barrita blanca de 160x20 arriba a la
izquierda con la clase del juego es la **bandeja de Wine** (`explorer.exe
/desktop`), no una ventana suya: la esconde también `lua/windowrules.lua`
(2026-12-01), mirando el proceso.

---

## Y también: CELIUZ REMOTO (`remoto/`), las 8 fases hechas

Una app Android para manejar la PC y la laptop desde fuera. **Las 8 fases
(`remoto/DISEÑO.md`) están hechas al 2026-10-21**, cada una con sus pruebas, y
casi todo probado en el HONOR del usuario manejándolo por adb (la receta y lo
que falta probar a mano, en `SIGUIENTE.md`): estado, apagar, apps, vigilancia,
entrar tras reiniciar (SDDM), archivos (que se GUARDAN en la galería o en
Descargas del celular: módulo nativo propio `remoto/app/modules/celiuz-nativo`),
terminal, subir a la PC, escritorio remoto (wayvnc + noVNC), despertar desde
otro equipo y ayudar a un amigo (invitación sin cable). El diseño y su porqué
en `remoto/DISEÑO.md`, el contrato con la app en `remoto/PROTOCOLO.md`: léelos
antes de escribir nada ahí. La lógica de la app (`src/api/`, `src/formato.ts`,
`src/archivos.ts`) es TypeScript sin React Native y se prueba con Node contra
el servidor de verdad (`tests/e2e/remoto-app.sh`); el servidor, con un celular
de mentira (`tests/lib/telefono_falso.py`). Lo que no se negocia: **viene
apagado** (se activa a mano desde la PC), **escucha solo por Tailscale**, y
**lo que escucha por la red nunca corre como root**; lo poco que necesita root
(`remoto/sistema/`) se COPIA a `/usr/local` con `./instalar.sh
--remoto-sistema`, nunca se ejecuta desde el repo (cualquier programa tuyo
podría editarlo).

**Para instalarlo en un equipo (el tuyo o el de un amigo): `remoto/INSTALAR.md`**,
paso a paso y con cómo comprobar cada uno. Si te piden «sigue con la
instalación del remoto», pasa `./instalar.sh --revisar` y `celiuz-remoto
revisar` y continúa desde el primer paso que no esté bien; no rehagas lo que ya
lo está. La app se compila en la PC (nunca en la nube de Expo) y su
`node_modules` no se versiona.

---

## Y el CATÁLOGO de apps (`celiuz-catalogo`, 2026-11-18)

Lo opcional ya **no** entra con `./instalar.sh`: Celiuz Remoto, el arreglo
del wifi y el Bluetooth (la radio) y las apps de fuera (Cell-Cast) se eligen en
una ventana (`hypr/scripts/catalogo-apps.py`; la lógica, sin GTK, en
`lib/apps_catalogo.py`). Cada app trae su ficha `celiuz-app.json` y «instalada»
es «anunciada» (`~/.local/share/celiuz/apps.d/<id>`). Lo que ya estaba puesto
de antes del catálogo se queda (`apps_opcionales` en `instalar.sh`). Antes de
tocarlo, **`CATALOGO.md`**: el diseño, las piezas y cómo se añade una app.
Y lo que falte por ejecutar se dice **con la orden entera y resaltada**: en
`instalar.sh`, `aviso "qué pasa" "orden"` (la orden con su `cd`, `en_repo`), que
acaba en el recuadro «FALTA EJECUTAR» del resumen; en el catálogo, el recuadro
de la ficha. Nunca un `./instalar.sh` suelto en una frase gris.
Dos cosas que no se negocian: **la única salida a internet es `bajar()`** (y
`git`), y **la contraseña la pide la tarjeta del repo**: el catálogo pone
delante en el PATH un `sudo` que hace `exec sudo -A` (sin el `exec`, sudo
preguntaría en cada orden; lo vigila `tests/unidad/catalogo-apps.sh`).

## Público, con las imágenes del saludo dentro

El repo estuvo privado del 2026-10-20 al 2026-11-03 y volvió a ser **público**
por decisión del usuario: lo clonan sus amigos, y siendo privado no podía
trabajar en él desde la PC y la laptop. Las 455 imágenes de anime del saludo de
la terminal (`fastfetch/imagenes/`) **se quedan en el repo y bajan con él**: el
usuario las considera indispensables. No las saques ni propongas sacarlas.
Todo se escribe pensando en que lo clona otra persona en otro equipo: la regla
de abajo no cambia.

## La regla de oro

**Nada que dependa de la máquina entra en git.** Se rompió justo por aquí el
2026-08-01: el dock del autor estaba versionado, así que al clonar el repo en la
laptop aparecieron sus 8 aplicaciones —incluidos dos juegos suyos lanzados por
`steam://rungameid/...`— y un `dock-icons.css` con rutas absolutas a
`/home/celiuz/...` que en la otra máquina no existen. Iconos ajenos, tres de
ellos imposibles de funcionar, y un buen rato perdido creyendo que el dock
detectaba las apps recién instaladas.

Ya está en `.gitignore`, pero antes de añadir cualquier fichero nuevo pregúntate
si su contenido sería correcto en el equipo de otra persona:

| No versionar | Por qué |
|---|---|
| `waybar/dock-apps.json` | las apps del dock son de cada equipo |
| `waybar/dock.jsonc` | generado de lo anterior |
| `waybar/dock-icons.css` | generado, con rutas absolutas de iconos |
| `hypr/lua/local.lua` | la terminal de cada equipo, si es portátil y su teclado |
| `hypr/lua/personal.lua` | lo del usuario, cargado el último (traducido de su `personal.conf`) |
| `hypr/conf/local.conf` | lo mismo para la config vieja de hyprlang, mientras dure el puente |
| `waybar/local.jsonc` | el lado derecho de la barra: batería solo si hay |
| `hypr/wallpapers/*` | vídeos: pesan y no son redistribuibles |

Todos los crea `./instalar.sh`.

Y hay cosas que directamente **no viven en el repo**, por lo mismo:

| Fuera del repo | Qué es |
|---|---|
| `~/.config/celiuzpaper/carpetas.json` | las carpetas de fondos que añadió el usuario |
| `~/.cache/celiuzpaper/lock-*.conf` | fondo y medidas del bloqueo, rehechos en cada bloqueo |
| `~/.local/state/celiuz/bluetooth.json` | cuándo se usó cada auricular y a cuáles bloqueó el cerrojo de `bluetooth.py` |
| `~/.cache/celiuz/saludo/` | las copias adaptadas de esas imágenes (clave: tamaño + fecha + ruta) |
| la línea `celiuz-saludo` al final de `~/.config/fish/config.fish` | el `fish_greeting`; `instalar.sh` la añade una vez y no toca un saludo propio |
| la línea `geninclude celiuz-iconos.py` al final de `~/.config/kitty/kitty.conf` | los iconos de Nerd Font de la variante normal, no la Mono que los encoge (`kitty/celiuz-iconos.py`, que elige la fuente al abrir cada kitty) |
| las líneas `celiuz-transparente` al final de `~/.config/gtk-{3.0,4.0}/gtk.css` y de `kitty.conf` | el fondo translúcido de las apps GTK y de kitty (`gtk/celiuz-transparente.css`, `kitty/celiuz-transparencia.conf`); `instalar.sh` las añade una vez |
| `$XDG_RUNTIME_DIR/waybar-autohide.<firma>/<pantalla>/*.jsonc` | la config de cada waybar por pantalla: `"output"` + `include` de la del repo; la escribe `waybar-autohide.py` (`config_de_salida`) |
| `~/.config/Kvantum/Celiuz/` y `style=kvantum` en `~/.config/qt6ct/qt6ct.conf` | el tema Qt translúcido (Dolphin), GENERADO por `gen-kvantum.py`; el qt6ct de antes queda en `qt6ct.conf.antes-celiuz`, y un tema de Kvantum que eligieras tú no se pisa |
| el `mainImpl.js` de VS Code (con `.antes-celiuz` al lado), `workbench.colorCustomizations` de su `settings.json` y `~/.config/celiuz/vscode-transparente.json` | VS Code translúcido: lo pone `hypr/scripts/vscode-transparente.py aplicar`, que apunta qué claves puso para que `quitar` borre solo esas. Una actualización de VS Code se lleva el parche (`--revisar` lo avisa) |
| `~/.config/celiuz/clima.conf` | `ubicacion` (auto / zona / fija), `clima = no`, `signo` del panel del reloj |
| `~/.cache/celiuz/ubicacion.json`, `clima.json` | la ÚLTIMA ciudad (redondeada, 0600, sin historial) y el tiempo de hace menos de 15 min |
| `~/.config/celiuz/bluetooth.conf` | `cerrojo` y `auto` del demonio; lo escriben también los interruptores del panel (`Ajustes.guardar`, que respeta lo escrito a mano) |
| `~/.config/celiuz/modo-gaming.json` | apps permitidas jugando, juegos a ocultar, `cerrar_terminales` |
| `~/.config/celiuz/modo-gaming.d/` | ganchos de cada equipo al entrar y salir del modo gaming |
| `~/.config/celiuz/modo-programador.json` y `modo-programador.d/` | el modo programador: apps añadidas, fijadas del menú, `no_molestar`, `apagar_fondo`, `tema`; y sus ganchos |
| `~/.config/celiuz/teclados.conf` | la distribución de cada teclado que se contestó en la tarjeta de `teclados.py` (la relee `lua/teclados.lua`) |
| `~/.cache/celiuz/mangohud.conf` | el overlay, rehecho con la paleta en cada entrada al modo |
| `~/.local/state/celiuz/modo-gaming.json` | cuándo se lanzó cada juego que no es de Steam |
| `steam_dev.cfg` y `ProcessingQueue` de Steam | los toca `modo-gaming.py preparar-steam`, solo con Steam cerrado (hilos para shaders, y el último juego primero en la cola) |
| `~/.local/share/celiuz/apps.d/<id>` | las apps elegidas en el catálogo: un enlace a la carpeta de cada una (lo dejan sus instaladores) |
| `~/.local/share/celiuz/apps/<id>` | las apps de fuera que clonó el catálogo |
| `~/.cache/celiuz/catalogo/<id>/` | la ficha, el icono y las capturas de las apps de fuera sin instalar, bajados de GitHub |
| `~/.config/celiuz/remoto*` y `~/.local/state/celiuz/remoto/` | Celiuz Remoto: ajustes, clave de firma del APK, teléfonos emparejados (hashes), historial y registro |
| `/etc/modprobe.d/{rtw88,btusb}-sin-ahorro.conf` y `/etc/NetworkManager/conf.d/wifi-sin-ahorro.conf` | wifi rtw88 y Bluetooth USB sin ahorro de energía (cortes): los COPIA `instalar.sh --radio` desde `sistema/radio/`, solo lo que el equipo tiene; la instalación normal avisa si falta (`tests/unidad/radio.sh`) |
| `~/.config/celiuz/repetidor.conf` (0600) | el repetidor wifi: `encendido`, `nombre`, `clave`. En `~/.config` fijo (lo lee root) |
| `/run/celiuz-repetidor/estado.json` | lo que está haciendo el repetidor, para el panel (sin la contraseña) |
| `/usr/local/lib/celiuz-repetidor/`, `celiuz-repetidor@.service`, su polkit y su conf de NM | el repetidor: lo copia `instalar.sh --repetidor` desde `sistema/repetidor/` |
| `/swap/swapfile` y `/etc/systemd/system/swap-swapfile.swap` | la swap EN DISCO para hibernar (con solo zram no se puede): la crea `instalar.sh --hibernar` desde `sistema/hibernar/`, y solo si el equipo no tiene otra swap en disco |
| `/etc/systemd/logind.conf.d/celiuz-sin-sak.conf` | `HandleSecureAttentionKey=ignore`: Ctrl+Alt+Shift+Esc ya no saca SDDM encima del bloqueo. Lo COPIA `instalar.sh --sddm` desde `sistema/logind/`; la instalación normal avisa si falta |
| `/etc/polkit-1/rules.d/50-celiuz-remoto.rules` y compañía | Celiuz Remoto tras reiniciar, con TU usuario dentro: lo copia `instalar.sh --remoto-sistema` (lista entera en `remoto/DISEÑO.md`) |

**No cablees `~/dotfiles` en código nuevo.** Saca la raíz de donde está tu propio
fichero: `BASH_SOURCE` en bash, `__file__` en Python. Lo destapó una prueba: con
un `$HOME` de mentira, `gen-dock.py` acabó escribiendo en el repo **de verdad**
porque resolvía `~/dotfiles/waybar`.

**Ya está hecho (2026-08-03).** No queda ninguna ruta cableada en código: los
`.conf` se referencian por `$HOME/.config/hypr/...` —el enlace que crea
`instalar.sh`, que vale se clone el repo donde se clone— y los scripts sacan su
raíz de `realpath(__file__)` o de `readlink -f "$BASH_SOURCE"`. Lo de `realpath`
y no `abspath` importa: a estos scripts se les llama por `~/.config/hypr/...` y a
CeliuzPaper por `~/.local/bin/`, y hay que atravesar el enlace para llegar al
repo.

**`tests/unidad/portabilidad.sh` es el cerrojo**: falla si alguien vuelve a
escribir `$HOME/dotfiles` en código, y dice fichero y línea. Los comentarios sí
pueden mencionarlo.

**Y el cerrojo tuvo el mismo punto ciego que el código que vigila** (2026-08-05).
Escaneaba solo `.conf`, `.sh` y `.py`, así que no vio **siete** rutas cableadas
en `waybar/config.jsonc` —los `on-click` de btop y nmtui, el `exec` del módulo de
notificaciones y el del panel de calendario— ni el `include=` de `mako/config`,
que no tiene extensión. Quien clonara el repo fuera de `~/dotfiles` se quedaba
sin esos clicks, sin el módulo de notificaciones y sin los colores de mako, **en
silencio y con las pruebas en verde**. Ahora mira todo fichero de texto menos la
documentación, y la lista es de lo que se EXCLUYE, para que un tipo de fichero
nuevo entre solo. La lección general: **una lista blanca de extensiones en un
cerrojo es una lista de sitios donde el fallo puede vivir tranquilo.**

Para waybar y mako la ruta buena es `$HOME/.config/waybar/...` y
`~/.config/mako/...` — los enlaces que crea `instalar.sh`—, igual que los `.conf`
usan `$HOME/.config/hypr/...`. Ojo con la asimetría: en los `include` de waybar
**`$HOME` NO se expande y `~` sí**, mientras que en un `on-click` o un `exec`
—que pasan por un shell— se expanden los dos.

**Ni se te ocurra "arreglar" esto detectando la máquina al instalar y escribiendo
un fichero.** Lo que depende del equipo se pregunta EN CALIENTE: la pantalla con
`lib/pantalla.py`, la terminal y el navegador con `lib/apps.py`, la carpeta de
vídeos con `wallpapers.carpeta_videos()`. Un valor detectado en la instalación se
queda viejo en cuanto cambias de monitor o de predeterminado, y encima falla en
silencio.

### La única excepción: portátil o sobremesa (`lib/maquina.py`)

Y conviene entender por qué es excepción, para no usarla de coartada.

La regla de arriba se sostiene en **que el dato cambia**: enchufas un proyector,
cambias de terminal por defecto, mueves la carpeta de vídeos. **El chasis no
cambia.** Un portátil no amanece siendo un sobremesa, así que preguntarlo en cada
arranque no compra nada.

Y encima no había alternativa: hyprlang **no tiene condicionales**. No se puede
escribir «carga esto solo si...» dentro de un `.conf`, y la decisión de qué
`source` se lee tiene que tomarla alguien de fuera.

Lo que sí se respeta del espíritu de la regla:

- `lib/maquina.py` se puede preguntar en caliente, y dice **por qué** ha decidido
  lo que ha decidido. Lo generado es solo el cableado, no el conocimiento.
- El motivo queda escrito dentro del `local.conf` generado, así que un fallo de
  detección se diagnostica leyendo el fichero.
- No falla en silencio: `./instalar.sh --revisar` dice siempre qué equipo ve.

El único modo de fallo real es **mover el disco de un equipo a otro sin volver a
pasar el instalador**. Es el mismo trato que ya tiene el dock, y está escrito en
el README.

Si alguna vez necesitas algo parecido, la pregunta que decide es: *¿este dato
puede cambiar sin que se reinstale?* Si puede, va en caliente y no se discute.

## Generado vs. escrito a mano

Varios ficheros llevan `GENERADO — NO EDITAR` en su cabecera. Va en serio: al
editarlos a mano el cambio se pierde en la siguiente regeneración.

| Generado | Lo escribe | Desde |
|---|---|---|
| `waybar/dock.jsonc`, `waybar/dock-icons.css` | `hypr/scripts/gen-dock.py` | `waybar/dock-apps.json` |
| `waybar/colores.css`, `mako/colores`, `sddm/celiuz/Colores.qml`, `hypr/conf/colores-pango.conf`, `remoto/app/src/colores.json` | `hypr/scripts/gen-colores.py` | `hypr/conf/colores.conf` |
| `hypr/lua/local.lua` y `hypr/conf/local.conf` | `instalar.sh` | `lib/apps.py` (terminal) y `lib/maquina.py` (portátil o sobremesa) |
| `waybar/local.jsonc` | `instalar.sh` | `waybar/derecha.jsonc` + `lib/maquina.py`, y `waybar/sensores.jsonc` + `lib/sensores.py` |
| `~/.config/Kvantum/Celiuz/` (fuera del repo) | `hypr/scripts/gen-kvantum.py` | el KvGnomeDark del paquete `kvantum` + `hypr/conf/colores.conf` |
| `~/.cache/celiuzpaper/lock-medidas.conf` | `hypr/scripts/lock.sh` | `lib/pantalla.py` |

Ese último es la excepción que confirma la regla: `hyprlock.conf` trae **también**
sus propios valores por defecto y el generado solo los pisa. Si el fichero no
existe, hyprlock se queja del `source` pero dibuja igual. Con las medidas solo en
el generado, un fallo al medir dejaría la config llena de variables sin definir —
y quedarse sin pantalla de bloqueo es lo peor que puede pasar en este repo.

## Nada de apps concretas cableadas

El repo no debe dar por hecho que hay kitty, Brave o Steam. Si necesitas la
terminal o el navegador, pregúntaselo a `hypr/scripts/lib/apps.py`:

```sh
hypr/scripts/lib/apps.py terminal            # imprime el comando
hypr/scripts/lib/apps.py navegador --json    # label, cmd, icon_name
```

- El navegador sale de `xdg-settings` / `xdg-mime`. **`$BROWSER` miente**: en
  CachyOS viene puesta a `firefox` de fábrica aunque el predeterminado sea otro.
  Por eso se mira la última.
- La terminal no tiene estándar equivalente: va por `$TERMINAL` y luego una lista
  de conocidas.

Para lanzar cosas:

- `hypr/scripts/lanzar.sh <cmd>` — apps del dock y binds. Mete la app en su
  propio scope de systemd y avisa por notificación si no está instalada.
- `hypr/scripts/terminal.sh <clase> <cmd>` — ventanas flotantes (btop, nmtui, el
  aviso de recarga). Cada terminal nombra la opción de clase distinto y la tabla
  está solo ahí. La clase no es decorativa: es lo que activa `lua/windowrules.lua`.
  Con `--sin-uwsm` delante se salta el prefijo de systemd, para quien ya lo pone.

Una app del dock con `Terminal=true` en su `.desktop` sale por los dos a la vez:
`dock-manager.py` le pone `terminal.sh --sin-uwsm dock-term` delante al añadirla,
y `gen-dock.py` antepone `lanzar.sh` al generar. El `--sin-uwsm` es obligatorio
ahí: sin él saldrían dos scopes de systemd anidados. La clase `dock-term` no
tiene windowrule a propósito — sale en mosaico, como cualquier otra app del dock.

`fuzzel/fuzzel.ini` lo llama por `terminal=celiuz-terminal --sin-uwsm
fuzzel-term`, un enlace a ese mismo script que `instalar.sh` deja en
`~/.local/bin`. Va por el PATH y no por ruta a propósito: **fuzzel no expande `~`
ni `$HOME`** en esa opción. Y el `include=` de fuzzel tampoco vale para sacar la
línea a un fichero generado: si el fichero incluido no existe, fuzzel **sale con
1 y no abre el lanzador** (Hyprland, en cambio, solo avisa).

## La pantalla de inicio de sesión (SDDM) es territorio aparte

`sddm/celiuz/` es lo único del repo que **pide root** y lo único que se ejecuta
**fuera de tu sesión**. Las reglas cambian ahí dentro:

- **Lo que se ve al arrancar es una COPIA** en `/usr/share/sddm/themes/celiuz`.
  Editar el QML del repo no cambia nada hasta pasar `./instalar.sh --sddm`. Es
  el error de bucle más fácil de cometer: tocas, pruebas, no cambia, y te vuelves
  loco.
- **El greeter corre como el usuario `sddm`**, que no puede entrar en
  `/home/<tú>` (está a 700). Nada de rutas a tu carpeta: el fondo se copia dentro
  del tema, y por eso no se actualiza solo al cambiar de wallpaper.
- **Entra en la instalación normal desde el 2026-11-05** (lo pidió el usuario:
  quien instalaba el repo, a mano o con Claude Code, se quedaba sin pantalla de
  inicio). `sddm_paso()` la pone si falta o la copia es vieja, pidiendo la
  contraseña UNA vez (`pedir_permiso`: en la terminal con «¿lo hago ahora?», y
  sin terminal pero con Wayland en la tarjeta `hypr/scripts/pedir-clave.py`,
  un askpass de `sudo -A`). Al día no pide nada; `--sin-sddm` se la salta.
  **Sigue siendo lo ÚNICO de la instalación normal que pide contraseña**: no
  metas otro paso con root ahí sin hablarlo. Y un `raiz` nunca detrás de una
  tubería (`algo | raiz tee`): sin terminal, sudo recuerda la contraseña por
  proceso padre y un subproceso volvería a preguntar (de la documentación de
  sudo, no medido; lo vigila `tests/unidad/instalar-sddm.sh`). La guía para
  quien instala, con capturas, es `INSTALAR.md` (capturas en `docs/instalar/`).
- **La función de bash NO se llama `sddm`**: se llama `sddm_instalar`, porque
  `command -v sddm` encontraría la función en vez del programa y la comprobación
  de "¿está instalado SDDM?" diría que sí hasta en un equipo sin él.
- **Se escribe un drop-in en `/etc/sddm.conf.d/`, nunca `/etc/sddm.conf`**: ese
  fichero puede tener cosas del usuario (aquí tenía un autologin a medias). Ojo:
  un `Current=` en `/etc/sddm.conf` **gana** sobre el drop-in, y entonces el tema
  se instala y no se ve. El instalador lo comprueba y avisa.
- **Probar es gratis y hay que hacerlo**: `sddm-greeter-qt6 --test-mode --theme
  <ruta>` abre una ventana normal. Un tema roto deja el arranque sin pantalla; se
  sale por `Ctrl+Alt+F2` y borrando el drop-in.

## La config es Lua (desde 2026-09-25), y lo que eso cambia

Hyprland 0.56 trae config en Lua y avisa de que la 0.57 retira hyprlang. La
config vive en `hypr/hyprland.lua` + `hypr/lua/*.lua`, con los mismos módulos y
comentarios que los `.conf`. Se verificó contra la vieja en cuatro anidados
(conf/lua × portátil/sobremesa): 354 opciones, atajos con su acción, animaciones,
monitores, teclado por dispositivo y reglas de ventana con ventanas reales. El
volcado y el comparador se rehacen en un rato; la receta está en SIGUIENTE.md.

Lo que hay que saber, todo MEDIDO:

- **`hyprctl` habla el idioma de la config con que ARRANCÓ la sesión**, no el
  del repo. Con Lua, `hyprctl dispatch workspace 3` es un error de sintaxis Lua
  y `hyprctl keyword` contesta «can't work with non-legacy parsers. Use eval»;
  con hyprlang, `dispatch 'hl.dsp...'` da «Invalid dispatcher». Se distingue con
  `hyprctl eval 'return 1'` (`ok` en Lua; «eval is only supported with the lua
  config manager» en hyprlang). **Nada del repo manda un dispatch o un keyword a
  pelo**: pasa por `lib/hypr.py` / `lib/hypr.sh` (gemelos, comparados por
  `tests/unidad/hypr-compat.sh`) o por `scripts/despachar.sh`. Con tres salidas
  de modo, no dos: «no lo sé» no es «hyprlang».
- **`getoption` devuelve otros campos en Lua**: `"bool": true` en vez de `"int":
  1`, `"gradient"` y `"css"` en vez de `"custom"`. `lock.sh` leía `["int"]` y en
  Lua caía al valor por defecto sin avisar (devolvía el xray a lo que no era);
  `recargar.sh` leía `.custom` y avisaba en CADA recarga de que el borde no era
  un degradado. Quien lea getoption, que mire los dos.
- **El `require` de Hyprland aguanta los fallos**: un módulo con un error sale en
  `configerrors` con fichero y línea y los demás se cargan; lo registrado antes
  del fallo se queda. Cada recarga empieza con un estado Lua NUEVO (los módulos
  se vuelven a ejecutar). `hl.on("hyprland.start", ...)` es el `exec-once`: una
  vez por sesión, no en cada recarga.
- **Los atajos de ratón salen con `"mouse": false` en `hyprctl binds`, y NO es
  un fallo**: el arrastre lo hace la acción (`hl.dsp.window.drag/resize`), no la
  bandera. Medido arrastrando y redimensionando con un ratón de mentira por
  uinput, con `{ mouse = true }` y sin nada. Y como en Lua la acción de un atajo
  sale como `__lua`, cada atajo lleva `description` (la orden, en los de exec):
  es lo único que dice desde fuera qué hace.
- **Un `exec` de hyprlang expandía `$HOME` al LEER la config; `hl.exec_cmd` lo
  deja y lo expande el shell al ejecutar.** Equivalente, pero al comparar binds
  entre los dos modos las rutas salen distintas.

### El puente: NO borrar los .conf con sesiones viejas vivas

Hyprland recarga solo cuando cambian los ficheros de su config. Una sesión que
arrancó con hyprlang y ve DESAPARECER `hyprland.conf` y sus módulos (un `git
pull` que los borre) **se queda sin atajos** —medido en anidado: de 62 a 6— y
además **regenera un `hyprland.conf` de fábrica dentro del repo**. Por eso los
`.conf` se quedan congelados hasta que las dos máquinas hayan entrado con Lua;
modificarlos sí es inofensivo (la sesión recarga la config entera, que sigue
completa). Todo lo nuevo va SOLO en `hypr/lua/`. Borrarlos es un pendiente con
fecha en SIGUIENTE.md; `instalar.sh --revisar` dice si la sesión aún es vieja.

### Y un `git pull` puede dejar a Hyprland ciego hasta el próximo reload

git reescribe un fichero **borrándolo y creándolo otra vez**, y Hyprland, que
vigila los de la config, a veces recarga justo en el hueco: sale «Your config
has errors: cannot open .../hyprland.lua: No such file or directory» (le pasó a
la PC el 2026-10-20 al traer `b6ee1bb`). Lo grave no es el aviso: **después deja
de vigilar**, así que editar cualquier fichero de la config ya no recarga nada y
el aviso se queda puesto. Medido en anidado; es una carrera (salió 1 de 2) y lo
cura un `hyprctl reload`. Por eso `instalar.sh` termina recargando la sesión
abierta (`recargar_sesion`): el camino de siempre es `git pull && ./instalar.sh`.
Si alguien hace pull sin instalar y ve ese aviso, `SUPER+SHIFT+R`. (Volvió
a pasar en vivo al rebasar sobre `5ffad6f`, que le toca justo a hyprland.lua.)
Su prima es «module 'lua.X' not found»: git escribió `hyprland.lua` antes que
el módulo nuevo que pide. Por eso un `require` de un módulo nuevo va con la
guardia de `lua/teclados.lua` (mirar si el fichero está), o en un commit
anterior al que lo pide.

### Y el anidado tiene que vaciar `autostart.lua`

`tests/anidado.sh` vaciaba `autostart.conf`; el primer anidado con config Lua
arrancó los NUEVE demonios de verdad (los `systemctl --user` tocan las unidades
reales) y dejó un `wallpaper-pause.py` huérfano de la casa desechable. Ahora
vacía los dos. Si añades otra forma de arrancar cosas, añádela ahí.

## Trampas comprobadas (no las redescubras)

- **Un `import` que falla en QML tumba el fichero ENTERO**, no solo esa línea. Si
  `import QtMultimedia` estuviera en `Main.qml`, un equipo sin `qt6-multimedia`
  se quedaría sin pantalla de inicio de sesión —negra, sin campo de contraseña—
  y sin más salida que un TTY. Por eso el vídeo vive solo en `FondoVideo.qml` y
  entra por un `Loader`: así lo peor que pasa es que el fondo caiga al fotograma.
  **Cualquier import nuevo que pueda faltar va en su propio fichero.**
- **`Qt.formatDate(fecha, "dddd")` NO respeta el idioma del sistema.** Con un
  formato propio usa siempre los nombres en inglés. Medido dentro del greeter
  enseñando las dos cosas juntas: `Qt.locale().name` decía `es_MX` y la misma
  línea salía `Monday · 03 de August`. Hay que pasar el locale a mano, y eso solo
  lo admite `toLocaleDateString(Qt.locale(), formato)`.
- **En QML el alfa va DELANTE (`#AARRGGBB`); en los `.conf` de hyprlang va detrás
  (`RRGGBBAA`).** Son ocho hex en los dos y ninguno se queja del otro: darle a QML
  un `RRGGBBAA` no da error, pinta otro color con otra transparencia. Por eso
  `gen-colores.py` emite los opacos como `#RRGGBB`, que no tiene ambigüedad.
- **`Component.onCompleted` llega antes que las propiedades que pone un `Loader`
  asíncrono.** El vídeo del greeter no arrancaba porque el `play()` estaba ahí y
  la ruta se asignaba después, en `onLoaded`: el fichero se abría (ffmpeg lo
  anunciaba en el diario) pero `playbackState` nunca pasaba a `Playing`. Va en
  `onSourceChanged`.
- **`userModel.lastUser` viene vacío si nunca ha entrado nadie.** En un equipo
  recién instalado eso dejaría la pantalla pidiendo la contraseña de nadie. El
  primer delegado de la lista rellena el hueco, y si no hay ninguna cuenta sale
  un campo para escribirla.

- **`ln -sfn origen ~/.config/hypr` no sirve** si `~/.config/hypr` ya existe como
  carpeta real: crea el enlace *dentro* (`~/.config/hypr/hypr`) y la config no se
  despliega, **sin dar ningún error**. En CachyOS esa carpeta existe. Por eso hay
  instalador y no cuatro `ln` en el README.
- **`hyprland.lua` gana a `hyprland.conf`**, y desde el 2026-09-25 el `.lua` es
  EL NUESTRO (ver «La config es Lua» abajo). Lo que queda en `hypr/conf/` es el
  puente congelado. Si un día CachyOS repusiera su propio `hyprland.lua` en
  `~/.config/hypr` —solo puede pasar si esa carpeta deja de ser el enlace al
  repo—, sería el suyo el que mandara.
- **`source` con ruta RELATIVA no funciona en hyprlang, y falla en silencio.**
  `source = conf/trozo.conf` desde `hyprland.conf` no carga nada: las variables
  del fichero quedan sin definir y **`configerrors` sale vacío** (medido en un
  anidado: el valor se quedó en el de fábrica). Los `source` van con ruta
  absoluta. La buena es `$HOME/.config/hypr/...`, que vale se clone el repo
  donde se clone, porque ese enlace lo crea `instalar.sh`.
- **`hyprctl reload` no basta** para probar cambios de `exec-once`: solo corren al
  arrancar la sesión. Y si la sesión arrancó desde un `.lua`, `reload` no cae de
  vuelta al `.conf`.
- **El log de Hyprland NO apunta los `exec` de los binds.** `grep -c Executing`
  sobre `$XDG_RUNTIME_DIR/hypr/<firma>/hyprland.log` da **0 siempre**, así que
  «el script no sale en el log» NO significa que el bind no haya disparado. Costó
  una hipótesis entera el 2026-09-14 con `SUPER+L`. Para saber si un bind corrió,
  el rastro es el del propio script (`lock.sh` lleva diario en
  `~/.cache/celiuzpaper/lock.log`); y para saber si el bind EXISTE, `hyprctl
  binds`, que es la fuente autoritativa y no el `.conf`.
- **`hyprctl locked` funciona pero NO está en `hyprctl --help`.** Dice si el
  bloqueo de sesión (`ext_session_lock`) está puesto, que es el único modo
  honesto de saberlo —contar procesos llamados `hyprlock` es una suposición—,
  pero al ser superficie **no documentada** no se puede dar por hecha en la
  versión que tenga quien clone el repo. Un Hyprland que no la conozca contesta
  `unknown request`. Léelo con **tres** salidas (`sí` / `no` / `no lo sé`) y
  nunca metas «no lo sé» en el mismo saco que «no»: en `lock.sh` eso significaría
  tomar un hyprlock legítimo por un resto, matarlo y **desbloquear la pantalla
  sola**. Mismo principio que `lib/teclas.py` con los modificadores.
- **Un `bindr` sobre una tecla modificadora LLEVA ESE MODIFICADOR DELANTE.** En
  el instante en que sueltas `SUPER_L`, Hyprland todavía cuenta SUPER dentro del
  modmask, así que `bindr = , SUPER_L` (modmask 0) **no coincide jamás**. Y no
  avisa nadie: se carga sin error y sale en `hyprctl binds` como cualquier otro,
  solo que nunca dispara. Lo bueno es `bindr = SUPER, SUPER_L`. Medido el
  2026-08-04 con tres binds a la vez, uno por forma: de diez pulsaciones, las
  diez las cogió la forma con modificador y cero la forma sin él. El modmask
  tiene que coincidir **exacto**, así que soltar SUPER con SHIFT aún pulsado es
  un caso distinto y necesita su propia línea.
- **Y aun así, un `bindr` sobre `SUPER` casi no dispara si SUPER venía en un
  combo.** En el diario de la sesión real disparó 2 de 10 veces, y las dos
  pulsando SUPER sola; con `SUPER+TAB` no dispara. O sea que **no se puede
  construir un gesto de "suelta el modificador" solo con `bindr`**.
- **El evento de soltar una tecla se PIERDE del todo mientras una capa
  `EXCLUSIVE` está cogiendo el teclado.** Ni lo ve el cliente por GTK (aún no
  tiene el teclado) ni lo ve el `bindr`. Son ~185 ms en los que no se entera
  nadie. Si necesitas saber si una tecla sigue pulsada, **pregúntaselo al
  kernel** con `hypr/scripts/lib/teclas.py` (`EVIOCGKEY`: es estado, no una cola
  de eventos), que cuesta 0,11 ms y no depende del foco. Requiere estar en el
  grupo `input`, y por eso devuelve `None` —no `False`— cuando no puede mirar:
  en otra máquina, confundir "no lo sé" con "no está pulsada" rompe el gesto
  entero. Mirar todos los `/dev/input/event*` cuesta 170 ms porque los que no son
  teclados tardan 4-11 ms en abrirse; hay que filtrarlos.
- **A GTK no le preguntes por los modificadores**:
  `Gdk.Keymap.get_modifier_state()` devuelve siempre `0x4000040` en esta sesión,
  con el bit de SUPER puesto aunque no la toque nadie. No es el estado en vivo,
  es el mapa de qué bit le corresponde.
- **Para validar config sin arriesgar la sesión viva**, `tests/anidado.sh`:
  ```sh
  ./tests/anidado.sh hyprctl configerrors   # levanta, ejecuta y recoge
  ./tests/anidado.sh                        # se queda abierto; Ctrl+C lo tumba
  ```
  **No levantes Hyprland a pelo para esto.** Un anidado suelto NO es un cajón de
  arena: usa TU `$HOME`, así que corre TU arranque (`lua/autostart.lua`), y ahí hay
  `exec-once` que muerden a la sesión de fuera. El peor es `wallpaper.sh`, que
  empieza con `pkill -x mpvpaper` y `pkill -f wallpaper-paus[e].py` —matan por
  NOMBRE, sin mirar de qué sesión es cada proceso—, así que te deja el
  escritorio real **sin fondo y sin el demonio que lo pausa**; y los
  `systemctl --user` de hypridle y mako manosean las unidades de verdad. Pasó el
  2026-08-04 y el síntoma no apareció hasta horas después.
  El script aísla lo que se puede aislar: `$HOME` desechable (que es lo que
  redirige el árbol entero, porque el repo se referencia por
  `$HOME/.config/hypr/...`), una copia del repo enlazada igual que la enlaza
  `instalar.sh`, `autostart.lua` y `autostart.conf` vaciados, `$XDG_RUNTIME_DIR` propio, y al salir
  barre los procesos que se quedaron con la firma de esa instancia y borra la
  casa. Lo que **no** puede aislar es un `pkill` por nombre que lances tú a mano
  ahí dentro.
  Si ya levantaste uno a pelo: mira `pgrep -af mpvpaper` y el demonio, y
  levántalos otra vez con `hypr/scripts/wallpaper.sh`.
  `AQ_BACKENDS`, no `WLR_BACKENDS`: desde 0.5x el backend es aquamarine y la
  variable de wlroots la ignora en silencio. Sobre esta NVIDIA hace falta además
  `AQ_NO_MODIFIERS=1` o se queda en `bo null` sin monitor.
- **El anidado SIEMPRE abre una ventana en la sesión de fuera: no hay modo
  sin ventana.** `AQ_BACKENDS=headless` no hace nada (aquamarine 0.15 no
  tiene esa variable: `strings libaquamarine.so | grep ^AQ_` no la lista, y el
  anidado salió igual como `WAYLAND-1`, medido el 2026-10-27). Y esa ventana
  es una ventana nueva para la sesión real: **con el modo gaming puesto fuera,
  su vigilante la mueve de escritorio y se lleva al usuario detrás**. Con la
  sesión ocupada, el aspecto se mira con el `--png` de las pantallas del modo
  programador (Cairo a un fichero, sin superficie) o con `Gtk.OffscreenWindow`
  para una de widgets; el flujo, con las pruebas de `hyprctl` falso.
- **libwayland se APROPIA de un socket que no tenga su `.lock` al lado**: lo
  borra y se pone en su sitio. Se descubrió montando el anidado: el enlace al
  socket del padre se llamaba `wayland-1`, igual que fuera, y el compositor
  anidado lo hizo desaparecer y llamó `wayland-1` a su propio display — o sea
  que el nombre de dentro y el de fuera pasaban a ser el mismo, que es la mejor
  manera de creer que apuntas a un sitio mientras apuntas al otro. Por eso el
  enlace se llama `wayland-padre`.
- **`HYPRLAND_INSTANCE_SIGNATURE` NO mete un programa gráfico en el anidado.** Esa
  variable solo le dice a `hyprctl` con quién hablar; un cliente Wayland elige
  compositor por **`WAYLAND_DISPLAY`** y por nada más. Lanzar algo con solo la
  primera es creer que apuntas al anidado mientras apuntas a la sesión real —
  así se bloqueó la pantalla del autor el 2026-08-03, con `lock.sh`. La señal
  que lo delata está en el diario: `Configuring surface for logical [1920, 1080]`,
  el tamaño de la pantalla de verdad y no la del anidado.
  **Comprueba la puntería con algo inofensivo antes de lanzar nada serio**: abre
  una terminal con ese `WAYLAND_DISPLAY` y mira que sale en
  `hyprctl -i "$INST" clients` y **no** en `hyprctl clients`.
- **Una ventana normal se dibuja POR DEBAJO de una capa `OVERLAY`.** Un diálogo
  abierto desde una app que es capa a pantalla completa (CeliuzPaper) queda
  detrás y parece que la app se colgó. Hay que esconder la capa (`hide()`)
  mientras dure y volver a mostrarla después; y soltarle el teclado, porque una
  capa en modo `EXCLUSIVE` no deja escribir al diálogo.
- **En hyprlock, un `shape` más grande que la pantalla no se recorta: se
  reescala.** El velo del bloqueo tenía `size = 1920, 1080` escrito a mano y en
  la laptop (1366x768) salía un rectángulo de 1089x612 pegado a la esquina
  superior izquierda —el 63% de la pantalla— con un escalón visible entre la
  parte oscurecida y la clara. En el sobremesa no se notaba porque allí el
  número coincidía con la resolución. Lo que va a pantalla completa se pone en
  **porcentaje** (`size = 100%, 100%`), que hyprlock mide contra la salida.
- **El nombre de una salida es el del CONECTOR, no el de una pantalla.**
  `conf/monitors.conf` llevaba `monitor = HDMI-A-1, 1920x1080@100, 0x0, 1`, el
  monitor de sobremesa del autor, con el comentario de que «en otra máquina no
  existe ese nombre y la línea no hace nada». **Sí existe**: el HDMI de la laptop
  se llama igual, así que al enchufar un televisor heredaba la línea entera y
  pasaban dos cosas, las dos calladas — se le pedían 100 Hz que no tiene (cayó a
  60 sin decir nada) y se le clavaba la posición `0x0`, o sea el ORIGEN, con lo
  que la pantalla interna se iba sola a su derecha y el ratón salía al revés.
  Mismo patrón que el `shape` de aquí arriba y que la ruta del sensor hwmon: un
  valor cableado que coincide con UNA de las dos máquinas. Ahora ese fichero **no
  nombra ninguna salida** (`monitor = , preferred, auto-right, 1`) y lo de cada
  equipo va en `lua/personal.lua` (antes `conf/personal.conf`), que no se versiona y se carga el último.
  Ojo con `highrr` como sustituto de `preferred`: mira la tasa y **no** la
  resolución, y ese televisor anuncia `800x600@60.32`, que tiene más refresco que
  su `1920x1080@60.00` — lo habría dejado en 800x600.
- **Y quitar esa línea dejaba a la PC sin sus 100 Hz, porque `preferred` es el
  modo del EDID y un monitor de 100 Hz suele declarar 60.** Es la deuda que dejó
  el arreglo de arriba: los refrescos altos viven en los modos extendidos, así
  que «portable» se había vuelto «a 60 Hz en todas partes». Y **no se puede pedir
  con ninguna palabra**: el wiki dice que los modos predefinidos *«cannot be
  combined»*, o sea que «la resolución nativa **y** el mejor refresco **a esa**
  resolución» no existe — `highres` deja el refresco sin especificar y `highrr`
  es la trampa del 800x600. Lo pidieron en hyprwm/Hyprland#8758 y se cerró como
  *not planned*. Pero el dato **sí está**, y desde dos sitios, que eligen igual
  (la resolución que ya hay, la del modo preferido, y dentro de ella el refresco
  más alto; ningún número escrito, sale de cada pantalla):
  - **`lua/monitors.lua` al cargarse**: `hl.get_monitors()` trae
    `available_modes` con la marca `preferred`, y escribe una regla con el
    nombre de cada pantalla encendida. Es lo que hace que **una recarga no pase
    por los 60 Hz**: con `preferred` a secas, cada recarga los reaplicaba y un
    script los subía después, dos cambios de modo (2026-10-20, al recargar
    `instalar.sh` la sesión). Medido en la PC: 55 muestras durante un
    `reload`, todas a 100. Gana la ÚLTIMA regla de una salida (medido), así que
    `personal.lua`, que va después, sigue mandando.
  - **`scripts/monitores.py --demonio`** (desde `lua/autostart.lua`), para lo
    que la config no ve: la primera carga de la sesión, cuando aún no hay
    salidas, y lo que se enchufa después. Reacciona a `monitoradded` y a
    `configreloaded`.
  Tres decisiones que conviene no deshacer:
  - **agrupa por resolución primero y por refresco después**, nunca al revés (al
    revés *es* `highrr`, y el televisor se va a 800x600). Y la resolución no se
    cambia: si la puesta no es la mayor, solo se sube el refresco dentro de
    ella;
  - **no toca la escala**, porque depende de la distancia a la que miras y eso no
    lo sabe ningún EDID — un televisor de 1080p a distancia de sofá son ~35 DPI y
    quiere 1.5, un monitor de 24" en la mesa son ~92 y quiere 1;
  - **se salta cualquier salida nombrada en tu `personal.lua` o `local.lua`**
    (con la config vieja, en `personal.conf`/`local.conf`; mira solo los del
    idioma en que corre la sesión, para que una copia vieja no fije nada). Un script que ajusta pantallas solo y pisa la línea que
    escribiste tú es peor que no tenerlo: en este repo el orden de capas manda, y
    personal.conf se carga el último.
  Lo vigilan `tests/unidad/monitores.sh`, que tiene la trampa del 800x600 como
  caso de prueba y comprueba también lo contrario — que no manda ni una orden al
  compositor cuando no hay nada que mejorar—, y la sección 8 de
  `tests/unidad/config-lua.sh` (la regla Lua con pantallas de 100, 144 y 60).
- **Una escala de monitor que no dé un tamaño lógico entero la RECHAZA
  Hyprland.** En 1080p las dos cómodas son `1.5` (1280x720) y `1.25` (1536x864).
  Hace falta escala en un televisor aunque sea 1080p: 1390 mm de ancho para 1920
  píxeles son ~35 DPI, contra los ~102 DPI de la pantalla de la laptop.
- **Y la imagen que se sale por los bordes de un televisor NO se arregla desde
  aquí**: es el overscan del propio aparato y **Hyprland no tiene ninguna opción
  de underscan**. Se quita en su menú («Tamaño de imagen» → «Punto a punto» /
  «Just Scan» / «1:1»). Bajar la resolución para compensar es la salida falsa:
  reduce la imagen y sigue recortándola.
- **Waybar dibuja UNA SUPERFICIE POR SALIDA, y el demonio estaba escrito para
  una sola pantalla** (2026-08-13, al conectar el televisor). Tres sitios a la
  vez, y el primero es el grave:
  1. `layer_levels()` devolvía `{namespace: nivel}` escribiéndolo dentro del
     bucle de monitores, así que con dos salidas **ganaba la última** y las demás
     ni se miraban. Y como waybar solo ofrece el toggle (SIGUSR1) y lo aplica a
     **todas** sus superficies a la vez, dos superficies en niveles distintos ya
     no se pueden juntar con señales: la señal mueve las dos y **conserva el
     desfase entero**. Es la trampa del «toggle perdido» del 2026-08-01, pero
     entre monitores. Se llega ahí solo con enchufar una pantalla con las barras
     escondidas: la superficie nueva nace en `top` y las viejas están en
     `bottom`. Lo medido: barra y dock puestos en la laptop y escondidos en el
     televisor, para siempre. El único remedio es **relanzar** (`Bar.realinear`,
     con freno de `REALINEO_ESPERA`), porque hace nacer todas en `top`.
  2. `SCREEN_W/SCREEN_H` se medían **una vez al importar el módulo**, del monitor
     enfocado. La franja del dock (`y >= SCREEN_H - 90`) salía a 678 con el alto
     de la laptop, o sea una banda de 400 px **a media pantalla** del televisor
     que abría el dock sola, mientras su borde de abajo de verdad no lo abría
     nunca.
  3. `dock_geometry()` devolvía la **primera** capa `waybar-dock` que encontrara,
     de la pantalla que fuera, y sus coordenadas son globales.
  La lección general: **un escritorio de varias pantallas es un solo plano de
  coordenadas, pero cada pantalla tiene su origen y su tamaño**. Todo lo que se
  compare contra un borde («¿está el puntero arriba del todo?») necesita saber
  primero de qué monitor es ese punto — `monitor_en(x, y)`. Lo vigila
  `tests/unidad/barras-multipantalla.sh`, que falla 27 de 28 contra el código
  anterior.
- **Un demonio que supervisa procesos NO puede apagarse porque uno se caiga.**
  `waybar-autohide.py` terminaba su bucle con
  `if not all(bar.alive()): cleanup()`, y eso convertía la caída de UNA de las
  cuatro waybar en quedarse sin barra y sin dock **hasta cerrar sesión**: mataba
  a las otras tres, se apagaba, y ya no quedaba nadie que las levantara — ni el
  atajo de reinicio, que lo primero que hace es hablarle al demonio. Medido el
  2026-08-05 en anidado: matando una sola, a los 4 s no quedaba ninguna capa
  waybar viva. Lo bueno es relanzar (`Bar.supervisar()`), con freno: 5 intentos
  en 60 s y luego rendirse **avisando**, que si no es un bucle de procesos a 10
  Hz. Lo vigila `tests/unidad/barras-supervisor.sh`.
- **Una waybar hija del demonio que él ya no lleva apuntada deja la barra
  puesta para siempre** (2026-10-20, en la PC). Una barra de arriba de las
  05:13 seguía viva sin que `self.proc` la nombrara: en `top`, sin recibir un
  toggle, o sea «la barra ya no se oculta al abrir una app». Y atascaba al
  realineo: sus superficies y las de la nueva quedaban en niveles distintos,
  `realinear()` relanzaba cada 5 s y solo mataba la apuntada. No moría por
  señal ignorada (cae con SIGTERM normal): el demonio nunca se la mandó, y no
  se averiguó qué camino la soltó. `relanzar()` barre ahora por PPID y ruta de
  config (`hijos_con_config`) a cualquier otra con la misma config. Se ve con
  `pgrep -af 'waybar -c'`: más de una por config es esto. Lo vigila
  `tests/unidad/barras-supervisor.sh`.
- **`waybar-autohide.py --reiniciar` NO es un comando que termina: SE CONVIERTE
  en el demonio.** Mata al que hubiera (`matar_otros()`) y sigue con el bucle
  principal en primer plano, o sea que está pensado para un `exec` de un bind y
  no para un shell que espera a que acabe. Lanzarlo y esperar deja el terminal
  colgado, y cuando algo lo mata por tiempo, su `cleanup()` **se lleva las cuatro
  waybar y borra el FIFO**: escritorio sin barra y sin dock, exactamente el
  estado que el supervisor existe para evitar. Pasó el 2026-08-05. Para
  recuperarlo, como lo levanta el arranque de la sesión:
  `setsid nohup hypr/scripts/waybar-autohide.py >/dev/null 2>&1 </dev/null &`.
  Y para probar un cambio de config sin esto, el camino es el bind `SUPER+SHIFT+C`
  o mandarle `reload` por el FIFO.
- **La ruta de un sensor hwmon NO se versiona, y su `hwmonN` no vale como ruta.**
  Dos trampas en una. La primera: `waybar/config.jsonc` llevaba escrita a mano
  `"hwmon-path-abs": "/sys/devices/pci0000:00/0000:00:18.3/hwmon"`, que es el
  k10temp del Ryzen del autor; en su propio portátil (Intel, `coretemp`) esa ruta
  no existe y el módulo no leía nada. Cada familia de CPU nombra su sensor de
  otra forma. Lo averigua `lib/sensores.py` y lo escribe `instalar.sh` en
  `local.jsonc`, que no se versiona. La segunda: **el número de
  `/sys/class/hwmon/hwmonN` se reparte por orden de arranque de los módulos del
  kernel y cambia entre reinicios** — usarlo haría que un día la barra enseñara
  la temperatura de la batería. Lo estable es la ruta del dispositivo a la que
  apunta el enlace (`realpath`, y luego la carpeta padre). Y dentro, la entrada
  del encapsulado (`Tctl`, `Tdie`, `Package id 0`), nunca la de un núcleo suelto.
- **`/etc/vconsole.conf` dice con qué teclado se INSTALÓ, no cuál hay enchufado.**
  Es la fuente buena para la distribución **en un portátil** —quien contestó esa
  pregunta estaba tecleando en el teclado interno— y una fuente **falsa en un
  sobremesa**: el de la PC del autor pone `XKBLAYOUT=latam` y su teclado es un
  ANSI us, porque eligió latam al instalar y cambió de teclado después. Por eso
  `perfil_teclado()` la mira solo si el chasis es un portátil. Si algún día se
  «arregla» esa asimetría creyendo que es un descuido, se arregla el portátil y
  se rompe la PC. Y el síntoma no avisa: las teclas simplemente dejan de dar lo
  que tienen serigrafiado.
- **Ningún teclado dice si es latam o us, y por eso `teclados.py` PREGUNTA.**
  `bCountryCode` del HID contesta «Not supported» en los dos equipos. Lo que sí
  se mide (2026-10-20): `hyprctl eval 'hl.device({ name = ..., kb_layout = ... })'`
  cambia ESE teclado en caliente y hereda `kb_options` del bloque global si no
  lo nombra; un `reload` lo deshace, y por eso `lua/teclados.lua` lo relee. El
  nombre de Hyprland es el del kernel en minúsculas con los espacios a guiones
  (`USB OPTICAL MOUSE  Keyboard` → `usb-optical-mouse--keyboard`). Y **un ratón
  puede anunciar todas las letras** (ese mismo, en la laptop): «tiene la fila
  QWERTY» no basta para llamarlo teclado; se pregunta por APARATO
  (bus:fabricante:producto), no por nombre, y la tarjeta tiene «No es un
  teclado».
- **Un `device {}` de Hyprland arregla UN teclado, no «el teclado».** El perfil
  de portátil devolvía el Ctrl derecho con
  `device { name = at-translated-set-2-keyboard }`, y eso dejaba fuera a todo lo
  demás: cualquier teclado USB enchufado al portátil seguía con `lv3:switch`, y
  también los pseudo-teclados `video-bus`, `power-button` e
  `ideapad-extra-buttons` (se ven en `hyprctl devices`). Si lo que quieres vale
  para todos, va en el bloque `input {}` global — y desde `$conf_maquina`, que
  es el último `source`, se puede: en hyprlang gana el último que habla.
- **No raspes JSON con `sed`.** `instalar.sh` sacaba el motivo de la detección
  con `sed -n 's/.*"motivo": ...'`, y en cuanto `maquina.py --json` creció con
  el perfil de teclado —que trae su propio `motivo`— el patrón casó DOS veces y
  la línea del instalador salió partida en dos. Se añade un verbo a la CLI
  (`maquina.py motivo`) y se pregunta.
- **Un toggle perdido invierte las barras para siempre.** waybar solo ofrece
  SIGUSR1 (alternar), así que un estado *recordado* que se desvíe una vez deja
  las barras al revés: puestas con apps abiertas y escondidas con el escritorio
  vacío. Pasaba al desbloquear la pantalla: `recomponer()` manda `unlock` —que
  relanza waybar— y vuelve al escritorio con ventanas **en el mismo instante**,
  así que la señal de ocultar salía cuando waybar aún no tenía superficie y se
  perdía. En el sobremesa waybar arrancaba a tiempo y por eso allí no se veía;
  en la laptop se reprodujo 3 de 3. Por eso `update()` lee la capa REAL con
  `j/layers` (`top` = puesta, `bottom` = escondida) en vez de recordarla: si una
  señal se pierde, el ciclo siguiente lo corrige solo. **No vuelvas a un estado
  recordado**, por barato que parezca.
- **En hyprlock, `halign` centra en la PANTALLA, no en lo que tú creas.** Para
  poner el título dentro de la banda izquierda del bloqueo no vale `halign =
  center` a secas: eso lo centra en el monitor. Y `halign = left` con una x fija
  tampoco, porque entonces la x es el **borde izquierdo** del texto y para
  centrarlo habría que saber cuánto mide — y eso cambia con la fuente, con el
  idioma y con los kanji. Lo que funciona es `halign = center` con un
  desplazamiento **negativo** hasta el centro de la banda, que es
  independiente del ancho del texto. Ese número **depende del monitor** (es la
  diferencia entre dos centros), así que lo calcula `lib/pantalla.py` y no se
  escribe a mano: en el sobremesa y en el portátil no vale el mismo.
- **Y `px()` tiene un SUELO, así que en una pantalla estrecha devuelve más de lo
  que cabe.** `FACTOR_MIN = 0.62` existe para que el reloj no quede ilegible,
  pero eso significa que un ancho escalado puede salirse. Medido en el Hyprland
  anidado con una salida de 351 px: la banda del bloqueo salía de 409 —se comía
  la pantalla entera— y el desplazamiento de arriba se volvía **positivo**, o sea
  que el título se iba a la derecha en vez de centrarse. **No falla nada**: se
  dibuja igual, solo que al revés. Todo ancho que salga de `px()` y tenga que
  caber en la pantalla necesita su tope contra el ancho real
  (`min(px(...), int(ancho * 0.42))`). Lo vigila `tests/unidad/pantalla.sh` contra
  cinco resoluciones, la minúscula incluida.
- **Un `.desktop`, una fuente o un color escritos a mano son una copia que se
  separa sola.** `lock-info.sh` emite marcado Pango, que no entiende los
  `$amatista` de hyprlang, así que la tentación es copiar el hex. Sería la cuarta
  copia de la paleta —existiendo `gen-colores.py` justo para evitarlo— y quien
  clonara el repo con su propio tono se encontraría el violeta del autor en la
  fila de datos. Se leen de `hypr/conf/colores.conf` en caliente, recortando el
  alfa (`rgba(b16cffff)` → `#b16cff`), con los de fábrica como respaldo para que
  un equipo a medio instalar no se quede sin fila. Lo comprueba
  `tests/unidad/lock-info.sh` dándole una paleta verde imposible de confundir.
- **Y hyprlang SÍ sustituye variables dentro del marcado Pango — no hacía falta
  copiar el hex.** `placeholder_text` y `fail_text` de `hyprlock.conf` llevaban
  el color escrito a mano porque Pango no entiende `rgba(8a7aa8ff)`, y se dio
  por hecho que no había alternativa. **Medido en un anidado**: se pintó un
  placeholder de verde puro por variable y salió verde. Lo que hacía falta era
  la paleta en el formato de Pango, y eso lo genera `gen-colores.py` en
  `hypr/conf/colores-pango.conf` (`$pango_tenue = ##8a7aa8`), que `hyprlock.conf`
  hace `source`. **La doble almohadilla no es una errata**: en hyprlang `#` abre
  un comentario, así que un color literal se escapa con `##` y lo que llega a
  Pango es `#8a7aa8`. Con una sola, la variable queda **vacía** y el `<span>`
  sale sin color — sin un solo error.
- **Un color copiado no falla nunca: se dibuja igual, del tono de otro.** Y por
  eso hay que vigilarlo con una prueba y no con la memoria. Cuando se escribió
  `tests/unidad/paleta-bloqueo.sh` ya había **dos** copias separadas de la
  paleta, las dos invisibles: `placeholder_text` ponía `#8b86a3` cuando `$tenue`
  es `#8a7aa8`, y el velo más dos sombras usaban `090312`, que no es de nadie
  (lo parecido es `$abismo`, `0d0418`). Para quien clona el repo es lo que
  duele: se pone su color, y la pantalla de bloqueo se le queda a medias con el
  violeta del autor. Los literales en `hyprlock.conf` son **inevitables**
  —hyprlang no deriva un alfa de una variable, así que una sombra al 55% hay que
  escribirla `rgba(b16cff8c)`—, pero lo que sí se puede exigir es que **la parte
  RGB de cada literal sea la de algún color de la paleta**; el alfa es libre. Eso
  es lo que comprueba la prueba, y **falla 7 de 9 contra el código anterior**,
  listando fichero, línea y color.
- **Una capa de Wayland NO desaparece cuando muere su proceso: se desvanece, y
  grim la retrata.** Es lo que metía un recuadro violeta dentro de las capturas
  de `SUPER+S` (2026-09-23): al soltar el ratón slurp termina, pero Hyprland
  apaga su capa con `fadeLayersOut` y eso dura **90-125 ms** — medido con un
  cliente de gtk-layer-shell que crea la misma capa (`namespace: selection`) y
  sale solo, muestreando con `grim -g "0,0 40x40" -t ppm -` cada 30 ms. En la
  captura del usuario el borde estaba al 42 % de opacidad, o sea a mitad de la
  transición. **`hyprctl layers` no sirve de señal**: deja de listarla a los
  ~10 ms, mucho antes de que deje de verse. Y en 0.56 no hay regla por capa que
  lo evite: `noanim` da `invalid field type` (con valor y sin él) y
  `animation none` se acepta pero solo quita el deslizamiento. Lo que queda es
  esperar un plazo fijo, y dejarlo escrito por qué.
- **Antes de perseguir un artefacto en una imagen, descarta que sea contenido.**
  En esa misma captura había una línea vertical sospechosa que era el separador
  de paneles de WhatsApp. Lo que distingue a un artefacto de una capa es que el
  MISMO alfa sobre un color cuadre en zonas de contenido distinto: allí el tinte
  era `#b16cff` al 7,2 % y encajaba igual en un fondo plano gris y en una
  burbuja verde. Eso ya no puede ser contenido.
- **El `controller` del modulo bluetooth de waybar NO sirve para simular «no hay
  adaptador»**: si el alias no existe, waybar coge cualquier controlador, asi que
  la barra se ve igual y la prueba da un falso verde (pasó el 2026-09-23). Para
  probar de verdad lo que ve quien no tiene Bluetooth hay que darle un BlueZ sin
  adaptador: `tests/anidado.sh` + `dbus-run-session` apuntando
  `DBUS_SYSTEM_BUS_ADDRESS` al bus privado donde sirve
  `tests/lib/bluez_falso.py servir <json> --sin-adaptador`. Asi se midio que el
  modulo desaparece y el resto de la barra queda intacto.
- **waybar se traga el stderr de los `on-click`.** Un fallo ahí no deja rastro en
  el journal; por eso los lanzadores notifican.
- **Un SVG que empieza por un comentario no es una imagen para gdk-pixbuf.** El
  icono de CeliuzPaper llevaba su explicación entre la declaración XML y el
  `<svg>`, y el olfateo de formato de gdk-pixbuf —que solo admite la declaración
  por delante— se plantaba con *«Couldn't recognize the image file format»*. El
  fichero estaba, el enlace en `~/.local/share/icons/hicolor/scalable/apps`
  estaba, `dock-icons.css` apuntaba bien: lo único que fallaba era el primer
  byte. Y el síntoma no se parece a un fichero ilegible, porque el dock los carga
  por `background-image` y una imagen que no carga no es un error, es un botón
  **vacío**: la app quedaba en el dock como un hueco que solo se distinguía por
  el tooltip. Los iconos del sistema (`kitty.svg`, `org.kde.dolphin.svg`) no lo
  sufren porque empiezan directamente por `<svg`. **Un icono del repo empieza por
  `<svg`, y lo que haya que contar se cuenta dentro.** Se comprueba en un
  segundo, y conviene hacerlo al añadir cualquiera:
  ```sh
  python3 -c 'import gi; gi.require_version("GdkPixbuf","2.0")
  from gi.repository import GdkPixbuf
  GdkPixbuf.Pixbuf.new_from_file_at_size("ruta.svg", 48, 48)'
  ```
- **`hyprland/workspaces` marca los workspaces VACÍOS (`.empty`), no los llenos.**
  `style.css` llevaba una regla `#workspaces button.occupied` que no pintó nunca
  nada: `occupied` está en el binario de waybar, pero es del módulo de sway. O
  sea que un workspace con ventanas se veía exactamente igual que uno vacío.
  Con números apenas se notaba —el número seguía ahí—, pero al pasar a puntos el
  módulo se quedaba diciendo la mitad de lo que tiene que decir. Comprobado
  pintando `.empty` de rojo con tres workspaces ocupados de siete: se
  encendieron los cuatro vacíos y ninguno más. **Lo encendido va como caso base
  y `.empty` como excepción**, que además degrada del lado bueno: si waybar
  renombra la clase, se quedan todos los puntos encendidos en vez de todos
  apagados. La lección general, que vale para cualquier módulo: **una regla CSS
  que no casa no da ningún error**, así que un nombre de clase inventado se ve
  igual que uno correcto cuyo estado no se da nunca. Píntala de rojo y provoca
  el estado antes de creerte que funciona.
- **Y en el CSS de GTK, `min-height` es un SUELO y no hay techo.** Los puntos de
  los workspaces no bajaban de 18px por mucho `min-height: 10px`. No era del
  botón sino de su **etiqueta**, y el `font-size: 0` del botón no le llega:
  el selector `*` del principio de `style.css` le pone 14px a TODOS los widgets
  *directamente*, y eso gana sobre lo que la etiqueta herede de su padre. Una
  etiqueta vacía no ocupa ancho pero sí el alto de línea de su fuente. Hace
  falta una regla propia, `#workspaces button label`. Se mide sin adivinar:
  subes el margen vertical a un valor grande y lees el alto real de la capa con
  `hyprctl layers` — lo que sobre de la cuenta es el alto natural del botón.
- **ffmpeg elige el formato de salida POR LA EXTENSIÓN.** Un temporal llamado
  `fondo.jpg.nuevo` termina en `.nuevo` y ffmpeg responde *«Unable to choose an
  output format»* sin escribir nada. La extensión real va **al final**:
  `fondo.nuevo.jpg`. Ha mordido **dos veces** en este repo —la pantalla de
  bloqueo (`lock-bg.tmp.jpg`) y el fondo del login—, y las dos veces con el
  stderr silenciado, así que el síntoma fue «no pasa nada».
- **Para que un servicio del sistema lea un fichero tuyo, carpeta compartida con
  setgid — no aflojes los permisos de `$HOME` ni pongas un NOPASSWD.** El
  greeter de SDDM corre como el usuario `sddm` y no puede entrar en `/home/tu`
  (está a 700). La solución del repo es `/var/lib/sddm-celiuz` en modo **2750**,
  de tu usuario y del grupo del servicio: **el setgid hace que lo que crees
  dentro nazca con ese grupo**, y con eso el servicio lee y tú escribes sin
  privilegios. Sin el setgid los ficheros nacen con TU grupo y el servicio se
  encuentra un permiso denegado que no verás por ningún lado. Se monta una sola
  vez desde `instalar.sh --sddm`; después, cero sudo.
- **mako se traga igual los errores de `on-notify`.** Si el comando del sonido
  falla, no sale por ningún lado: te quedas sin sonido y sin nada que mirar. Por
  eso `hypr/scripts/sonido-notificacion.sh` tiene `--revisar`, y por eso no se
  cablea el reproductor ni el fichero como sugiere el manual de mako.
- **`on-notify` SE DISPARA con `invisible=1`.** O sea que el modo «no molestar»
  esconde la notificación pero **ejecuta el comando igual**: sin más, el modo
  silencioso sonaría en cada aviso, que es lo peor de los dos mundos porque
  además no ves qué llegó. La sección `[mode=no-molestar]` tiene que anularlo
  con `on-notify=none` — eso sí funciona. Las dos cosas están comprobadas.
- **Traer los canales con firma con la sesión abierta deja un `mpvpaper`
  huérfano, y nadie lo recoge jamás.** Los demonios se reconocen por la firma
  que llevan en la línea de comandos (`--input-ipc-server=…<firma>.sock`); el
  que ya estaba corriendo lleva el nombre viejo, así que el código nuevo **no lo
  ve** y `wallpaper.sh` levanta otro al lado. Se queda un mpvpaper de más
  gastando GPU —el de la sesión del autor iba por **1 GB de RSS**— hasta cerrar
  sesión. Pasó al actualizar la PC el 2026-08-08. Se limpia matando por PID el
  que tenga el socket sin firma y borrando los canales viejos
  (`mpvpaper.sock`, `wallpaper-pause.fifo`). Cerrar sesión y volver a entrar
  también vale, y es lo más corto.
- **Congelar una app hace que el COMPOSITOR la acuse de colgada.** Hyprland 0.56
  vigila que cada ventana conteste a su ping y, a los `misc:anr_missed_pings`
  fallos (5 de fábrica), dibuja «{title} - {class} no responde» con «Esperar» y
  «Forzar cierre». Como el bloqueo congela apps *a propósito*, salía ese diálogo
  detrás de la pantalla de bloqueo —visible porque el `xray` enseña lo de
  debajo—, acusando a una app que habíamos parado nosotros dos líneas antes.
  **Lo pinta Hyprland, no la app**: no sale en `hyprctl clients`, no es un
  proceso aparte (`pgrep hyprland-dialog` no encuentra nada) y no se quita
  cerrando ventanas ni saltando a un escritorio vacío. Buscarlo por ahí es
  perder la tarde — lo delata que los textos están **traducidos**, y las
  ventanas de una app no las traduce el compositor. `lock.sh` apaga
  `misc:enable_anr_dialog` antes de congelar y lo devuelve tras descongelar; el
  orden lo vigila `tests/e2e/bloqueo.sh`.
- **El id de una notificación NO está en la llamada `Notify`: viene en la
  respuesta.** Quien espíe el bus tiene que emparejar el `reply_serial` de la
  respuesta con el `serial` de la llamada, o no hay forma de saber a qué aviso se
  refiere un `NotificationClosed` ni un `ActionInvoked`. Lo usa
  `hypr/scripts/avisos.py`.
- **Espiar el bus con una regla ancha te trae TODO el tráfico de la sesión.** Un
  `type='method_return'` a secas recoge gsettings, systemd y los portales, y el
  proceso se pasa el día despertándose para nada. La regla buena lleva remitente:
  `type='method_return',sender='org.freedesktop.Notifications'` — el bus resuelve
  el nombre conocido solo. Medido: con ella, 16 mensajes en 9 s.
- **Una conexión de D-Bus que llama a `BecomeMonitor` ya no puede hablar**, solo
  escuchar. Hay que abrirle una conexión privada
  (`Gio.DBusConnection.new_for_address_sync`) y no la compartida de
  `Gio.bus_get_sync`, o se queda muda para el resto del proceso.
- **El `Blocked` de BlueZ solo rechaza las conexiones que pide EL APARATO.** Una
  pedida desde este lado (`bluetoothctl connect`, `Device1.Connect`, bluetui) se
  pone a buscarlo igual: medido el 2026-09-21 con unos TWS bloqueados, acabó en
  `br-connection-page-timeout` y no en un rechazo. Por eso el cerrojo de
  `hypr/scripts/bluetooth.py` es de dos capas —bloquear de antemano y echar al
  que se cuele—, y quitar cualquiera de las dos lo rompe por una puerta.
- **Y `Blocked` se escribe en disco** (`/var/lib/bluetooth`), así que sobrevive a
  reinicios y a la muerte de quien lo puso. Quien bloquee algo **apunta qué
  bloqueó** (`~/.local/state/celiuz/bluetooth.json`) y **solo desbloquea lo
  suyo**: el usuario puede tener aparatos bloqueados a mano, y «desbloquear todo
  al arrancar» se los soltaría. Por la misma razón el demonio va como unidad
  transitoria de `systemd-run` con `Restart=on-failure` y `PartOf` la sesión, y
  no con un `exec-once` a pelo: si muere, alguien tiene que volver a repasar.
- **«Lo desconectó el usuario» se PREGUNTA, no se deduce.** BlueZ (5.7x en
  adelante) manda `Device1.Disconnected(motivo, mensaje)` con
  `org.bluez.Reason.Local/Remote/Timeout/Suspend…`. Llega junto al cambio de
  `Connected` y **no se ha medido en qué orden**, así que no conviene contar con
  ninguno: nada que dependa del motivo se decide en el mismo ciclo en que llega
  el `Connected: false` (el demonio espera 1 s antes de volver a llamar).
- **`Pair` con la búsqueda en marcha FALLA, y no dice por qué.** Medido el
  2026-10-19 con unos TWS en el portátil (Realtek `0bda:c024`, la misma radio
  que el wifi): `pair` durante un `scan on` dio
  `org.bluez.Error.ConnectionAttemptFailed`, y el mismo aparato se conectó en
  cuanto se paró la búsqueda. Por eso `bluetooth-panel.py` para de buscar,
  empareja, conecta y vuelve a buscar; el BlueZ falso imita el fallo, y
  `tests/e2e/bluetooth-panel.sh` falla 6 de 31 si se quita la parada.
- **Unos auriculares que «dejan de conectarse» pueden haber cambiado de
  DIRECCIÓN.** El síntoma del 2026-10-19: `br-connection-page-timeout` cada
  minuto en `journalctl --user -u celiuz-bluetooth`, con el adaptador y el
  servicio bien. Los dos TWS emparejados ya no aparecían al buscar y había un
  «TWS» con otra MAC, sin emparejar, a -48 dBm (se habían reiniciado o eran
  otros). Se arregla emparejando el nuevo. Para mirar qué hay cerca desde un
  script, `bluetoothctl --timeout N scan on` **no imprime los aparatos**: se
  busca y se lee `GetManagedObjects` (o `bluetooth-panel.py --ver`).
- **Recién emparejado y con otros auriculares puestos, conectar a secas no
  basta**: el demonio bloquea al nuevo en cuanto ve `Paired`, y si entra lo echa
  por el cerrojo. El panel hace como «Usar este»: suelta el que había y conecta.
  Y el demonio decía «No se conectó X, desconéctalo primero» al echar a uno que
  había llamado **él mismo** (`_conectando` se vacía al llegar la respuesta,
  antes de la pasada que echa); ahora recuerda sus llamadas recientes (`_mios`).
- **Una capa de gtk-layer-shell toma el alto MÍNIMO de lo que lleva**, y el de
  un `Gtk.ScrolledWindow` es casi cero: la lista del panel salía aplastada a
  una raya. El alto se fija a mano tras cada repintado (`_ajustar_alto`), y en
  ese orden: soltar el máximo, poner el mínimo, poner el máximo — GTK no admite
  un mínimo mayor que el máximo vigente y lo dice con un `Gtk-CRITICAL`.
- **Un `* { color: ... }` en un CSS de aplicación DESTAPA la «I» de los
  `Gtk.Switch`.** adw-gtk3 la esconde con `switch image { color: transparent }`,
  y un proveedor con más prioridad gana aunque su selector sea menos
  específico. Quien ponga color a todo tiene que volver a esconderla.

- **Los paneles que cuelgan de la barra comparten base: `lib/panel_capa.py`**
  (la capa, colgar del puntero en la pantalla donde esté, el alto medido de la
  lista, cerrarse al alejar el puntero salvo `ocupado()`, el interruptor de
  abrir/cerrar y el `hold` de las barras) **y `lib/panel_estilo.py`** (el CSS,
  sin GTK, entero de la paleta). Hoy los usan `bluetooth-panel.py`,
  `wifi-panel.py`, `calendar-panel.py` y `sonido-panel.py`. Un panel nuevo hereda de `PanelCapa`;
  no se copia. **Y se excluyen**: abrir uno cierra los otros (`PANELES`, un
  panel nuevo se añade ahí). `_cerrar_los_otros()` ESPERA a que el viejo salga:
  su `release` a la barra tiene que llegar antes que el `hold` del nuevo,
  porque el demonio guarda un sí/no y no una cuenta. Y antes de mandar SIGTERM
  a un pid guardado se mira su `/proc/<pid>/cmdline`: un `.pid` viejo puede
  apuntar a otro proceso. Lo vigila `tests/unidad/paneles-exclusivos.sh`.
- **La ubicación del panel del reloj tiene reglas de privacidad que pidió el
  usuario, y no son un detalle**: se pide solo al abrir el panel, una vez por
  red (resumen sha256 del UUID de la conexión, no su nombre), redondeada a
  0,1° antes de guardarla y de mandarla a Open-Meteo, solo la última (0600), y
  con modos sin ninguna pregunta (`zona`, fija, `clima = no`). Todo pasa por
  `clima.pedir()`, la única puerta a internet del módulo, que es lo que
  sustituye `tests/unidad/reloj-panel.sh`. Si añades algo que salga a la red
  desde un panel, que pase por ahí y que la prueba lo cuente.
- **`nmcli -t` escapa `:` y `\` con una barra** (un SSID puede llevar dos
  puntos), así que un `split(":")` parte mal; `wifi-panel.partir()` lo hace
  bien. Y se llama con `LC_ALL=C`: en español cambian las palabras de estado.
- **`nmcli device wifi connect SSID password XXX` deja la contraseña en
  `/proc/<pid>/cmdline`**, que puede leer cualquier usuario del equipo. El panel
  conecta las redes nuevas por D-Bus (`AddAndActivateConnection2`) con
  `persist=memory`: si conecta, `Save`; si no, `Delete`, y una contraseña mal
  escrita no deja perfiles a medias. Lo mismo con el QR: `qrencode` lee de
  stdin. Lo vigila `tests/e2e/wifi-panel.sh`, que mira la línea de órdenes de
  todos los procesos mientras conecta (contra un NetworkManager falso,
  `tests/lib/nm_falso.py`).
- **Desconectar es `nmcli connection down`, no `device disconnect`**: el
  segundo deja la tarjeta sin conectarse sola a nada hasta que alguien la
  conecte a mano.

- **Con EasyEffects, cambiar de salida es cambiar la PREDETERMINADA**: las apps
  suenan por su sink virtual y él manda lo procesado a la predeterminada, así
  que mover una app en pavucontrol no dura (la vuelve a coger). Lo hace el
  panel de sonido (`sonido-panel.py`, clic en el volumen de la barra; la
  lógica en `lib/sonido_salidas.py`). Y unos audífonos Bluetooth pueden estar
  conectados y NO aceptar el audio: el nodo pasa a `error` y el diario de
  wireplumber dice «Failure in Bluetooth audio transport» (2026-12-06, igual
  con AAC que con SBC); no se oye nada y nadie lo dice. El panel lo vigila
  unos segundos tras cambiar y vuelve a la salida de antes. Lo vigila
  `tests/unidad/sonido-panel.sh`.
- **`@DEFAULT_AUDIO_SINK@` NO es «lo que estás oyendo».** Si la
  predeterminada se fijó a mano alguna vez (`default.configured.audio.sink` en
  `~/.local/state/wireplumber/default-nodes`), WirePlumber la mantiene al
  conectar unos auriculares Bluetooth, pero manda la música a los auriculares
  porque recuerda dónde iba cada app. Medido el 2026-10-19 en el portátil: las
  teclas dejaban los altavoces a 0 y Brave seguía al 100 % en los TWS; en la PC
  el usuario vio lo mismo con Ctrl+RePag. `osd.sh` pregunta a
  `lib/sonido.py salida`, que sigue los enlaces de PipeWire de los flujos en
  marcha, y solo si no sabe usa la predeterminada. Lo vigila `tests/unidad/osd.sh`
  (falla 3 de 33 contra el script anterior).

- **Las hints de una notificación pueden traer el icono en crudo** (`image-data`,
  un array de píxeles). Guardarlas enteras son cientos de KB por aviso, y el
  registro vive en `$XDG_RUNTIME_DIR`, que es el mismo tmpfs donde está el fifo
  de las barras. Filtra a escalares.
- **`makoctl history -j` existe desde mako 1.11 y NO vale como historial**: no
  trae marca de tiempo, es un búfer en memoria de 5 (`max-history`) que muere con
  mako, y `restore` **saca** cosas de él porque es una pila de deshacer. Antes de
  «simplificar» `avisos.py` para que tire de ahí, léete su cabecera.
- **`uwsm app -- inexistente` sale con 1 y notifica**, no falla en silencio. Si lo
  mides con `| head`, el `$?` que ves es el de `head`, no el de uwsm.
- **`fc-list | grep -q` con `set -o pipefail` da falso negativo**: `grep -q` cierra
  la tubería, `fc-list` muere por SIGPIPE y el pipeline devuelve fallo aunque
  hubiera coincidencia. Guarda la salida en una variable.
- **`pkill -f 'wallpaper-pause.py'` puede matar al propio shell** que lo lanza, si
  su línea de comandos contiene esa ruta. Mata por PID. Le pasaba al atajo
  `SUPER+SHIFT+C`, que por eso ahora usa `waybar-autohide.py --reiniciar`.
- **git borra los ficheros ignorados si vienen de un commit anterior.** Al
  cambiar a una rama donde `waybar/dock-apps.json` todavía estaba versionado,
  git lo sobrescribe con la versión del repo sin avisar (es "ignorado", no
  "sin seguimiento"); y al volver, lo borra del disco. Con él se va el dock del
  equipo. **Cópialos aparte antes de cualquier `checkout`, `merge`, `pull` o
  `stash` que cruce el commit `ef7a528`.** Pasó de verdad el 2026-08-01, en la
  laptop, después de haberlo documentado como riesgo para la otra máquina.
- **`$XDG_RUNTIME_DIR` es del USUARIO, no de la sesión.** Es la trampa que estuvo
  detrás del enredo de las barras, y se repite con cualquier cosa que pongas ahí:
  esa carpeta sobrevive a cerrar sesión y la comparten **todas** tus sesiones
  gráficas a la vez. Los dos FIFO de órdenes se llamaban `waybar-autohide.fifo` y
  `wallpaper-pause.fifo` a secas, así que dos sesiones de Hyprland vivas —dos
  TTY, un cambio rápido de usuario— se los robaban en bucle (cada demonio rehace
  el suyo cuando ve que no es el suyo) y un `SUPER+C` acababa donde le tocara.
  Lo grave no era el atajo: era el `lock`/`unlock` de la pantalla de bloqueo.
  **Todo lo que sea de una sesión lleva la firma en el nombre**
  (`waybar-autohide.<firma>.fifo`), y quién la calcula es `lib/canales.py` — con
  su gemelo `lib/canales.sh`, porque `lock.sh` corre en cada bloqueo y no puede
  pagar un arranque de python. Las dos copias las compara `tests/unidad/canales.sh`.
  Sin firma (a mano desde un TTY) se usa el único canal si hay uno solo, y **no se
  adivina si hay varios**: acertar la sesión equivocada es peor que no hacer nada.
- **`pkill -x <programa>` no distingue de qué sesión es cada proceso, y por eso
  ya no se usa en ningún sitio del repo.** Era lo que mataba `mpvpaper` (cuatro
  sitios), el demonio del fondo, y lo que contaba hyprlocks. Con dos sesiones
  vivas del mismo usuario, una se llevaba por delante el fondo de la otra; y
  `pgrep -x hyprlock` hacía que **`lock.sh` saliera sin bloquear nada** si había
  otra sesión bloqueada — o sea que pedir el bloqueo te dejaba la pantalla
  abierta, el peor modo de fallo que puede tener ese fichero. Ahora se pregunta
  a `/proc` con `pids_de_esta_sesion` / `pids_con_marca` (`lib/canales.sh`).
- **Y la regla que hace segura esa sustitución: SIN FIRMA NO SE RECLAMA NADA.**
  La tentación al escribir el filtro es «si no hay `HYPRLAND_INSTANCE_SIGNATURE`,
  no filtres», y eso reconstruye el `pkill -x` exacto: cualquier sitio sin la
  variable —un TTY, un script, **las propias pruebas**— pasa a matar los procesos
  de todas tus sesiones. No es hipotético: con esa versión,
  `pids_de_esta_sesion mpvpaper` desde el entorno de pruebas devolvía el mpvpaper
  **real** del usuario. Mejor no reclamar nada que reclamarlo todo — y el lado
  seguro cae solo para quien llama (lock.sh acaba bloqueando, wallpaper.sh acaba
  lanzando demonio). Lo vigila `tests/unidad/canales.sh`.
- **A `mpvpaper` se le reconoce por la ruta de su socket, no por el entorno.** Su
  `--input-ipc-server` sale en la línea de comandos y ya lleva la firma dentro,
  así que el propio proceso dice de qué sesión es. Más exacto que mirar el
  entorno y sin el modo de fallo de arriba: sin firma la ruta es la de
  `sin-sesion`, que no la lleva ningún mpvpaper vivo.
- **Un `source` que falla NO corta un script de bash.** `wallpaper.sh` y
  `lock.sh` cargan `lib/canales.sh`; sin esa comprobación seguían corriendo sin
  las funciones y volvían a matar por nombre —o se quedaban sin saber a quién
  hablarle— **sin un solo error**. Los dos se plantan ahora con un mensaje. Lo
  destapó `tests/e2e/fondo.sh`: copiaba `wallpaper.sh` a un temporal **sin
  `lib/`**, así que llevaba tiempo midiendo un script capado, en verde.
- **Y el orden de las redirecciones importa al leer `/proc`.**
  `read -r x < "$d/comm" 2>/dev/null` **no** silencia nada: bash las procesa de
  izquierda a derecha, así que cuando el proceso desaparece entre el glob y la
  lectura —pasa constantemente— el error sale por la terminal igual. El
  `2>/dev/null` va **delante**: `read -r x 2>/dev/null < "$d/comm"`.
- **«¿Salió texto?» no es «¿fue bien?», y un `$?` puesto una línea tarde mide
  otra cosa.** El resumen de `lib/pantalla.py` llevaba dos sesiones reventando
  con un `KeyError: 'lock_tarjeta_w'` —la tarjeta del bloqueo pasó a ser columna
  y esa medida dejó de generarse— **con las 18 pruebas en verde y `--revisar`
  diciendo «sin pendientes»**. Lo tapaban tres cosas a la vez, y cada una por su
  cuenta era inofensiva:
  1. `instalar.sh` hacía `resumen=$(pantalla.py 2>/dev/null)` y decidía con
     `[ -z "$resumen" ]`. Pero un fallo **a media impresión** deja la variable
     con lo ya escrito, o sea **no vacía**: el aviso no saltaba y la sección 7
     salía cortada por la mitad sin que nadie lo notara.
  2. La prueba comprobaba `afirmar "no revienta" test $? -eq 0` **detrás de otro
     `afirmar`**, así que medía el código de salida del `afirmar` anterior y no
     el del programa. Lo bueno es guardarlo en la misma línea:
     `salida="$(prog 2>&1)"; codigo=$?`.
  3. Y la otra comprobación de esa prueba, `test -n "$salida"` sobre una captura
     con `2>&1`, salía en verde **precisamente porque** el traceback llenaba la
     variable. Una afirmación que el fallo hace pasar es peor que no tenerla.
  La lección general: **una prueba que solo mira la salida estándar da por bueno
  cualquier fallo que escriba algo antes de morir.** Si ejecutas un programa,
  comprueba su código de salida y exige el stderr vacío. Y ojo con el reparto de
  consumidores: `medidas()` estaba cubierto porque lo usa el escritorio, pero la
  CLI que pide esas mismas claves **una a una por su nombre** no la ejecutaba
  nadie, y ahí es donde vivía el fallo. Ahora `_medida()` degrada a `?` para que
  a quien clone el repo no se le lleve por delante toda la sección, y
  `tests/unidad/pantalla.sh` falla si aparece un solo `?`.
- **Si desaparece el FIFO de órdenes de las barras, el escritorio se
  queda medio mudo**: seis piezas mandan órdenes por ahí (las dos
  líneas-tirador, `SUPER+C`, el panel de calendario, el gestor del dock y la
  pantalla de bloqueo) y `echo x > ruta-sin-fifo` **crea un fichero normal y
  sale con 0**, así que todas fallan calladas. El demonio ahora lo rehace solo
  cada segundo; para diagnosticarlo,
  `ls -l /proc/<pid>/fd` marca `(deleted)` el descriptor huérfano.
- **Un demonio que sobrevive a SU Hyprland es peor que no tener ninguno**, y el
  síntoma no se parece en nada a la causa. `wallpaper-pause.py` nace con
  `setsid` y fija su instancia al arrancar, así que un compositor muerto lo deja
  girando contra un socket que ya no contesta. Y estorba: `wallpaper.sh`
  pregunta «¿hay demonio?» con un `pgrep` **por nombre**, el zombi contesta que
  sí, y la sesión viva se queda sin nadie que pause el fondo — encima el FIFO de
  órdenes también es suyo, así que los `hold` y `release` del bloqueo y de
  CeliuzPaper se los traga sin leerlos. Lo que se ve es un demonio que parece ir
  al revés: el vídeo corriendo con ventanas encima, y quieto en el bloqueo.
  Ya no puede pasar —tras `ABANDONO` segundos sin poder hablar con Hyprland el
  demonio se va solo, y `tests/unidad/fondo-huerfano.sh` lo vigila—, pero el
  diagnóstico vale para cualquier otro: mira
  `tr '\0' '\n' < /proc/<pid>/environ | grep HYPRLAND_INSTANCE_SIGNATURE` y
  compáralo con el de tu sesión. **«Existe la carpeta de la instancia» NO sirve
  para saber si vive**: Hyprland no siempre la limpia al irse.
- **Y le pasaba igual a `waybar-autohide.py`, que es peor porque las barras SE
  VEN** (2026-08-07). Se documentó la enfermedad y solo se vacunó a un enfermo.
  Aquí hay un agravante que el fondo no tiene: **`WAYLAND_DISPLAY` se reutiliza
  entre sesiones** —`wayland-1` las dos veces—, así que las cuatro waybar de un
  demonio de hace dos días se dibujan en la sesión de hoy. El huérfano estaba
  adoptado por `systemd --user`, que sobrevive al cierre de sesión.
  Lo que se veía eran **tres fallos que parecían no tener nada que ver**, y
  ninguno se parece a la causa:
  1. *las barras no se ocultan aunque haya apps abiertas* — el socket muerto no
     contesta y el valor de reserva de `read_state()` es 0 ventanas, o sea
     «escritorio vacío», que es justo cuando las barras se quedan puestas;
  2. *se ven por encima de la pantalla de bloqueo* — el `lock` de `lock.sh` entra
     por el FIFO, que era del demonio BUENO, y ese mata solo las suyas; el
     huérfano había perdido el FIFO y estaba sordo (lo delata `(deleted)` en
     `ls -l /proc/<pid>/fd`);
  3. *al desbloquear parecen dos barras peleándose* — es que lo son: el `unlock`
     relanza las cuatro del bueno y quedan ocho capas.
  Arreglado por las dos puntas, y hacen falta las dos: `ABANDONO` (se va solo) y
  `matar_otros()` **en todos los arranques**, no solo con `--reiniciar`, que era
  lo que dejaba convivir al huérfano con el demonio nuevo al abrir sesión. Lo
  vigila `tests/unidad/barras-huerfanas.sh`.
- **«¿Contestó?» NO es lo mismo que «¿está vivo?» al hablar con Hyprland.** Para
  decidir si tu compositor sigue ahí, lo que vale es el **`connect`**, no que la
  respuesta traiga datos: `query()` tiene un timeout de 1 s en el `recv`, así que
  un Hyprland vivo pero atareado devuelve exactamente el mismo vacío que uno
  muerto — y tomarlo por muerto apaga las barras de una sesión buena. Por eso
  existe `hypr_alcanzable()` aparte. Mordió al escribir la prueba: el Hyprland de
  mentira aceptaba y callaba, y el demonio se rendía con él delante.
- **Un doble de socket en una prueba tiene que ATENDER, no solo escuchar.** Un
  `listen()` sin `accept()` en bucle aguanta unas pocas conexiones y luego llena
  la cola; como el demonio pregunta a 10 Hz, a partir de ahí los `connect`
  empiezan a fallar y el doble acaba fingiendo justo el fallo que la prueba
  quería descartar.
- **Un barrido «mata a los que se llamen como yo» necesita un discriminante, y
  hacen falta DOS.** Lo que hace rival a otra instancia no es el nombre, es
  disputarse el mismo escritorio, y eso se decide en dos pasos:
  1. **`XDG_RUNTIME_DIR`**: mismo runtime es el mismo FIFO y las mismas capas.
     Sin este filtro, `matar_otros()` corriendo en cada arranque sería el `pkill`
     por nombre que ya mordió con `wallpaper.sh` — y **un `$HOME` desechable no
     aísla de eso**, así que `tests/unidad/barras-huerfanas.sh` habría matado el
     demonio de la sesión real de quien ejecutara las pruebas.
  2. **Y que el otro esté MUERTO**, o sea un duplicado de tu propia instancia.
     El runtime a secas no basta y esto se coló en `7c7f3ee`: **dos sesiones
     Hyprland vivas del mismo usuario comparten runtime** (dos TTY, o un cambio
     rápido de usuario), así que el segundo en entrar dejaba al primero sin
     barras teniendo su compositor delante. Eso es peor que el fallo que se
     estaba arreglando, y `ABANDONO` no lo salva: a ese demonio no le pasa nada,
     lo matan. Se mata solo al duplicado de la propia firma y al huérfano —otra
     firma cuyo Hyprland ya no contesta—; una tercera sesión viva se deja en paz.
  La regla general: **antes de barrer «a los que se llamen como yo», pregúntate a
  quién estás llamando rival**. Un proceso vivo con su propio dueño detrás no lo
  es, por mucho que comparta nombre y carpeta.

- **Ctrl+Alt+Shift+Esc (la «Secure Attention Key» de logind, systemd 257+)
  saca una pantalla de SDDM NUEVA encima de la sesión bloqueada**, en otra VT
  y con el mismo tema, así que parece el bloqueo. Entrar por ella devuelve a
  Hyprland con el bloqueo aún puesto, y ahí la contraseña buena fallaba
  (2026-10-25: probablemente las teclas que Hyprland vio pulsar al salir y no
  vio soltar). A los 3 fallos `pam_faillock` cierra la cuenta 10 min y ni la
  buena sirve: se ve en `journalctl` («temporarily locked out») y en
  `faillock --user`. Se apaga con `sistema/logind/celiuz-sin-sak.conf`
  (`--sddm`). En el diario: «Secure Attention Key sequence pressed on seat».
- **Una tarjeta con botones NO deja el foco en el primero**: GTK se lo da al
  mostrarse, y un Intro a ciegas (la de `teclados.py` sale encima de un juego)
  elegía «España» para un teclado US. `ventana.set_focus(None)` tras el
  `show_all()`; medido en anidado leyendo `get_focus()`.
- **El bloqueo no puede fiarse de haber saltado al escritorio vacío: lo MIRA.**
  El xray deja ver todo lo de debajo, y el salto al 99 no bastaba en tres casos:
  el vigilante del modo gaming te devolvía al juego en milisegundos («a uno
  vacío no se va»; salió Minecraft detrás del bloqueo de alguien que usa el
  repo, 2026-10-20), una segunda pantalla no se vacía, y una ventana fijada sale
  en todos. Ahora `lock.sh` pregunta a `lib/a_la_vista.py` (0 nada / 1 algo / 2
  no lo sé) antes de encender el xray, y si no es un 0 usa el fotograma, que
  sale del VÍDEO del fondo y no lleva ninguna app; y un vigía apaga el xray si
  aparece una ventana con el bloqueo puesto. El modo gaming deja en paz el
  escritorio `WS_BLOQUEO` (el mismo número que `WORKSPACE_LIMPIO` de lock.sh;
  lo compara `unidad/a-la-vista`). Si algo nuevo mueve escritorios solo, que
  respete el 99.
- **Una ventana nueva le quita la pantalla completa a la que la tenga**, con
  el valor de fábrica de `misc:on_focus_under_fullscreen` (2): medido en
  anidado, la biblioteca a pantalla completa y un diálogo nuevo acababan
  repartiéndose la pantalla a medias. Con 0 la de pantalla completa se queda,
  y lo nuevo abre DETRÁS; para que se vea encima hay que ponerlo flotando y
  darle el foco (`float` + `center` + `focus`, medido: el centro de la pantalla
  pasó a ser el diálogo). Es lo que hace el modo gaming con las ventanas de
  Steam que salen en la biblioteca.
- **Un atajo por código de tecla (`code:49`) en Lua SÍ funciona, aunque
  `hyprctl binds` lo enseñe con `key: ''` y `keycode: 0`.** Medido: `code:96`
  (F12) disparó al pulsar F12. Es la forma de atar una tecla que cambia de
  símbolo con la distribución (la de al lado del 1 es `` ` `` en us y `|` en
  latam).
- **`hl.dsp.send_shortcut` entrega la tecla a una ventana y NO pasa por los
  atajos**: sirve para manejar una app en el anidado (así se probaron la
  biblioteca y el menú), no para comprobar si un atajo se dispara.
- **Un teclado virtual por uinput no consigue disparar atajos con SUPER**, ni
  los de la config, aunque las teclas sueltas (volumen, F12) sí. No se sabe por
  qué; lo que sí se sabe es que no dice nada de si el atajo está bien. Y ojo:
  uinput es de TODO el sistema, así que lo que teclee llega a la sesión real,
  no al anidado.
- **«Ya hay una ventana» no sirve de cerrojo de instancia única.** Al terminar
  el vídeo de entrada del modo gaming, `modo-gaming.py` y su vigilante (que veía
  el escritorio 1 vacío) abrieron la biblioteca a la vez: las dos preguntaron
  antes de que la otra tuviera ventana, y salieron dos. Un `flock` sobre un
  fichero con la firma de la sesión es lo que vale.
- **`juegos.py` cuenta al cliente de Steam como juego** («capa 1: Steam»), y
  está bien para lo suyo (no congelarlo al bloquear), pero no para preguntar
  «¿hay una partida abierta?»: con Steam abierto siempre la había, y el modo
  gaming nunca relanzaba Steam con el overlay (Supr no enseñaba nada en
  Aniimo). Para eso se miran las VENTANAS de juego.
- **En el anidado, `systemd-run --user` no encuentra el gestor de systemd**
  (lo busca en el `$XDG_RUNTIME_DIR` del anidado). Darle el runtime real vale
  para él, pero la app heredaría ese runtime y resolvería `wayland-1` contra la
  sesión real: hay que devolverle el runtime del anidado y el socket de Wayland
  por ruta ABSOLUTA.
- **mpv tarda 3-8 s en abrir su ventana con la salida por GPU en la NVIDIA de
  la PC** (inicializarla es lo lento; medido el 2026-09-26), y 0,14 s con
  `--vo=wlshm`. Y `--no-border` ROMPE `wlshm` en mpv 0.41 («Input image format
  unknown», «Size was <= 0»: no sale nada). Los vídeos del modo gaming van con
  wlshm y sin esa opción.
- **Una ventana que pide pantalla completa se la quita a la que la tenía**,
  aunque se abra detrás (`on_focus_under_fullscreen = 0` no lo impide: eso es
  para el foco). La biblioteca, abierta detrás del vídeo de entrada, lo tapaba;
  y **mpv sin poder dibujarse se congela** (sin fotogramas no avanza), así que
  el vídeo no acababa nunca y quedaba una ventana zombi. La biblioteca ya solo
  pide la pantalla completa cuando se ve de verdad (al recibir el foco).
- **El audio de una app lo abre un proceso HIJO del de su ventana** (medido con
  Brave y Glassy Music, Electron/Chromium), y su nombre en PipeWire no tiene
  por qué parecerse a la app (el de Glassy se llama «Chromium»). Para saber qué
  suena de qué ventana, el árbol de procesos, no el nombre.
- **El `hyprctl` falso de una prueba no quita las ventanas que «cierra»**: una
  comprobación que mira lo que pasa DESPUÉS del cierre (que se oculte, que se
  mueva) pasa aunque se haya cerrado. Hay que mirar el cierre en sí.
- **Una salida del anidado a una resolución forzada se deshace** cuando la
  ventana del anidado se reajusta en la sesión real, y sin frecuencia
  (`1920x1080` a secas) a veces ni se aplica: `1920x1080@60`, y justo antes de
  capturar.
- **kitty no se cierra al pedírselo si tiene algo corriendo: pregunta.** Es
  lo que se quiere (el modo gaming cierra pidiendo, no matando), pero en una
  prueba parece que el cierre «no funciona».
- **Un «¿ya hay demonio?» que descarta a su PADRE no ve a quien le llama.**
  `pids_de_esta_sesion_cmd` se saltaba `$PPID` (para no encontrarse a sí
  mismo), y a `wallpaper.sh --only-mpv` lo llama justo `wallpaper-pause.py`:
  lanzaba otro demonio, el nuevo mataba al viejo a mitad del relanzamiento
  (`subprocess.run` mata a su hijo al morir), una pantalla quedaba sin fondo
  y el nuevo volvía a relanzar. Bucle cada ~10 s: DP-1 sin fondo y HDMI
  parpadeando (2026-11-02, al salir del modo gaming). Con una sola pantalla
  no se notaba: el cambio de demonio era una vez y el fondo quedaba entero.
  Se descartan `$$` y `$BASHPID`; lo vigila `unidad/canales` (10b). Síntoma:
  el PID de `pgrep -f wallpaper-paus[e].py` cambia cada pocos segundos.
- **`pgrep -f 'texto'` en una sonda casa con el propio shell que la lanzó** si
  su línea de órdenes contiene ese texto (pasó el 2026-09-26 con un
  `kill $(pgrep -f 'ventana.py juego')`: se mató la herramienta). El PID de
  una ventana se saca de `hyprctl clients -j`.

- **aiohttp 3.14 llama a los middlewares POR NOMBRE** (`handler=...`): uno
  escrito `async def m(peticion, manejador)` convierte CADA petición en un 500
  (`unexpected keyword argument 'handler'`). Van con `(request, handler)`.
- **`app.config.ts` de Expo no puede importar otro `.ts`**: lo ejecuta Node y
  se planta con «Cannot find module», con `npm run typecheck` en verde. Por eso
  la paleta de la app es un JSON (`remoto/app/src/colores.json`), que leen la
  config y la app. Comprobar con `npx expo config --type public`, no con el
  typecheck.
- **El `Online` de `tailscale status` lo da el servidor de coordinación y se
  ATASCA**: el HONOR salía «offline, last seen 27m ago» con tráfico directo con
  la PC. Para saber si un aparato vive: `LastHandshake` (de la PC misma) o
  `tailscale ping` (contesta el aparato). Lo usa `remoto/.../vigilancia.py`.
- **Matar un `notify-send --wait` NO quita la notificación de la pantalla.** Se
  cierra por su id (`-p` lo imprime) con `CloseNotification` por D-Bus
  (`gdbus call ...`). Se quedaba «La PC se suspenderá en 300 s» tras cancelar.
- **`registro.apuntar(accion, ...)` ya usa `accion`**: pasarle `accion=` en el
  detalle es un `TypeError` y la petición entera un 500. El detalle va como
  `que=`.
- **`adb shell` se come la entrada estándar de quien lo llama.** La CLI miraba
  el celular con adb y DESPUÉS leía la contraseña por stdin: llegaba vacía.
  `adb.py` le cierra stdin siempre (`DEVNULL`); el `adb` de mentira de
  `e2e/remoto` hace `cat > /dev/null` para que vuelva a fallar si se quita.
- **La app del celular: lo que muerde** está en `remoto/app/LEEME.md`
  («Trampas»): Hermes sin `crypto.getRandomValues`, el WebSocket de React
  Native con las cabeceras en el tercer argumento, el HTTP sin TLS bloqueado
  por Android, y un `fetch` a una IP de Tailscale apagada que cuelga un minuto.
- **`systemctl --user disable` BORRA una unidad que sea un enlace** a un
  fichero de fuera de las carpetas de systemd (la trata como «linked»). Con
  `celiuz-remoto.service` enlazada, apagar el servicio desde la ventana se
  llevaba la unidad, y ya no había nada que volver a encender. Por eso
  `instalar.sh` la COPIA (y la refresca si cambia en el repo).
- **En Wayland la clase de una ventana GTK3 sale de `GLib.set_prgname()`**,
  antes de crear nada; `set_wmclass` no hace nada (y avisa de obsoleto). Es la
  que casa con `StartupWMClass` y con las reglas de `lua/windowrules.lua`.
- **Un diálogo modal TAPADO deja una app GTK3 sin poder cerrarse.** Mientras
  `dialogo.run()` corre, GTK descarta el cierre que pide el compositor para la
  ventana de debajo (atiende solo el del diálogo), y Hyprland sube al frente la
  flotante que enfocas: si es la principal, el diálogo queda detrás, entero, y
  SUPER+Q no hace nada (2026-10-27, la app de Celiuz Remoto con «Permisos»
  abierto una mañana; medido en anidado: dos SUPER+Q y el proceso vivo). Lo
  arreglado: la app devuelve el foco al diálogo con `present()` al enfocar la
  principal, y eso **solo funciona con `focus_on_activate`** en su regla de
  ventana (sin ella Hyprland ignora el `present()`, también medido). Para
  cualquier otra app atascada así, SUPER+SHIFT+Q (`forzar-cierre.sh`).
- **Para capturar con la sesión ocupada, una pantalla VIRTUAL** (2026-11-05,
  las de `INSTALAR.md`). Un anidado en un escritorio que no se ve no pinta
  (`grim` contra él se cuelga), pero sí si ese escritorio está en una salida
  `headless`: `hyprctl output create headless GUIA` con una regla
  `hl.monitor({ output = "GUIA", position = "20000x20000", ... })` (lejos: el
  ratón no llega) y `hl.workspace_rule({ workspace = "8", monitor = "GUIA",
  default = true })` ANTES de crearla; la ventana del anidado (clase
  `aquamarine`) va con `workspace = "8 silent"`. Tres trampas medidas:
  **`hl.dsp.workspace.move({ monitor = ... })` mueve el escritorio ACTIVO e
  ignora el que le nombres** (se llevó el escritorio del usuario a la pantalla
  invisible); waybar dentro del anidado necesita `dbus-run-session` (sin bus se
  muere); y **al quitar la salida, su `mpvpaper` se queda vivo** (las barras sí
  se van): mátalo por PID mirando que su socket lleva el nombre de la salida.
  Lo que se instale ahí dentro, con un `$HOME` desechable, sin
  `DBUS_SESSION_BUS_ADDRESS` y un `systemctl --user` de mentira.
- **Con dos pantallas, cada una lleva SU fondo y SUS barras** (2026-11-02).
  Con un mpvpaper `ALL` y una waybar para todas, la pausa y el toggle eran uno
  solo y se decidían por el escritorio del FOCO: saltar a uno vacío en una
  pantalla ponía el fondo en marcha y sacaba las barras también encima de las
  apps de la otra. Ahora `wallpaper.sh` lanza un mpvpaper por pantalla, con
  socket `mpvpaper.<firma>.<pantalla>.sock` (la marca común
  `mpvpaper.<firma>.` recoge también el viejo; `lib/canales`), y
  `waybar-autohide.py` cuatro waybar por pantalla con `"output"`. Quien manda
  órdenes al fondo (bloqueo, CeliuzPaper) las manda a **todos** los sockets
  (`sockets_mpv`); las órdenes de UNA barra (show/toggle/hold) van a la de la
  pantalla del ratón. Lo que tapa una pantalla es su escritorio visible **más**
  un especial abierto encima. Lo vigilan `unidad/fondo-por-pantalla` y
  `unidad/barras-por-pantalla`.
- **«Que se vea el fondo detrás de las apps» NO es la opacidad de Hyprland**
  (2026-11-02). `decoration.active_opacity` vuelve transparente la ventana
  ENTERA: el texto, las fotos y los vídeos salen lavados, y el usuario lo
  descartó a la primera. Lo bueno es que cada app deje transparente solo su
  FONDO: GTK por CSS (`gtk/celiuz-transparente.css`), kitty con
  `background_opacity`, Qt con Kvantum (`gen-kvantum.py`). Chromium/Electron
  (Brave, Steam) no saben, y **Firefox 158 tampoco se dejó** con
  `allow_transparent_browser` + userChrome + sin región opaca de Wayland: el
  CSS cargaba y quedaba un gris sólido debajo. Y el desenfoque de Hyprland,
  con su `brightness`/`vibrancy`, deja el fondo LECHOSO detrás de un fondo
  translúcido: se quita por clase (`fondo-nitido`, `lua/windowrules.lua`). Lo
  vigilan `unidad/transparencia` y `unidad/config-lua`.
- **Un `Gtk.Label` con ajuste de línea pide el ancho de su frase ENTERA** en
  GTK3: una barra lateral de 230 px salía de 420. Se le pone
  `set_max_width_chars`.
- **adb con dos celulares enchufados se planta** («more than one device»):
  todo lleva `-s <serie>`. Y el nombre de un celular no está en una sola
  propiedad: un HONOR contesta «[ ]» a `settings get global device_name` y
  tiene el suyo en `ro.config.marketing_name` (`remoto/servidor/celiuz_remoto/adb.py`).
- **Sin sesión abierta, polkit NO deja apagar** (`auth_admin_keep`), aunque
  con sesión sí, y desde un servicio de `systemd --user` también: polkit cae a
  la sesión gráfica del usuario si el proceso no está en ninguna. Se mide sin
  apagar nada con `pkcheck --action-id org.freedesktop.login1.power-off
  --process <pid>` lanzado con `systemd-run --user`. En la pantalla de inicio
  no hay esa sesión, y por eso Celiuz Remoto lleva su regla de polkit.
- **Reiniciar SDDM cierra todas las sesiones que arrancó.** Lo que lo haga
  (`remoto/sistema/entrar.py`) mira antes, como root, que no hay ninguna
  sesión `user*` en `seat0` — y «logind no contesta» cuenta como que sí.
- **Lo que una app deja en su carpeta privada NO está «guardado» en el
  celular.** Pasarlo a otra app por un FileProvider lo enseña pero no lo
  guarda: Google Fotos veía la foto sin tenerla, el .docx no salía en el
  explorador y el vídeo no se reproducía (el usuario, 2026-10-20). Lo que ven
  todas las apps es MediaStore (`Pictures/`, `Movies/`, `Download/`...); desde
  Android 10 no pide permiso. Lo hace `remoto/app/modules/celiuz-nativo`.
- **Un vídeo que sale en la galería y no se reproduce NO está roto: es el
  decodificador.** La galería saca la portada sin decodificar el vídeo
  entero. Medido el 2026-10-21 con los fondos de moewalls en el HONOR: 1080p
  30 bien, 4K 60 H.264 y 4K 30 HEVC en negro, con el md5 igual al de la PC.
  `media_codecs.xml` del Redmi: H.264 hasta `performance-point-3840x2160 =
  30`. Por eso la app pregunta al decodificador (`puedeVideo`, por HARDWARE:
  el de software dice aguantar 1080p y no llega) y la PC convierte
  (`remoto/servidor/celiuz_remoto/conversion.py`). Con libx264 y no NVENC: lo
  lento es decodificar el 4K, no codificar (7,7 s contra 6,8 s).
- **noVNC con «actualizaciones continuas» se atrasa en un wifi lento**: las
  pide, wayvnc las da, la PC empuja sin esperar y noVNC no frena, así que las
  imágenes se amontonan y en el celular se ve lo de hace segundos (en la PC
  todo va bien). `pantalla-entrada.js` las quita de la lista de
  codificaciones; antes de culpar a la PC, mira el enlace del celular
  (`adb shell dumpsys wifi | grep 'Rx Link'`).
- **Gboard dentro de un WebView repite lo que compone**: xterm.js recibía
  «echo hola» como «echchho hholla». Lo tecleado va por un `TextInput` nativo
  invisible con `keyboardType="visible-password"` (sin composición ni
  sugerencias), comparando con lo ÚLTIMO que tenía el campo. Y en la
  arquitectura nueva de React Native `setNativeProps({text})` en un TextInput
  **no hace nada**: para vaciarlo, `clear()`.
- **Con edge-to-edge (Expo 58, Android 15) la ventana NO se encoge al salir
  el teclado**: tapaba la fila de teclas de la terminal. Se le deja sitio con
  `Keyboard.addListener('keyboardDidShow')`.
- **noVNC usa `await` en lo alto del módulo**: no se puede empaquetar en IIFE;
  va en ESM, en un `<script type="module">` (el WebView de Android lo admite).
- **react-native-webview 14 trae tipos que React 19 no acepta** (el componente
  sale como `never`): se le da un tipo propio mínimo (ver `Terminal.tsx`).
- **Con la sesión de fuera bloqueada, el Hyprland anidado no pinta**: no le
  llegan fotogramas, y un `grim` contra él se queda colgado para siempre. Las
  capturas de ventanas, con la sesión desbloqueada.
- **Probar la app en el celular por adb**: el emparejamiento se puede hacer
  con la CLI (`celiuz-remoto emparejar --celular <serie>`), y la app se maneja
  con `adb shell input tap/text` y `adb exec-out screencap`. Ojo: lo que sale
  en pantalla son cosas del usuario (notificaciones); no se leen ni se
  copian, y nunca se elige «Siempre» en un selector de apps.
- **En la pantalla de inicio el USB NO es tuyo.** El permiso para abrir un
  aparato USB (un celular por adb) lo da logind con una ACL al usuario de la
  sesión ACTIVA (`getfacl /dev/bus/usb/...` → `user:celiuz`); en SDDM pasa al
  usuario `sddm`, y un servicio tuyo con linger recibe «no permissions». Hace
  falta una regla de udev que no dependa de la sesión: el paquete
  `android-udev` y el grupo `adbusers`. Lo dice `celiuz-remoto anclaje`.
- **Un Android apaga el anclaje USB cuando la PC reinicia** (cree que lo
  desenchufaron), y la pantalla de inicio se queda sin internet. Con la
  depuración USB autorizada, `adb shell svc usb setFunctions rndis` lo vuelve a
  poner (medido en un Redmi, Android 13: 3 s); `getprop sys.usb.config` lo lee
  sin la traza de Java que MIUI escupe en cada `svc`. Lo hace
  `remoto/servidor/celiuz_remoto/anclaje.py`, solo a celulares que ya dieron
  internet a esta PC y solo sin otra ruta por defecto.
- **Compartir internet por wifi con la misma tarjeta (el repetidor, 2026-10-23,
  MT7922)**: `iw list` dice si se puede (una combinación con `AP` y `managed`)
  y el `#channels <= 1` obliga a emitir en el MISMO canal que el router. El
  modo hotspot de NetworkManager no pasa de **20 MHz** (40 y 80: «Unable to
  setup interface»); hostapd da 80 MHz y casi el triple. Un AP puesto ata la
  tarjeta a su canal: si el router se mueve, el cliente no reconecta hasta
  quitar el AP. **Por eso el wifi de la PC manda**: el AP solo vive en el
  canal del cliente y se suelta 8 s después de que el cliente se caiga, HAYA
  O NO internet por otro lado. «Suéltalo si no hay internet» no bastaba: el
  2026-10-23, con el celular por USB, el router cambió de canal, el AP se fue
  a un canal «libre» y el wifi pasó cinco horas en `ssid-not-found`. Elegir
  canal sin cliente solo se hace si no hay NINGUNA red wifi guardada con
  autoconexión (ni una conectándose a mano). **Y apagar el wifi con el AP
  puesto CUELGA EL FIRMWARE de la MT7922**: hostapd aguanta el rfkill y
  vuelve a encender ap0 al volver la radio; a los 3 s «ap0: failed to set
  key (-110)» y luego «chip reset failed» en bucle, wlan0 `unavailable`
  hasta `modprobe -r mt7921e && modprobe mt7921e` o apagar la PC (medido el
  2026-10-23, por las malas). El demonio mira rfkill cada 0,5 s y quita
  hostapd y ap0 al primer bloqueo. **No lo reproduzcas para probarlo.** Lo mismo al
  suspender (`celiuz-repetidor-dormir.service`), y si aun asi se cuelga, el
  demonio lo ve en `/dev/kmsg` («chip reset failed») y recarga el módulo, 3
  veces como mucho.
  Y con **ufw**
  (INPUT y FORWARD a DROP) el celular se asocia, no recibe IP y se va a los
  ~18 s. Todo en la cabecera de `sistema/repetidor/repetidor.py`.
- **Picos de ping en el celular por el repetidor = el celular DURMIENDO.**
  Jugando: 15 ms y cada ~10 s, 150. Ping de la PC al celular: cada 1 s, 119
  ms de media; cada 20 ms, 2,6. El AP le guarda los paquetes hasta que
  despierta. `dtim_period=1` (hostapd trae 2) y `despierto` (un ping cada 20
  ms a cada conectado). Antes de culpar a la PC, mide PC → router por
  separado (`ping -I wlan0`).
- **Un celular con «wifi sin internet» SIGUE POR DATOS MÓVILES sin decirlo.**
  Un speedtest ahí mide los datos, no el wifi: los primeros 4-7 Mbit/s del
  repetidor eran eso (ap0 había movido 127 KB). Se mide con los datos
  apagados y mirando los bytes de la interfaz en la PC.
- **`open(f, "w").write(open(f).read()...)` vacía el fichero ANTES de leerlo**
  (el `"w"` trunca primero). Mordió escribiendo `tests/unidad/repetidor.sh`: el
  demonio veía un `iw dev` vacío y la prueba fallaba por otra cosa. Leer en
  una variable y después escribir.
- **`afirmar_contiene` usa `grep -E`**: un base64 (con `+`) o cualquier texto
  con metacaracteres no casa consigo mismo. Para buscar algo literal,
  `afirmar "..." grep -qF -- "$texto" fichero`.
- **Una app puede PEDIR que la maximicen, y Hyprland le hace caso.** kitty
  0.49 recuerda si su última ventana estaba maximizada y lo pide en cada
  terminal nueva: la nueva tapaba todo (`fullscreen: 1`) y las siguientes
  quedaban debajo, a medio mosaico. Por eso `lua/windowrules.lua` lleva
  `suppress_event = "maximize"` para todas las clases; lo vigila
  `unidad/config-lua`. Si una ventana «no se reparte», mira su `fullscreen`
  en `hyprctl clients` antes de sospechar del layout.
- **`[ -t 1 ]` dentro de un `$(...)` es SIEMPRE falso**: ahí la salida es una
  tubería. El saludo medía así la terminal y estuvo un día entero dibujando
  como en 80x24 con las pruebas en verde (le daban LINES/COLUMNS). Lo que
  pregunte por la terminal, que no vaya en una sustitución; y la prueba, en un
  pty de verdad (`script -qec "stty rows 18 cols 36; ..."`).
- **`fastfetch -s ""` NO quita los datos**: lo ignora y saca la estructura de
  siempre. Para la imagen sola, líneas vacías (`-s break:break:...`), tantas
  como alto tenga, o el cursor acaba dentro de la imagen.
- **Lo que un manejador de fish pinta delante del prompt**: al repintar, fish
  sube desde el cursor las líneas del prompt menos una. Hay que dejarle ese
  hueco o se come la última fila de lo pintado (`saludo.sh`, `--fish`).

## Las pruebas

```sh
./tests/run.sh              # todas
./tests/run.sh bloqueo      # solo las que lleven ese texto en el nombre
```

No necesitan Hyprland corriendo, ni Steam, ni un monitor concreto: cada una se
monta un `$HOME` de mentira. Valen desde un TTY o en integración continua.

`tests/anidado.sh` es la excepción y **no es una prueba, es una herramienta**:
levanta un Hyprland de verdad, así que pide una sesión Wayland de fuera donde
dibujarse y por eso `run.sh` no lo recoge (solo mira `tests/unidad` y
`tests/e2e`). Es lo que hay que usar para todo lo que necesite un compositor
—`configerrors`, aspecto, capturas—, y el porqué está arriba, en las trampas.

**Las dos reglas al escribir una prueba nueva:**

1. **Nada de tocar la sesión ni la config reales.** `preparar_entorno` (en
   `tests/lib/comun.sh`) crea un HOME desechable y redirige los `XDG_*`. Termina
   siempre con `afirmar_intacta_la_casa_real`, que compara una huella de
   `~/.cache/celiuzpaper` antes y después.
2. **Lo peligroso se sustituye por un binario falso**, con `binario_falso`. Deja
   en el `PATH` un ejecutable que solo apunta sus argumentos, y después se
   comprueba que se le llamó bien. Así `tests/e2e/bloqueo.sh` verifica la
   secuencia entera de la pantalla de bloqueo **sin bloquear nunca**, y
   `tests/e2e/fondo.sh` prueba `wallpaper.sh` con un `pkill` falso — ese script
   empieza matando mpvpaper, y ejecutarlo de verdad en una prueba te dejaría sin
   fondo.

Para lo que habla con un **servicio del sistema por D-Bus** (BlueZ, y lo que
venga), la receta es la de `tests/e2e/bluetooth.sh`: la prueba se relanza dentro
de `dbus-run-session`, apunta `DBUS_SYSTEM_BUS_ADDRESS` a ese bus privado y
levanta un servicio falso (`tests/lib/bluez_falso.py`). Gio respeta esa variable,
así que el script no necesita ni una variable de pruebas y el de verdad no se
toca. Antes de arrancar nada, guardias: que el bus no es el tuyo y que el falso
consiguió el nombre (en el bus real ya lo tiene el servicio y no podría).
**El falso tiene que reproducir el ORDEN de las señales del real**, no solo los
métodos: el primer falso de BlueZ desconectaba antes de marcar `Blocked` —el real
lo hace al revés— y con eso una guardia del demonio pasaba sin haberse ejercido.

**Y `DISPLAY` fuera también** (`preparar_entorno` la quita desde el
2026-09-26). Quitar solo `WAYLAND_DISPLAY` no aísla un programa GTK: cae a X11
y se dibuja por XWayland EN LA SESIÓN REAL. Así abrió la prueba del modo gaming
tres bibliotecas en el escritorio del autor mientras trabajaba, y la tarjeta de
confirmación «fallaba» en verde porque en realidad se estaba enseñando. Lo
destapado de paso: `gen-dock.py` reventaba sin pantalla (instalar.sh desde un
TTY) y las pruebas pasaban solo porque se colaban en ese XWayland. Las pantallas
del modo gaming, además, se niegan a arrancar sin Wayland (`solo_wayland()`).

Dos trampas de las pruebas que mordieron escribiendo esa:

- **`esperar_a 5 test "$(algo)" = x` no espera nada.** Bash expande el `$(...)`
  una vez, al llamar, y el sondeo repite la misma comparación con el valor
  viejo: pasa o falla según cómo estuviera el mundo en ese instante. Lo que se
  espera va por una función que vuelva a mirar en cada vuelta.
- **`XDG_STATE_HOME` viene definida en la sesión del autor.** Un `$HOME` de
  mentira no la redirige: se hereda tal cual y apunta a su `~/.local/state` de
  verdad. `preparar_entorno` la exporta ahora; cualquier `XDG_*` nueva que use
  un script, igual.

Lo que **no** cubren: el aspecto. Que una capa GTK se dibuje donde toca o que un
icono salga centrado sigue necesitando un Hyprland anidado y una captura.

Cuidado con lo que ya mordió: los generadores sacan su destino de la ruta de su
propio `.py`, así que una prueba que los ejecute reescribe el repo de verdad. Usa
`copiar_repo`, que deja una copia entera en el temporal.

Y `copiar_repo` se lleva TAMBIÉN lo no versionado de la máquina que corre la
prueba (`lua/personal.lua`, `local.lua`...). `tests/unidad/monitores.sh` pasó
suelta y falló 9 de 29 en cuanto `instalar.sh` creó el `personal.lua` del autor,
que nombra `HDMI-A-1` como los casos de la prueba. **Una prueba que lea ficheros
de la máquina los borra de su copia al empezar**, y la suite se comprueba
también en una copia con solo lo versionado (lo que tendría quien clona).

## Antes de dar algo por terminado

1. `./tests/run.sh` en verde.
2. `./instalar.sh --revisar` no debe sacar avisos inesperados.
3. `hyprctl configerrors` vacío.
4. Si tocaste el dock: `hypr/scripts/gen-dock.py list` — ninguna app debe salir
   `[NO INSTALADA]`.
5. Si tocaste el fondo: comprueba que el demonio está vivo, que es **de esta
   sesión** (`tr '\0' '\n' < /proc/<pid>/environ | grep HYPRLAND_INSTANCE_SIG`)
   y que `pause` sigue a `True` con ventanas abiertas.
6. Si tocaste el tema de SDDM: `sddm-greeter-qt6 --test-mode --theme <ruta>` y
   míralo de verdad. Y pruébalo **también sin `fondo.mp4` y sin `fondo.jpg`**,
   que es como llega a quien clona el repo.
7. Si tocaste el teclado o `lua/teclado-laptop.lua`: `tests/unidad/config-lua.sh`
   ya carga la config como portátil Y como sobremesa (con un `hl` de mentira);
   y para verla de verdad, `tests/anidado.sh` con un `lua/local.lua` de cada
   tipo. Es lo único que prueba el camino de la máquina que no tienes delante.
   `Hyprland --verify-config -c hypr/hyprland.lua` tambien vale para Lua.
8. Prueba pensando en **la otra máquina**, no solo en esta.

## Cómo subir cambios

Historia lineal sobre `main`, mensajes en español y en presente, describiendo el
efecto y no el fichero tocado (`El gestor del dock no veía las apps de Flatpak de
usuario`, no `fix dock-manager.py`).

```sh
git status --short          # que no se cuelen los ficheros generados
./instalar.sh --revisar     # que siga instalando limpio
git add -p
git commit
git push origin main
```

Al traer cambios en el otro equipo: `git pull && ./instalar.sh`. El instalador es
idempotente y no toca el `dock-apps.json` que ya tengas.
Lo que puede salir entonces (paquete nuevo, algo con sudo, un aviso de algo ya
arreglado a mano, pruebas que caen por la recarga) y qué hacer, en el README:
«Al traer cambios en otro equipo».

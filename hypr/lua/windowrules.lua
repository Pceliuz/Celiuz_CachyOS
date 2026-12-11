-- windowrules.lua — reglas por ventana (flotante, opacidad, workspace fijo segun app).
-- Aqui van tambien las reglas especificas de tu flujo de seguridad (VMs, Burp,
-- etc) cuando se decidan.
--
-- Cada regla lleva `name`: es lo que la identifica en `hyprctl` y lo que permite
-- apagarla desde tu personal.lua sin tocar este fichero:
--     local r = hl.window_rule({ ... })   -- aqui
--     r:set_enabled(false)                -- o guardar la referencia

-- --- Ninguna app se maximiza sola ---
-- Una app puede PEDIR que la maximicen al abrirse, y Hyprland le hace caso: la
-- pone encima de todo el escritorio (en `hyprctl clients`, "fullscreen": 1) y
-- las que se abren después quedan debajo, a medio mosaico y tapadas. Pasó con
-- kitty 0.49 (2026-10-22): recuerda si su última ventana estaba maximizada
-- (`~/.cache/kitty/main.json`, "window-state") y lo pide en cada terminal nueva,
-- así que una sola vez maximizada bastaba para que ninguna volviera a repartirse
-- el escritorio. Se ignora la petición de TODAS: es el mosaico el que decide.
-- Hyprland trae esta misma regla en su config de ejemplo. Maximizar a mano
-- (`hl.dsp.window.fullscreen`) no es una petición de la app y sigue funcionando.
hl.window_rule({
    name  = "sin-maximizar-solas",
    match = { class = ".*" },
    suppress_event = "maximize",
})

-- --- Ninguna ventana se queda FUERA de las pantallas ---
-- (2026-11-13) El launcher de Wuthering Waves (Steam, XWayland) se abria SIEMPRE
-- en x = -1614, a la izquierda de DP-1, donde no hay pantalla: Steam lo daba
-- por «corriendo» y se veia negro, y en el modo gaming peor, porque el
-- vigilante cierra la biblioteca al ver la ventana del juego y quedaba el
-- escritorio vacio. Con dos pantallas, una app de Windows puede calcular su
-- sitio en coordenadas que aqui no existen; nadie avisa.
--
-- Por eso no es una regla para ESE juego, sino para todas las ventanas
-- flotantes: si al abrirse mas de la mitad de la ventana cae fuera de toda
-- pantalla, se centra en la suya. Una ventana que esta a la vista no se toca
-- nunca (ni las que tu arrastras: solo se mira al abrirse). Se vuelve a mirar
-- a los 0,3, 1,5 y 4 s porque una app puede colocarse DESPUES de abrirse, y
-- al abrirse Hyprland aun no la ha colocado (medido: una flotante sale en la
-- esquina de la pantalla y luego se centra).
--
-- `hl.get_monitor_at` NO sirve para preguntar «¿hay pantalla aqui?»: devuelve
-- la MAS CERCANA (medido: en -960,540 contesta DP-1). Se mide el area a mano.
-- Las de menos de 50 px se dejan: Wine crea ventanitas auxiliares que no son
-- para verse. Lo vigila tests/unidad/config-lua.sh (seccion 9).
local function area_a_la_vista(at, size)
    local total = 0
    for _, m in ipairs(hl.get_monitors()) do
        local escala = m.scale or 1
        local ancho = math.min(at.x + size.x, m.x + m.width / escala) - math.max(at.x, m.x)
        local alto = math.min(at.y + size.y, m.y + m.height / escala) - math.max(at.y, m.y)
        if ancho > 0 and alto > 0 then
            total = total + ancho * alto
        end
    end
    return total
end

local function rescatar(direccion)
    local ok, w = pcall(hl.get_window, "address:" .. direccion)
    if not ok or not w or not w.mapped or not w.floating or w.fullscreen ~= 0 then
        return
    end
    local at, size = w.at, w.size
    if type(at) ~= "table" or type(size) ~= "table" or size.x < 50 or size.y < 50 then
        return
    end
    if area_a_la_vista(at, size) * 2 >= size.x * size.y then
        return
    end
    hl.dispatch(hl.dsp.window.center({ window = "address:" .. direccion }))
end

-- Los temporizadores se guardan hasta que disparan: son objetos con __gc, y
-- uno que nadie referencia podria recogerse antes de tiempo.
-- --- La bandeja de Wine, fuera de la vista ---
-- (2026-12-01) Con el launcher de Wuthering Waves salia una barrita blanca de
-- 160x20 en la esquina de arriba a la izquierda, con un icono dentro. No es
-- del juego: es la bandeja del sistema que se dibuja Wine (`explorer.exe
-- /desktop`, el proceso del escritorio de cada prefijo) cuando una app pone un
-- icono junto al reloj y en XWayland no hay bandeja de X que lo recoja (la de
-- waybar es otra cosa). Cerrarla no hace nada: no es del juego, y Wine la
-- vuelve a sacar. Lleva la clase del juego (steam_app_<id>) y el titulo vacio,
-- y eso no basta para reconocerla: un juego tambien abre ventanas sin titulo.
-- Lo que la delata es el PROCESO, y por eso se mira /proc y no una regla.
--
-- Vale para cualquier juego de Proton o de Wine (Lutris, Heroic). Se manda a un
-- escritorio especial que no se abre nunca, sin matar nada; el modo gaming no
-- mira los especiales. Ojo: con escritorio VIRTUAL de Wine la orden es
-- `/desktop=nombre,AxB` y esa ventana ES el juego entero; el `$` del patron la
-- deja fuera. Para quitarla del todo en un prefijo: ShowSystray = 0 en
-- HKCU\Software\Wine\Explorer. Lo vigila tests/unidad/config-lua.sh (seccion 9).
local BANDEJA_WINE = "special:wine-bandeja"

local function es_bandeja_de_wine(w)
    if not w.xwayland or type(w.pid) ~= "number" or w.pid <= 0 then
        return false
    end
    local ok, orden = pcall(function()
        local f = io.open("/proc/" .. w.pid .. "/cmdline", "rb")
        if not f then
            return ""
        end
        local s = f:read("a") or ""
        f:close()
        return s
    end)
    if not ok or not orden then
        return false
    end
    -- Wine reescribe su linea de ordenes en una sola, rellena de espacios.
    orden = orden:gsub("%z", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""):lower()
    return orden:find("explorer%.exe /desktop$") ~= nil
end

local function esconder_bandeja(direccion)
    local ok, w = pcall(hl.get_window, "address:" .. direccion)
    if not ok or not w or not w.mapped then
        return
    end
    if w.workspace and w.workspace.name == BANDEJA_WINE then
        return
    end
    if es_bandeja_de_wine(w) then
        hl.dispatch(hl.dsp.window.move({ workspace = BANDEJA_WINE, follow = false,
                                         window = "address:" .. direccion }))
    end
end

local function repasar(direccion)
    esconder_bandeja(direccion)
    rescatar(direccion)
end

local pendientes = {}
hl.on("window.open", function(w)
    local direccion = w and w.address
    if not direccion then
        return
    end
    repasar(direccion)
    for _, ms in ipairs({ 300, 1500, 4000 }) do
        local clave = direccion .. "@" .. ms
        pendientes[clave] = hl.timer(function()
            pendientes[clave] = nil
            repasar(direccion)
        end, { timeout = ms, type = "oneshot" })
    end
end)

-- --- El wallpaper NITIDO detras de las apps con fondo translucido ---
-- (2026-11-02) kitty (kitty/celiuz-transparencia.conf) y las apps Qt con el
-- tema Kvantum «Celiuz» (scripts/gen-kvantum.py) dejan ver el fondo. Con el
-- desenfoque de Hyprland (`decoration.blur`, con su brightness y su vibrancy)
-- ese fondo salia LECHOSO, como un velo gris; sin el se ve nitido con el tinte
-- violeta de cada app, que es lo que eligio el usuario mirando las dos cosas
-- lado a lado. Las GTK4 (Control de volumen) ya salian nitidas sin regla.
-- VS Code (clase `code`) desde el 2026-12-11, con scripts/vscode-transparente.py.
-- Una clase que no este en el equipo no hace nada.
hl.window_rule({
    name  = "fondo-nitido",
    match = { class = "^(kitty|org\\.kde\\.dolphin|code)$" },
    no_blur = true,
})

-- --- Terminales de consulta rapida (btop, nmtui) ---
-- Flotantes y centradas: son ventanas para mirar un momento y cerrar. Si
-- entraran en el mosaico le robarian la mitad de la pantalla a lo que estuvieras
-- usando, que es justo lo que no se quiere al echar un vistazo.
--
-- La clase "monitor-tui" no es de kitty: se la pasamos nosotros con
-- `terminal.sh monitor-tui ...` desde los clicks de waybar, para que floten SOLO
-- esas terminales y no todas las que tengas abiertas.
--
-- Recuerdo de hyprlang, por si alguna vez lees config vieja: en 0.53 las reglas
-- se rehicieron (criterio primero, `float on` con valor), y la forma antigua
-- solo fallaba en `hyprctl configerrors`, no en la salida de `hyprctl reload`,
-- que igual decia "ok". En Lua eso no puede pasar: el nombre de un campo mal
-- escrito es un error de la propia llamada.
hl.window_rule({
    name  = "monitor-tui",
    match = { class = "^(monitor-tui)$" },
    float = true, center = true, size = "1100 640",
})

-- La ventanita del resultado de recargar la config (SUPER+SHIFT+R). Misma idea:
-- se abre, lees y se va. Pequena porque casi siempre dice una sola linea.
hl.window_rule({
    name  = "config-reload",
    match = { class = "^(config-reload)$" },
    float = true, center = true, size = "900 320",
})

-- Un aviso del historial abierto entero (SUPER+H -> "Ver entero"). Mas alta que
-- las otras dos porque aqui lo que se lee es el cuerpo del mensaje, que puede
-- ocupar varias lineas, no una respuesta de una linea.
hl.window_rule({
    name  = "aviso-detalle",
    match = { class = "^(aviso-detalle)$" },
    float = true, center = true, size = "900 560",
})

-- La app de la PC de Celiuz Remoto (remoto/escritorio): ventana de ajustes,
-- se abre, se empareja y se cierra. Sin `size` a proposito: la maqueta mide
-- 1200x760 y eso no cabe en la laptop (1366x768), asi que el tamaño lo elige la
-- propia app segun la pantalla donde se abre.
-- `focus_on_activate` deja que la app SE DÉ el foco a sí misma: cuando enfocas
-- la ventana principal con un diálogo modal abierto, la app se lo devuelve al
-- diálogo (present()), que si no quedaba tapado y la app no se cerraba con
-- SUPER+Q (2026-10-27; el porqué, en celiuz-remoto-config.py, «los diálogos
-- modales»). Sin la regla, Hyprland ignora el present(). Solo para esta clase:
-- para todas, cualquier app podría robarte el foco a mitad de escribir.
-- El catalogo de apps (hypr/scripts/catalogo-apps.py): se abre, eliges y se
-- cierra. Sin `size`, como la de Celiuz Remoto: el tamaño lo elige la app segun
-- la pantalla (980x680, o menos en la laptop). Su fondo es translucido como
-- el de las demas apps, y sin desenfoque detras, como kitty en fondo-nitido.
hl.window_rule({
    name  = "celiuz-catalogo",
    match = { class = "^(celiuz-catalogo)$" },
    float = true, center = true, no_blur = true,
})

hl.window_rule({
    name  = "celiuz-remoto",
    match = { class = "^(celiuz-remoto)$" },
    float = true, center = true, focus_on_activate = true,
})

-- La clase "dock-term" existe pero NO tiene regla, y es a proposito: es la que
-- lleva una app de consola puesta en el dock (un `.desktop` con Terminal=true,
-- que dock-manager.py abre por terminal.sh). Eso no es una consulta rapida sino
-- una app que pusiste tu, asi que sale en mosaico como las demas. Si prefieres
-- que floten, la regla va aqui.

-- --- Reglas de capa (layer_rule) ---
-- Los namespaces salen del campo "name" de cada .jsonc de waybar.
--
-- Estas reglas solo actuan al CREAR y DESTRUIR la capa, o sea al arrancar y
-- cerrar waybar — no en el auto-ocultado, porque al ocultarse waybar conserva
-- la superficie y solo la baja de capa. La animacion del auto-ocultado es el
-- fundido CSS de waybar/style.css.

-- --- Notificaciones (mako) ---
-- OJO: el namespace de la capa es `notifications`, NO `mako`. Sale de la
-- especificacion de layer-shell, no del nombre del programa; con `mako` las
-- reglas no casan y no avisa nadie.
--
-- El fondo de la notificacion es translucido a proposito (#1a0830eb, ver
-- mako/colores), asi que sin desenfoque el texto queda sobre lo que haya detras
-- y a veces no se lee. Con blur se convierte en cristal violeta.
--
-- `ignore_alpha 0.3` es lo que evita que se desenfoque TODO el rectangulo de la
-- capa: mako reserva una superficie mas grande que las notificaciones y el resto
-- esta en transparente total. Sin esto se veria un panel borroso flotando,
-- incluso sin ninguna notificacion a la vista.
hl.layer_rule({
    name  = "notificaciones",
    match = { namespace = "notifications" },
    blur = true, ignore_alpha = 0.3, animation = "slide",
})

-- Los paneles de la barra (scripts/bluetooth-panel.py, wifi-panel.py, calendar-panel.py, sonido-panel.py). Mismo trato que las
-- notificaciones: su fondo es casi opaco pero no del todo, y sin desenfoque el
-- texto de la ventana de detras se leia a traves (visto en la sesion real del
-- portatil, 2026-10-19). `ignore_alpha` deja fuera el margen transparente
-- donde va su halo, o se veria un rectangulo borroso alrededor.
for _, panel in ipairs({ "bluetooth-panel", "wifi-panel", "calendar-panel", "sonido-panel" }) do
    hl.layer_rule({
        name  = panel,
        match = { namespace = panel },
        blur = true, ignore_alpha = 0.3,
    })
end

-- El cambiador de escritorios (SUPER+TAB, scripts/vista-escritorios.py).
--
-- SIN DESENFOQUE, y es a proposito: su capa ocupa la pantalla entera pero esta
-- vacia salvo por las tarjetas del centro, porque lo que se esta eligiendo es el
-- escritorio de verdad que hay detras. Un `blur` sobre esta capa emborronaria
-- justo eso — la previsualizacion — que es lo unico que hay que ver.
hl.layer_rule({
    name  = "vista-escritorios",
    match = { namespace = "vista-escritorios" },
    animation = "fade",
})

-- Las cuatro superficies de waybar: la barra, el dock y sus dos lineas-tirador.
for _, capa in ipairs({ "waybar-main", "waybar-trigger", "waybar-dock", "waybar-dock-trigger" }) do
    hl.layer_rule({
        name  = capa,
        match = { namespace = capa },
        animation = "fade",
    })
end

#!/usr/bin/env python3
"""
hypr/scripts/sonido-panel.py

El menu de sonido que cuelga de la barra al hacer clic en el volumen: por donde
sale el sonido (audifonos, parlantes, la pantalla) y que microfono se usa, cada
uno a un clic. Es la misma capa que la del Wi-Fi y el Bluetooth
(lib/panel_capa.py); lo que sabe de sonido vive en lib/sonido_salidas.py, que
explica por que se cambia la PREDETERMINADA y no la salida de una app, por que
el microfono sigue a unos audifonos USB y no a unos Bluetooth, y que pasa si
unos Bluetooth no aceptan el audio.

LO QUE ENSEÑA
-------------
  - SALIDA: la que suena, con su volumen, y las demas con «Usar». El
    interruptor de arriba silencia o devuelve el sonido.
  - MICROFONO: el que se usa, con su volumen y un boton para silenciarlo, y los
    demas con «Usar».
  - Abajo, «Ajustes avanzados» (pavucontrol, si esta) para lo que esto no
    cubre: el volumen de cada app, el perfil de una tarjeta.

USO
---
    sonido-panel.py           abre el panel (o lo cierra si ya esta abierto)
    sonido-panel.py --ver     lo que enseñaria, en texto, sin abrir nada
"""

import os
import shutil
import subprocess
import sys
import threading

RAIZ = os.path.dirname(os.path.realpath(__file__))
sys.path.insert(0, os.path.join(RAIZ, "lib"))

import sonido_salidas as ss  # noqa: E402

REFRESCO_MS = 2000
G_VOL = "\U000F057E"
G_MUDO = "\U000F075F"
G_MICRO_OFF = "\U000F036D"
G_AJUSTES = "\U000F0493"
G_AVISO = "\U000F0026"


def css_deslizador(C=None):
    """El deslizador del volumen, de la paleta (como todo lo del panel)."""
    from panel_estilo import _hex, _rgba
    if C is None:
        import dibujo
        C = dibujo.C
    v = {k: _hex(c) for k, c in C.items()}
    return f"""
    scale {{ padding: 6px 0; }}
    scale trough {{ min-height: 6px; border-radius: 3px; border: none;
                    background-color: {v['apagado']}; }}
    scale highlight {{ border-radius: 3px; border: none;
                       background-image: linear-gradient(90deg, {v['violeta']}, {v['neon']}); }}
    scale slider {{ min-width: 14px; min-height: 14px; margin: -5px; border-radius: 50%;
                    border: none; background-image: none; background-color: {v['luz']};
                    box-shadow: 0 0 6px {_rgba(C['neon'], .6)}; }}
    """


def avisar(titulo, texto):
    try:
        subprocess.Popen(["notify-send", "-a", "Sonido", titulo, texto],
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except OSError:
        print("%s: %s" % (titulo, texto), file=sys.stderr)


def avanzado():
    if shutil.which("pavucontrol"):
        subprocess.Popen([os.path.join(RAIZ, "lanzar.sh"), "pavucontrol"],
                         start_new_session=True,
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        return True
    return False


def abrir_panel():
    try:
        import panel_capa as pc
    except (ImportError, ValueError):
        # waybar se traga el error del clic: se dice, y se abre pavucontrol.
        avisar("Falta gtk-layer-shell",
               "Sin él, el panel de sonido no puede abrirse.\n"
               "sudo pacman -S gtk-layer-shell")
        return 0 if avanzado() else 1
    if not pc.solo_wayland():
        print("sonido-panel: hace falta una sesion Wayland", file=sys.stderr)
        return 1
    GLib, Gtk, Pango = pc.GLib, pc.Gtk, pc.Pango
    etiqueta, boton, caja = pc.etiqueta, pc.boton, pc.caja

    class Panel(pc.PanelCapa):
        def __init__(self):
            super().__init__("sonido-panel", G_VOL, "Sonido", extra_css=css_deslizador())
            self.firma = None
            self.cambiando = None       # nombre del nodo mientras se cambia
            self.arrastrando = False    # moviendo un deslizador: no repintar
            if shutil.which("pavucontrol"):
                botones = caja(espacio=8)
                botones.pack_end(boton(G_AJUSTES + "  Ajustes avanzados", self._avanzado,
                                       ("suave",)), False, False, 0)
                self.pie.pack_start(botones, False, False, 2)
            self.repintar(forzar=True)
            GLib.timeout_add(REFRESCO_MS, self._refresco)

        def _refresco(self):
            self.repintar()
            return True

        # --- Pintar ------------------------------------------------------------

        def repintar(self, forzar=False):
            if self.arrastrando:
                return
            datos = ss.leer()
            if datos is None:
                self.cabecera(G_MUDO, "no contesta el servidor de sonido", apagado=True)
                self.vaciar_cuerpo()
                self.vacio(G_AVISO + "  PipeWire no contesta. Prueba a cerrar y volver a "
                           "entrar en la sesión.")
                self.terminar_cuerpo()
                return
            sal = ss.salidas(datos, ss.estados_pw())
            mic = ss.micros(datos)
            firma = repr((sal, mic, self.cambiando))
            if firma == self.firma and not forzar:
                return
            self.firma = firma

            actual = next((f for f in sal if f["actual"]), None)
            if actual is None:
                self.cabecera(G_MUDO, "sin salida", apagado=True)
                self.poner(self.interruptor, False, False)
            else:
                self.cabecera(G_MUDO if actual["mudo"] else G_VOL,
                              "Suena por: %s%s" % (actual["titulo"],
                                                   " (silenciado)" if actual["mudo"] else ""),
                              apagado=actual["mudo"])
                self.poner(self.interruptor, not actual["mudo"])

            self.vaciar_cuerpo()
            self.seccion("Salida")
            if not sal:
                self.vacio("No hay ninguna salida de sonido.")
            for f in sal:
                self.cuerpo.pack_start(self._fila(f, micro=False), False, False, 0)
            self.seccion("Micrófono")
            if not mic:
                self.vacio("No hay ningún micrófono.")
            for f in mic:
                self.cuerpo.pack_start(self._fila(f, micro=True), False, False, 0)
            self.terminar_cuerpo()

        def _fila(self, f, micro):
            externa = caja(vertical=True, espacio=8)
            ctx = externa.get_style_context()
            ctx.add_class("uso" if f["actual"] else "fila")
            if f["error"]:
                ctx.add_class("error")
            fila = caja(espacio=12)
            ico = etiqueta(G_MICRO_OFF if (micro and f["actual"] and f["mudo"]) else f["glifo"],
                           ("ico",), xalign=0.5)
            ico.set_valign(Gtk.Align.CENTER)
            fila.pack_start(ico, False, False, 0)

            textos = caja(vertical=True, espacio=1)
            nombre = etiqueta(f["titulo"], ("nombre",))
            nombre.set_ellipsize(Pango.EllipsizeMode.END)
            textos.pack_start(nombre, False, False, 0)
            if self.cambiando == f["nombre"]:
                detalle = "Cambiando…"
            elif f["error"]:
                detalle = "No recibe el sonido"
            else:
                detalle = f["detalle"]
            d = etiqueta(detalle, ("error-texto",) if f["error"] else ("detalle",))
            d.set_line_wrap(True)
            d.set_max_width_chars(28)
            textos.pack_start(d, False, False, 0)
            fila.pack_start(textos, True, True, 0)

            if f["actual"]:
                if micro:
                    fila.pack_end(boton("Activar" if f["mudo"] else "Silenciar",
                                        lambda: self._mudo(f, micro=True),
                                        ("lleno",) if f["mudo"] else ("suave",)),
                                  False, False, 0)
            elif self.cambiando is None:
                fila.pack_end(boton("Usar", lambda: self._usar(f, micro), ("suave",)),
                              False, False, 0)
            externa.pack_start(fila, False, False, 0)

            if f["actual"] and f["volumen"] is not None:
                externa.pack_start(self._deslizador(f, micro), False, False, 0)
            return externa

        def _deslizador(self, f, micro):
            c = caja(espacio=8)
            ajuste = Gtk.Adjustment(value=min(f["volumen"], 100), lower=0, upper=100,
                                    step_increment=5, page_increment=10)
            esc = Gtk.Scale(orientation=Gtk.Orientation.HORIZONTAL, adjustment=ajuste)
            esc.set_draw_value(False)
            esc.set_can_focus(False)
            cifra = etiqueta("%d%%" % f["volumen"], ("pila",))

            def movido(a):
                pct = int(round(a.get_value()))
                cifra.set_text("%d%%" % pct)
                ss.poner_volumen(f["nombre"], pct, micro=micro)

            def agarrar(*_):
                self.arrastrando = True

            def soltar(*_):
                self.arrastrando = False
                return False

            ajuste.connect("value-changed", movido)
            esc.connect("button-press-event", agarrar)
            esc.connect("button-release-event", lambda *_: GLib.timeout_add(300, soltar) and False)
            c.pack_start(esc, True, True, 0)
            c.pack_start(cifra, False, False, 0)
            return c

        # --- Hacer --------------------------------------------------------------

        def _usar(self, f, micro):
            if micro:
                ok, msg = ss.usar_micro(f["nombre"])
                if not ok:
                    self.avisar(msg, True)
                self.repintar(forzar=True)
                return
            self.cambiando = f["nombre"]
            self.repintar(forzar=True)

            def trabajo():
                ok, msg = ss.cambiar_con_red(f["nombre"])
                GLib.idle_add(fin, ok, msg)

            def fin(ok, msg):
                self.cambiando = None
                if not ok and msg:
                    self.avisar(msg, True, fijo=True)
                self.repintar(forzar=True)
                return False

            threading.Thread(target=trabajo, daemon=True).start()

        def _mudo(self, f, micro):
            ss.poner_mudo(f["nombre"], not f["mudo"], micro=micro)
            self.repintar(forzar=True)

        def al_interruptor(self, activo):
            datos = ss.leer()
            if datos and datos["salida"]:
                ss.poner_mudo(datos["salida"], not activo)
            self.repintar(forzar=True)

        def _avanzado(self):
            avanzado()
            self.close()

        def ocupado(self):
            # Cerrar a medio cambiar dejaria sin decir si el Bluetooth suena.
            return self.cambiando is not None or self.arrastrando

    return pc.lanzar("sonido-panel", Panel)


def main(argv):
    if argv == ["--ver"]:
        return ss.ver()
    if argv:
        print(__doc__.split("USO\n---\n", 1)[-1].rstrip(), file=sys.stderr)
        return 2
    return abrir_panel()


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

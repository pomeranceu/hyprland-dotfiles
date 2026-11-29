#!/usr/bin/env python3
"""hyprtheme – desktopové widgety (GTK3 + gtk-layer-shell).

Widgety žijí ve vrstvě BOTTOM (nad tapetou, pod okny). Rozvržení a sada widgetů
pochází z aktivního profilu (~/.config/hyprtheme/widgets.json), vzhled z palety
(~/.config/hyprtheme/widgets.css).

Skupiny viditelnosti:
  home   – jen na domovské ploše (ws 11)
  empty  – na běžné ploše 1–10, dokud na ní není žádné okno
Signály:  SIGUSR1 = znovu načíst config + CSS,  SIGTERM = ukončit.
"""
import datetime, hashlib, json, math, os, signal, socket, subprocess, sys, threading, time
import urllib.parse, urllib.request
import re

import gi
gi.require_version("Gtk", "3.0")
gi.require_version("Gdk", "3.0")
gi.require_version("GtkLayerShell", "0.1")
gi.require_version("GdkPixbuf", "2.0")
from gi.repository import Gdk, GdkPixbuf, GLib, Gtk, GtkLayerShell, Pango

try:
    gi.require_version("Playerctl", "2.0")
    from gi.repository import Playerctl
except (ValueError, ImportError):
    Playerctl = None

HOME = os.path.expanduser("~")
STATE = os.path.join(HOME, ".config/hyprtheme")
CACHE = os.path.join(HOME, ".cache/hyprtheme")
CFG_FILE = os.path.join(STATE, "widgets.json")
CSS_FILE = os.path.join(STATE, "widgets.css")
PALETTE_FILE = os.path.join(STATE, "palette.json")
SETTINGS_FILE = os.path.join(STATE, "settings.env")
HOME_WS = 11
os.makedirs(CACHE, exist_ok=True)

DNY = ["pondělí", "úterý", "středa", "čtvrtek", "pátek", "sobota", "neděle"]
DNY_KR = ["Po", "Út", "St", "Čt", "Pá", "So", "Ne"]
MESICE_GEN = ["ledna", "února", "března", "dubna", "května", "června", "července", "srpna", "září", "října", "listopadu", "prosince"]
MESICE = ["leden", "únor", "březen", "duben", "květen", "červen", "červenec", "srpen", "září", "říjen", "listopad", "prosinec"]


def log(*a):
    print(time.strftime("%H:%M:%S"), *a, flush=True)


def read_settings():
    s = {}
    try:
        with open(SETTINGS_FILE) as f:
            for line in f:
                line = line.strip()
                if line and not line.startswith("#") and "=" in line:
                    k, v = line.split("=", 1)
                    s[k.strip()] = v.strip().strip('"').strip("'")
    except FileNotFoundError:
        pass
    return s


def load_palette():
    try:
        with open(PALETTE_FILE) as f:
            return json.load(f)
    except Exception:
        return {"bg": "#16161e", "fg": "#e6e6f0", "accent": "#f5a9ce", "accent2": "#b4b8f5",
                "accent3": "#7fd0f5", "gold": "#f0c871", "surface": "#24242e", "overlay": "#44444f", "muted": "#888899"}


def hex_rgb(h, a=1.0):
    h = h.lstrip("#")
    return (int(h[0:2], 16) / 255, int(h[2:4], 16) / 255, int(h[4:6], 16) / 255, a)


def rounded_rect(cr, x, y, w, h, r):
    r = min(r, h / 2, w / 2)
    cr.new_sub_path()
    cr.arc(x + w - r, y + r, r, -math.pi / 2, 0)
    cr.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
    cr.arc(x + r, y + h - r, r, math.pi / 2, math.pi)
    cr.arc(x + r, y + r, r, math.pi, 1.5 * math.pi)
    cr.close_path()


def lbl(text="", cls=None, xalign=0.0, ellipsize=False, width_chars=None):
    l = Gtk.Label(label=text)
    l.set_xalign(xalign)
    if cls:
        for c in cls.split():
            l.get_style_context().add_class(c)
    if ellipsize:
        l.set_ellipsize(Pango.EllipsizeMode.END)
    if width_chars:
        l.set_max_width_chars(width_chars)
        l.set_width_chars(width_chars)
    return l


# ============================================================== základ ====
class Widget(Gtk.Window):
    kind = "widget"
    card = True

    def __init__(self, spec, app):
        super().__init__()
        self.spec, self.app, self.P = spec, app, app.palette
        self._timers = []
        self.active = False
        screen = self.get_screen()
        visual = screen.get_rgba_visual()
        if visual:
            self.set_visual(visual)
        self.set_app_paintable(True)

        GtkLayerShell.init_for_window(self)
        GtkLayerShell.set_namespace(self, "hyprtheme-" + self.kind)
        GtkLayerShell.set_layer(self, GtkLayerShell.Layer.BOTTOM)
        GtkLayerShell.set_keyboard_mode(self, GtkLayerShell.KeyboardMode.NONE)
        anchors = spec.get("anchor", "top left").split()
        edges = {"top": GtkLayerShell.Edge.TOP, "bottom": GtkLayerShell.Edge.BOTTOM,
                 "left": GtkLayerShell.Edge.LEFT, "right": GtkLayerShell.Edge.RIGHT}
        for name, edge in edges.items():
            GtkLayerShell.set_anchor(self, edge, name in anchors)
        mt, mr, mb, ml = (spec.get("margin", [0, 0, 0, 0]) + [0, 0, 0, 0])[:4]
        for edge, m in ((edges["top"], mt), (edges["right"], mr), (edges["bottom"], mb), (edges["left"], ml)):
            GtkLayerShell.set_margin(self, edge, int(m))

        self.box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        ctx = self.box.get_style_context()
        ctx.add_class("widget")
        ctx.add_class(self.kind)
        if self.card and spec.get("card", True):
            ctx.add_class("card")
        if spec.get("class"):
            ctx.add_class(spec["class"])
        w, h = spec.get("size", [-1, -1])
        self.box.set_size_request(w, h)
        self.add(self.box)
        self.build()
        self.box.show_all()

    # podtřídy
    def build(self): ...
    def refresh(self): ...
    def wants_visible(self):
        return True

    def every(self, ms, fn):
        self._timers.append((ms, fn))

    def activate(self, on):
        if on == self.active:
            return
        self.active = on
        if on:
            self.refresh()
            self._ids = [GLib.timeout_add(ms, self._tick, fn) for ms, fn in self._timers]
        else:
            for i in getattr(self, "_ids", []):
                GLib.source_remove(i)
            self._ids = []

    def _tick(self, fn):
        try:
            fn()
        except Exception as e:  # widget nesmí shodit celý daemon
            log("chyba", self.kind, e)
        return True


# =============================================================== hodiny ====
class Clock(Widget):
    kind = "clock"
    card = False

    def build(self):
        self.big = self.spec.get("style") == "center"
        if self.big:
            self.box.get_style_context().add_class("center")
        top = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=6)
        self.time = lbl("", "clock-time", 0.5 if self.big else 0)
        self.sec = lbl("", "clock-sec")
        self.sec.set_valign(Gtk.Align.END)
        top.pack_start(self.time, False, False, 0)
        if self.spec.get("seconds", not self.big):
            top.pack_start(self.sec, False, False, 0)
        if self.big:
            top.set_halign(Gtk.Align.CENTER)
        self.date = lbl("", "clock-date", 0.5 if self.big else 0)
        self.greet = lbl("", "clock-greet", 0.5 if self.big else 0)
        self.box.pack_start(top, False, False, 0)
        self.box.pack_start(self.date, False, False, 0)
        if self.spec.get("greeting", True):
            self.box.pack_start(self.greet, False, False, 0)
        self.every(1000, self.refresh)

    def refresh(self):
        n = datetime.datetime.now()
        self.time.set_text(n.strftime("%H:%M"))
        self.sec.set_text(n.strftime("%S"))
        self.date.set_text("%s, %d. %s" % (DNY[n.weekday()], n.day, MESICE_GEN[n.month - 1]))
        h = n.hour
        g = ("dobrou noc" if h < 5 else "dobré ráno" if h < 9 else "dobré dopoledne" if h < 12
             else "dobré odpoledne" if h < 18 else "dobrý večer" if h < 22 else "dobrou noc")
        self.greet.set_text("%s, %s  %s" % (g, os.environ.get("USER", ""), self.spec.get("mark", "✿")))


# ============================================================= kalendář ====
class Calendar(Widget):
    kind = "calendar"

    def build(self):
        self.title = lbl("", "cal-title")
        self.box.pack_start(self.title, False, False, 0)
        self.grid = Gtk.Grid(column_homogeneous=True, row_spacing=2, column_spacing=2)
        self.grid.get_style_context().add_class("cal-grid")
        self.box.pack_start(self.grid, True, True, 0)
        self.cells = []
        for c, d in enumerate(DNY_KR):
            self.grid.attach(lbl(d, "cal-head" + (" weekend" if c > 4 else ""), 0.5), c, 0, 1, 1)
        for r in range(6):
            row = []
            for c in range(7):
                l = lbl("", "cal-day", 0.5)
                self.grid.attach(l, c, r + 1, 1, 1)
                row.append(l)
            self.cells.append(row)
        self.shown = None
        self.every(30000, self.refresh)

    def refresh(self):
        today = datetime.date.today()
        if self.shown == today:
            return
        self.shown = today
        self.title.set_text("%s  %d" % (MESICE[today.month - 1], today.year))
        first = today.replace(day=1)
        start = first - datetime.timedelta(days=first.weekday())
        for r in range(6):
            for c in range(7):
                d = start + datetime.timedelta(days=r * 7 + c)
                cell = self.cells[r][c]
                ctx = cell.get_style_context()
                for k in ("today", "other", "weekend"):
                    ctx.remove_class(k)
                cell.set_text(str(d.day))
                if d.month != today.month:
                    ctx.add_class("other")
                elif c > 4:
                    ctx.add_class("weekend")
                if d == today:
                    ctx.add_class("today")
                cell.set_visible(not (r == 5 and d.month != today.month and d.day < 15 and c == 0) or True)


# =============================================================== hudba ====
class Art(Gtk.DrawingArea):
    """Obal alba se zaoblenými rohy (GTK3 neumí ořezat obrázek přes CSS)."""

    def __init__(self, size, P):
        super().__init__()
        self.size, self.P, self.pix = size, P, None
        self.set_size_request(size, size)
        self.connect("draw", self.draw)

    def set_file(self, path):
        try:
            pb = GdkPixbuf.Pixbuf.new_from_file(path)
            w, h = pb.get_width(), pb.get_height()
            s = min(w, h)
            pb = pb.new_subpixbuf((w - s) // 2, (h - s) // 2, s, s)
            self.pix = pb.scale_simple(self.size, self.size, GdkPixbuf.InterpType.BILINEAR)
        except Exception:
            self.pix = None
        self.queue_draw()

    def draw(self, _w, cr):
        s = self.size
        rounded_rect(cr, 0, 0, s, s, 12)
        if self.pix:
            cr.save()
            cr.clip()
            Gdk.cairo_set_source_pixbuf(cr, self.pix, 0, 0)
            cr.paint()
            cr.restore()
        else:
            cr.set_source_rgba(*hex_rgb(self.P["surface"], 0.85))
            cr.fill()
            cr.set_source_rgba(*hex_rgb(self.P["accent"], 0.9))
            cr.select_font_face("FantasqueSansM Nerd Font Propo")
            cr.set_font_size(s * 0.42)
            ext = cr.text_extents("\U000F075A")
            cr.move_to((s - ext.width) / 2 - ext.x_bearing, (s - ext.height) / 2 - ext.y_bearing)
            cr.show_text("\U000F075A")  # 󰝚


class Progress(Gtk.DrawingArea):
    def __init__(self, P, height=5):
        super().__init__()
        self.P, self.frac = P, 0.0
        self.set_size_request(-1, height)
        self.connect("draw", self.draw)

    def set(self, f):
        f = max(0.0, min(1.0, f))
        if abs(f - self.frac) > 0.001:
            self.frac = f
            self.queue_draw()

    def draw(self, w, cr):
        W, H = w.get_allocated_width(), w.get_allocated_height()
        rounded_rect(cr, 0, 0, W, H, H / 2)
        cr.set_source_rgba(*hex_rgb(self.P["overlay"], 0.55))
        cr.fill()
        if self.frac > 0:
            import cairo
            g = cairo.LinearGradient(0, 0, W, 0)
            g.add_color_stop_rgba(0, *hex_rgb(self.P["accent"]))
            g.add_color_stop_rgba(1, *hex_rgb(self.P["accent2"]))
            rounded_rect(cr, 0, 0, max(H, W * self.frac), H, H / 2)
            cr.set_source(g)
            cr.fill()


class Cava:
    """Jeden sdílený proces cava (raw ascii na stdout) pro všechny hudební karty; běží jen když něco hraje."""
    BARS = 28
    proc, users, levels = None, set(), [0.0] * BARS

    @classmethod
    def want(cls, viz, on):
        (cls.users.add if on else cls.users.discard)(viz)
        if cls.users and not cls.proc:
            cls._start()
        elif not cls.users and cls.proc:
            cls.proc.terminate()
            cls.proc = None
            cls.levels = [0.0] * cls.BARS
            for v in list(viz.__class__.all):
                v.queue_draw()

    @classmethod
    def _start(cls):
        conf = os.path.join(CACHE, "cava.conf")
        with open(conf, "w") as f:
            f.write("[general]\nbars = %d\nframerate = 30\n[output]\nmethod = raw\nraw_target = /dev/stdout\n"
                    "data_format = ascii\nascii_max_range = 100\nbar_delimiter = 59\nframe_delimiter = 10\n"
                    "[smoothing]\nnoise_reduction = 70\n" % cls.BARS)
        try:
            cls.proc = subprocess.Popen(["cava", "-p", conf], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, bufsize=0)
        except OSError as e:  # cava není nainstalovaná → čáry zůstanou ploché
            log("cava:", e)
            cls.users.clear()
            return
        proc = cls.proc
        GLib.io_add_watch(proc.stdout, GLib.PRIORITY_DEFAULT, GLib.IO_IN | GLib.IO_HUP, cls._read, proc)

    @classmethod
    def _read(cls, src, cond, proc):
        line = src.readline() if cond & GLib.IO_IN else b""
        if not line or proc is not cls.proc:
            return False
        try:
            vals = [int(x) / 100 for x in line.decode().strip().strip(";").split(";")]
        except ValueError:
            return True
        if len(vals) == cls.BARS:
            cls.levels = vals
            for v in cls.users:
                v.queue_draw()
        return True


class Viz(Gtk.DrawingArea):
    """Poskakující sloupečky podle zvuku (data z Cava)."""
    all = set()

    def __init__(self, P, height=26):
        super().__init__()
        self.P = P
        self.set_size_request(-1, height)
        self.connect("draw", self.draw)
        Viz.all.add(self)

    def draw(self, w, cr):
        import cairo
        W, H = w.get_allocated_width(), w.get_allocated_height()
        n = Cava.BARS
        step = W / n
        bw = max(2.0, step * 0.55)
        g = cairo.LinearGradient(0, H, 0, 0)
        g.add_color_stop_rgba(0, *hex_rgb(self.P["accent"]))
        g.add_color_stop_rgba(1, *hex_rgb(self.P["accent2"]))
        for i, lv in enumerate(Cava.levels):
            h = max(bw, lv * H)  # klid = tečky
            rounded_rect(cr, i * step + (step - bw) / 2, H - h, bw, h, bw / 2)
        cr.set_source(g)
        cr.fill()


class Music(Widget):
    kind = "music"

    def build(self):
        row = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=14)
        self.art = Art(self.spec.get("art", 76), self.P)
        row.pack_start(self.art, False, False, 0)
        col = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=2)
        col.set_valign(Gtk.Align.CENTER)
        self.title = lbl("", "music-title", ellipsize=True, width_chars=18)
        self.artist = lbl("", "music-artist", ellipsize=True, width_chars=18)
        col.pack_start(self.title, False, False, 0)
        col.pack_start(self.artist, False, False, 0)
        btns = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=4)
        btns.set_margin_top(6)
        self.b_prev = self._btn("\U000F04AE", lambda *_: self._call("previous"))  # 󰒮
        self.b_play = self._btn("\U000F040A", lambda *_: self._call("play_pause"), "play")  # 󰐊
        self.b_next = self._btn("\U000F04AD", lambda *_: self._call("next"))  # 󰒭
        for b in (self.b_prev, self.b_play, self.b_next):
            btns.pack_start(b, False, False, 0)
        self.time_lbl = lbl("", "music-time", 1.0)
        btns.pack_end(self.time_lbl, False, False, 0)
        col.pack_start(btns, False, False, 0)
        row.pack_start(col, True, True, 0)
        self.box.pack_start(row, True, True, 0)
        self.viz = Viz(self.P)
        self.viz.set_margin_top(10)
        self.box.pack_start(self.viz, False, False, 0)
        self.bar = Progress(self.P)
        self.bar.set_margin_top(10)
        self.box.pack_start(self.bar, False, False, 0)
        self.player, self.art_url = None, None
        self.manager = None
        if Playerctl:
            try:
                self.manager = Playerctl.PlayerManager()
                self.manager.connect("name-appeared", self._on_name)
                self.manager.connect("player-vanished", self._on_vanish)
                for name in self.manager.props.player_names:
                    self._on_name(self.manager, name)
            except Exception as e:
                log("playerctl:", e)
        self.every(1000, self.tick)

    def _btn(self, glyph, cb, cls=None):
        b = Gtk.Button(label=glyph)
        b.set_relief(Gtk.ReliefStyle.NONE)
        b.get_style_context().add_class("music-btn")
        if cls:
            b.get_style_context().add_class(cls)
        b.connect("clicked", cb)
        b.set_can_focus(False)
        return b

    def _on_name(self, manager, name):
        try:
            p = Playerctl.Player.new_from_name(name)
            p.connect("metadata", lambda *_: GLib.idle_add(self.refresh))
            p.connect("playback-status", lambda *_: GLib.idle_add(self.refresh))
            manager.manage_player(p)
        except Exception as e:
            log("player:", e)
        GLib.idle_add(self.refresh)
        GLib.idle_add(self.app.update_visibility)

    def _on_vanish(self, *_):
        GLib.idle_add(self.refresh)
        GLib.idle_add(self.app.update_visibility)

    def _pick(self):
        if not self.manager:
            return None
        players = list(self.manager.props.players)
        playing = [p for p in players if p.props.playback_status == Playerctl.PlaybackStatus.PLAYING]
        return (playing or players or [None])[0]

    def is_playing(self):
        p = self._pick()
        return bool(p and p.props.playback_status == Playerctl.PlaybackStatus.PLAYING)

    def wants_visible(self):
        return self.is_playing() if self.spec.get("only_when_playing") else True

    def _call(self, what):
        p = self._pick()
        try:
            if p:
                getattr(p, what)()
        except Exception as e:
            log("music:", e)

    def refresh(self):
        p = self._pick()
        self.player = p
        if not p:
            self.title.set_text("nic nehraje")
            self.artist.set_text("ticho… ♪")
            self.time_lbl.set_text("")
            self.bar.set(0)
            self.b_play.set_label("\U000F040A")
            Cava.want(self.viz, False)
            if self.art_url is not None:
                self.art_url = None
                self.art.set_file(None)
            return False
        try:
            title = p.get_title() or "—"
            artist = p.get_artist() or p.props.player_name
        except Exception:
            title, artist = "—", ""
        self.title.set_text(title)
        self.artist.set_text(artist)
        playing = p.props.playback_status == Playerctl.PlaybackStatus.PLAYING
        self.b_play.set_label("\U000F03E4" if playing else "\U000F040A")  # 󰏤 / 󰐊
        Cava.want(self.viz, playing)
        try:
            url = p.print_metadata_prop("mpris:artUrl") or ""
        except Exception:
            url = ""
        if url != self.art_url:
            self.art_url = url
            self._load_art(url)
        self.tick()
        return False

    def tick(self):
        p = self.player
        if not p:
            return
        try:
            length = int(p.print_metadata_prop("mpris:length") or 0)
            pos = p.get_position()
        except Exception:
            length, pos = 0, 0
        if length > 0:
            self.bar.set(pos / length)
            f = lambda us: "%d:%02d" % (us // 60_000_000, (us // 1_000_000) % 60)
            self.time_lbl.set_text("%s / %s" % (f(pos), f(length)))
        else:
            self.bar.set(0)
            self.time_lbl.set_text("")

    def _load_art(self, url):
        if not url:
            self.art.set_file(None)
            return
        if url.startswith("file://"):
            self.art.set_file(urllib.parse.unquote(url[7:]))
            return
        if url.startswith("http"):
            path = os.path.join(CACHE, "art-" + hashlib.sha1(url.encode()).hexdigest()[:16])

            def fetch():
                try:
                    if not os.path.exists(path):
                        req = urllib.request.Request(url, headers={"User-Agent": "hyprtheme-widgets"})
                        part = "%s.%d.part" % (path, threading.get_ident())  # vlastní .part na vlákno: víc karet stahuje naráz
                        with urllib.request.urlopen(req, timeout=8) as r, open(part, "wb") as f:
                            f.write(r.read(4_000_000))
                        os.replace(part, path)
                    GLib.idle_add(self.art.set_file, path)
                except Exception as e:
                    log("art:", e)
            threading.Thread(target=fetch, daemon=True).start()


# ======================================================== systémové info ====
class Bar(Gtk.DrawingArea):
    def __init__(self, P, c1, c2):
        super().__init__()
        self.P, self.c1, self.c2, self.frac = P, c1, c2, 0.0
        self.set_size_request(-1, 6)
        self.set_valign(Gtk.Align.CENTER)
        self.connect("draw", self.draw)

    def set(self, f):
        self.frac = max(0.0, min(1.0, f))
        self.queue_draw()

    def draw(self, w, cr):
        import cairo
        W, H = w.get_allocated_width(), w.get_allocated_height()
        rounded_rect(cr, 0, 0, W, H, H / 2)
        cr.set_source_rgba(*hex_rgb(self.P["overlay"], 0.5))
        cr.fill()
        g = cairo.LinearGradient(0, 0, W, 0)
        g.add_color_stop_rgba(0, *hex_rgb(self.P[self.c1]))
        g.add_color_stop_rgba(1, *hex_rgb(self.P[self.c2]))
        rounded_rect(cr, 0, 0, max(H, W * self.frac), H, H / 2)
        cr.set_source(g)
        cr.fill()


def find_temp_input():
    base = "/sys/class/hwmon"
    try:
        for h in sorted(os.listdir(base)):
            d = os.path.join(base, h)
            name = open(os.path.join(d, "name")).read().strip()
            if name in ("coretemp", "k10temp", "zenpower", "applesmc", "cpu_thermal"):
                for f in sorted(os.listdir(d)):
                    if f.startswith("temp") and f.endswith("_input"):
                        return os.path.join(d, f)
    except Exception:
        pass
    for z in range(10):
        p = "/sys/class/thermal/thermal_zone%d/temp" % z
        if os.path.exists(p):
            return p
    return None


class Sysmon(Widget):
    kind = "sysmon"
    ROWS = [("cpu", "\U000F0EE0", "CPU", "accent", "accent2"),      # 󰻠
            ("ram", "\U000F035B", "RAM", "accent2", "accent3"),     # 󰍛
            ("temp", "\U000F050F", "TEPLOTA", "gold", "accent"),    # 󰔏
            ("disk", "\U000F02CA", "DISK /", "accent3", "accent")]  # 󰋊

    def build(self):
        head = Gtk.Box(spacing=8)
        head.pack_start(lbl("systém", "w-title"), False, False, 0)
        self.uptime = lbl("", "w-sub", 1.0)
        head.pack_end(self.uptime, False, False, 0)
        self.box.pack_start(head, False, False, 0)
        grid = Gtk.Grid(row_spacing=7, column_spacing=10)
        grid.set_margin_top(8)
        self.bars, self.vals = {}, {}
        for i, (key, icon, name, c1, c2) in enumerate(self.ROWS):
            grid.attach(lbl(icon, "sys-icon sys-" + key), 0, i, 1, 1)
            grid.attach(lbl(name, "sys-name"), 1, i, 1, 1)
            b = Bar(self.P, c1, c2)
            b.set_hexpand(True)
            grid.attach(b, 2, i, 1, 1)
            v = lbl("", "sys-val", 1.0)
            v.set_width_chars(7)
            grid.attach(v, 3, i, 1, 1)
            self.bars[key], self.vals[key] = b, v
        self.box.pack_start(grid, True, True, 0)
        self.prev = None
        self.temp_path = find_temp_input()
        self.every(2000, self.refresh)

    def refresh(self):
        with open("/proc/stat") as f:
            v = list(map(int, f.readline().split()[1:9]))
        idle, total = v[3] + v[4], sum(v)
        cpu = 0.0
        if self.prev:
            dt, di = total - self.prev[0], idle - self.prev[1]
            cpu = (dt - di) / dt if dt > 0 else 0
        self.prev = (total, idle)
        self.bars["cpu"].set(cpu)
        self.vals["cpu"].set_text("%d %%" % round(cpu * 100))

        mem = {}
        with open("/proc/meminfo") as f:
            for line in f:
                k, val = line.split(":", 1)
                mem[k] = int(val.split()[0])
        used = mem["MemTotal"] - mem["MemAvailable"]
        self.bars["ram"].set(used / mem["MemTotal"])
        self.vals["ram"].set_text("%.1f G" % (used / 1048576))

        t = None
        if self.temp_path:
            try:
                t = int(open(self.temp_path).read()) / 1000
            except Exception:
                t = None
        self.bars["temp"].set((t or 0) / 100)
        self.vals["temp"].set_text("%d °C" % t if t is not None else "n/a")

        st = os.statvfs("/")
        frac = 1 - st.f_bavail / st.f_blocks if st.f_blocks else 0
        self.bars["disk"].set(frac)
        self.vals["disk"].set_text("%d %%" % round(frac * 100))

        up = float(open("/proc/uptime").read().split()[0])
        d, h, m = int(up // 86400), int(up % 86400 // 3600), int(up % 3600 // 60)
        self.uptime.set_text("\U000F0150 " + ("%dd %dh" % (d, h) if d else "%dh %dm" % (h, m)))


# ================================================================ počasí ====
WMO = {0: ("jasno", "\U000F0599", "\U000F0594"), 1: ("skoro jasno", "\U000F0595", "\U000F0F31"),
       2: ("polojasno", "\U000F0595", "\U000F0F31"), 3: ("zataženo", "\U000F0590", "\U000F0590"),
       45: ("mlha", "\U000F0591", "\U000F0591"), 48: ("námraza a mlha", "\U000F0591", "\U000F0591"),
       51: ("slabé mrholení", "\U000F0597", "\U000F0597"), 53: ("mrholení", "\U000F0597", "\U000F0597"),
       55: ("husté mrholení", "\U000F0597", "\U000F0597"), 56: ("mrznoucí mrholení", "\U000F0597", "\U000F0597"),
       57: ("mrznoucí mrholení", "\U000F0597", "\U000F0597"), 61: ("slabý déšť", "\U000F0597", "\U000F0597"),
       63: ("déšť", "\U000F0596", "\U000F0596"), 65: ("silný déšť", "\U000F0596", "\U000F0596"),
       66: ("mrznoucí déšť", "\U000F0596", "\U000F0596"), 67: ("mrznoucí déšť", "\U000F0596", "\U000F0596"),
       71: ("slabé sněžení", "\U000F0598", "\U000F0598"), 73: ("sněžení", "\U000F0598", "\U000F0598"),
       75: ("husté sněžení", "\U000F0598", "\U000F0598"), 77: ("sněhová zrna", "\U000F0598", "\U000F0598"),
       80: ("přeháňky", "\U000F0596", "\U000F0596"), 81: ("přeháňky", "\U000F0596", "\U000F0596"),
       82: ("prudké přeháňky", "\U000F0596", "\U000F0596"), 85: ("sněhové přeháňky", "\U000F0598", "\U000F0598"),
       86: ("sněhové přeháňky", "\U000F0598", "\U000F0598"), 95: ("bouřka", "\U000F0593", "\U000F0593"),
       96: ("bouřka s kroupami", "\U000F0593", "\U000F0593"), 99: ("bouřka s kroupami", "\U000F0593", "\U000F0593")}

TZ_CITY = {"Europe/Prague": ("Praha", 50.088, 14.4208), "Europe/Bratislava": ("Bratislava", 48.1482, 17.1067),
           "Europe/Vienna": ("Vídeň", 48.2085, 16.3721), "Europe/Berlin": ("Berlín", 52.5244, 13.4105),
           "Europe/London": ("Londýn", 51.5085, -0.1257)}


class Weather(Widget):
    kind = "weather"
    REFRESH_S = 20 * 60

    def build(self):
        row = Gtk.Box(spacing=14)
        self.icon = lbl("", "wx-icon", 0.5)
        row.pack_start(self.icon, False, False, 0)
        col = Gtk.Box(orientation=Gtk.Orientation.VERTICAL)
        col.set_valign(Gtk.Align.CENTER)
        self.temp = lbl("…", "wx-temp")
        self.desc = lbl("načítám počasí", "wx-desc", ellipsize=True, width_chars=16)
        col.pack_start(self.temp, False, False, 0)
        col.pack_start(self.desc, False, False, 0)
        row.pack_start(col, True, True, 0)
        self.box.pack_start(row, True, True, 0)
        self.extra = lbl("", "wx-extra", ellipsize=True)
        self.extra.set_margin_top(6)
        self.box.pack_start(self.extra, False, False, 0)
        self.cache = os.path.join(CACHE, "weather.json")
        self.loading = False
        self.every(60_000, self.refresh)

    def location(self):
        s = read_settings()
        city = s.get("WEATHER_CITY", "").strip()
        if s.get("WEATHER_LAT") and s.get("WEATHER_LON"):
            return city or "poloha", float(s["WEATHER_LAT"]), float(s["WEATHER_LON"])
        if city:
            gfile = os.path.join(CACHE, "geo.json")
            try:
                g = json.load(open(gfile))
                if g.get("q") == city:
                    return g["name"], g["lat"], g["lon"]
            except Exception:
                pass
            q = urllib.parse.urlencode({"name": city, "count": 1, "language": "cs"})
            with urllib.request.urlopen("https://geocoding-api.open-meteo.com/v1/search?" + q, timeout=8) as r:
                res = json.load(r)["results"][0]
            json.dump({"q": city, "name": res["name"], "lat": res["latitude"], "lon": res["longitude"]}, open(gfile, "w"))
            return res["name"], res["latitude"], res["longitude"]
        try:
            tz = os.path.realpath("/etc/localtime").split("zoneinfo/")[1]
        except Exception:
            tz = "Europe/Prague"
        return TZ_CITY.get(tz, TZ_CITY["Europe/Prague"])

    def refresh(self):
        data = None
        try:
            data = json.load(open(self.cache))
        except Exception:
            pass
        fresh = data and time.time() - data.get("_t", 0) < self.REFRESH_S
        if data:
            self.render(data, stale=not fresh)
        if not fresh and not self.loading:
            self.loading = True
            threading.Thread(target=self.fetch, daemon=True).start()

    def fetch(self):
        try:
            name, lat, lon = self.location()
            q = urllib.parse.urlencode({
                "latitude": lat, "longitude": lon, "timezone": "auto", "forecast_days": 1,
                "current": "temperature_2m,apparent_temperature,weather_code,is_day,wind_speed_10m,relative_humidity_2m",
                "daily": "temperature_2m_max,temperature_2m_min"})
            with urllib.request.urlopen("https://api.open-meteo.com/v1/forecast?" + q, timeout=10) as r:
                d = json.load(r)
            d["_t"], d["_name"] = time.time(), name
            with open(self.cache + ".part", "w") as f:
                json.dump(d, f)
            os.replace(self.cache + ".part", self.cache)
            GLib.idle_add(self.render, d, False)
        except Exception as e:
            log("počasí:", e)
            if not os.path.exists(self.cache):
                GLib.idle_add(self.offline)
        finally:
            self.loading = False

    def offline(self):
        self.icon.set_text("\U000F0590")
        self.temp.set_text("--°")
        self.desc.set_text("počasí nedostupné")
        self.extra.set_text("zkusím to znovu za chvíli")
        return False

    def render(self, d, stale=False):
        c = d["current"]
        code = int(c["weather_code"])
        desc, iday, inight = WMO.get(code, ("—", "\U000F0590", "\U000F0590"))
        self.icon.set_text(iday if c.get("is_day", 1) else inight)
        self.temp.set_text("%d°" % round(c["temperature_2m"]))
        self.desc.set_text("%s · %s" % (d.get("_name", ""), desc))
        dl = d.get("daily", {})
        mx = dl.get("temperature_2m_max", [None])[0]
        mn = dl.get("temperature_2m_min", [None])[0]
        parts = []
        if mx is not None:
            parts.append("↑%d° ↓%d°" % (round(mx), round(mn)))
        parts.append("pocit %d°" % round(c["apparent_temperature"]))
        parts.append("\U000F059D %d km/h" % round(c["wind_speed_10m"]))  # 󰖝
        self.extra.set_text("   ".join(parts) + ("  ·  offline" if stale and time.time() - d.get("_t", 0) > 3 * 3600 else ""))
        return False


# =========================================================== pixel duchové ====
GHOST = ["....######....", "..##########..", ".############.", ".##WW####WW##.", "##WWWW##WWWW##",
         "##WWPP##WWPP##", "##WWPP##WWPP##", "###WW####WW###", "##############", "##############",
         "##############", "##############"]
FEET = [["##.###..###.##", "#...##..##...#"], ["###.##..##.###", ".#...#..#...#."]]
SPARK = ["..#..", ".###.", "#####", ".###.", "..#.."]


class Ghosts(Widget):
    kind = "ghosts"
    card = False

    def build(self):
        self.px = int(self.spec.get("pixel", 4))
        self.count = int(self.spec.get("count", 3))
        w, h = self.spec.get("size", [320, 96])
        self.area = Gtk.DrawingArea()
        self.area.set_size_request(w, h)
        self.area.connect("draw", self.draw)
        self.box.pack_start(self.area, True, True, 0)
        self.t0 = time.monotonic()
        self.every(120, self.area.queue_draw)          # ~8 fps, jen když je widget vidět

    def refresh(self):
        self.area.queue_draw()

    def sprite(self, cr, rows, ox, oy, colors, look):
        px = self.px
        for y, row in enumerate(rows):
            for x, ch in enumerate(row):
                if ch == ".":
                    continue
                if ch == "P":
                    # zorničky se dívají doleva/doprava
                    if (x % 2 == 0) == (look > 0):
                        cr.set_source_rgba(*colors["P"])
                    else:
                        cr.set_source_rgba(*colors["W"])
                else:
                    cr.set_source_rgba(*colors[ch])
                cr.rectangle(ox + x * px, oy + y * px, px, px)
                cr.fill()

    def draw(self, w, cr):
        P = self.app.palette
        t = time.monotonic() - self.t0
        W, H = w.get_allocated_width(), w.get_allocated_height()
        names = self.spec.get("colors", ["accent", "accent2", "accent3"])
        gw = 14 * self.px
        gap = (W - self.count * gw) / (self.count + 1)
        for i in range(self.count):
            col = hex_rgb(P[names[i % len(names)]])
            colors = {"#": col, "W": hex_rgb(P["fg"]), "P": hex_rgb(P["bg"])}
            bob = math.sin(t * 2.0 + i * 1.7) * self.px * 1.5
            ox = gap + i * (gw + gap)
            oy = (H - 14 * self.px) / 2 + bob
            look = 1 if math.sin(t * 0.5 + i) > 0 else -1
            frame = int(t * 3 + i) % 2
            # stín
            cr.set_source_rgba(0, 0, 0, 0.18)
            cr.save()
            cr.translate(ox + gw / 2, H - self.px)
            cr.scale(gw / 2 * (1 - bob / (self.px * 8)), self.px)
            cr.arc(0, 0, 1, 0, 2 * math.pi)
            cr.restore()
            cr.fill()
            self.sprite(cr, GHOST + FEET[frame], ox, oy, colors, look)
        # třpytky
        gold = P.get("gold", "#f0c871")
        for k in range(4):
            phase = (t * 0.8 + k * 0.37) % 1.0
            alpha = math.sin(phase * math.pi)
            sx = (k * 97 + 23) % max(1, W - 10)
            sy = (k * 41 + 7) % max(1, H - 20)
            cr.set_source_rgba(*hex_rgb(gold, alpha * 0.9))
            p = max(1, self.px // 2)
            for y, row in enumerate(SPARK):
                for x, ch in enumerate(row):
                    if ch == "#":
                        cr.rectangle(sx + x * p, sy + y * p, p, p)
            cr.fill()


# ============================================================ obrázek ====
class Image(Widget):
    kind = "image"

    def build(self):
        size = self.spec.get("size", [200, 260])
        self.pix = None
        try:
            pb = GdkPixbuf.Pixbuf.new_from_file(os.path.expanduser(self.spec["path"]))
            sw, sh = pb.get_width(), pb.get_height()
            s = max(size[0] / sw, size[1] / sh)
            pb = pb.scale_simple(int(sw * s) + 1, int(sh * s) + 1, GdkPixbuf.InterpType.HYPER)
            self.pix = pb
        except Exception as e:
            log("image:", e)
        self.area = Gtk.DrawingArea()
        self.area.set_size_request(*size)
        self.area.connect("draw", self.draw)
        self.box.pack_start(self.area, True, True, 0)

    def draw(self, w, cr):
        W, H = w.get_allocated_width(), w.get_allocated_height()
        rounded_rect(cr, 0, 0, W, H, int(self.spec.get("radius", 16)))
        if self.pix:
            cr.save()
            cr.clip()
            Gdk.cairo_set_source_pixbuf(cr, self.pix, (W - self.pix.get_width()) / 2, (H - self.pix.get_height()) / 2)
            cr.paint()
            cr.restore()


KINDS = {"clock": Clock, "calendar": Calendar, "music": Music, "sysmon": Sysmon,
         "weather": Weather, "ghosts": Ghosts, "image": Image}


# ============================================================ aplikace ====
class App:
    def __init__(self):
        self.css = Gtk.CssProvider()
        Gtk.StyleContext.add_provider_for_screen(Gdk.Screen.get_default(), self.css,
                                                 Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)
        self.groups = {}
        self.state = {"ws": None, "windows": 1, "special": False}
        self._pending = None
        self.load()
        threading.Thread(target=self.listen, daemon=True).start()
        GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGUSR1, self.reload)
        GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGTERM, self.quit)
        GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGINT, self.quit)
        self.poll_state()

    def load(self):
        self.palette = load_palette()
        # Nightdrive: WIDGET_SCALE v settings.env zvětší všechny widgety (rozměry, okraje, písmo); profily jsou
        # z Archu s menší obrazovkou. Hodnoty do 2 px (okraje čar) zůstávají.
        try:
            scale = max(0.5, min(3.0, float(read_settings().get("WIDGET_SCALE", "1") or 1)))
        except ValueError:
            scale = 1.0
        px = lambda m: m.group(0) if float(m.group(1)) <= 2 else "%gpx" % round(float(m.group(1)) * scale, 1)
        try:
            css = open(CSS_FILE).read()
            if scale != 1:
                css = re.sub(r"(\d+(?:\.\d+)?)px", px, css)
            self.css.load_from_data(css.encode())
        except Exception as e:
            log("css:", e)
        try:
            cfg = json.load(open(CFG_FILE))
        except Exception as e:
            log("config:", e)
            cfg = {}
        if scale != 1:
            for group in cfg.values():
                for spec in group if isinstance(group, list) else []:
                    # rozměry celé; z okrajů jen svislé (horní, dolní): widgety pod sebou se odsunou o svou novou
                    # výšku, vodorovné okraje jsou umístění (duchové 730 px zleva) a zůstávají
                    if isinstance(spec.get("size"), list):
                        spec["size"] = [v if v < 0 else round(v * scale) for v in spec["size"]]
                    if isinstance(spec.get("margin"), list):
                        spec["margin"] = [round(v * scale) if i in (0, 2) and v > 0 else v for i, v in enumerate(spec["margin"])]
        for g in self.groups.values():
            for w in g:
                w.activate(False)
                w.destroy()
        self.groups = {}
        for group in ("home", "empty"):
            self.groups[group] = []
            for spec in cfg.get(group, []):
                cls = KINDS.get(spec.get("type"))
                if not cls:
                    continue
                try:
                    self.groups[group].append(cls(spec, self))
                except Exception as e:
                    log("widget", spec.get("type"), e)
        self.update_visibility()

    def reload(self, *_):
        log("reload")
        self.load()
        self.poll_state()
        return True

    def quit(self, *_):
        Gtk.main_quit()
        return False

    # ---------- Hyprland stav
    def poll_state(self):
        try:
            ws = json.loads(subprocess.check_output(["hyprctl", "-j", "activeworkspace"], timeout=2))
            mons = json.loads(subprocess.check_output(["hyprctl", "-j", "monitors"], timeout=2))
            special = any((m.get("specialWorkspace") or {}).get("id", 0) for m in mons if m.get("focused"))
            self.state = {"ws": ws.get("id"), "windows": ws.get("windows", 0), "special": special}
        except Exception as e:
            log("hyprctl:", e)
        self.update_visibility()
        return False

    def schedule(self):
        if self._pending:
            GLib.source_remove(self._pending)
        self._pending = GLib.timeout_add(70, self._fire)
        return False

    def _fire(self):
        self._pending = None
        self.poll_state()
        return False

    def update_visibility(self):
        s = self.state
        show = {"home": s["ws"] == HOME_WS,
                "empty": (s["ws"] is not None and 1 <= s["ws"] <= 10 and s["windows"] == 0 and not s["special"])}
        for group, widgets in self.groups.items():
            for w in widgets:
                vis = show[group] and w.wants_visible()
                if vis and not w.get_visible():
                    w.show()
                elif not vis and w.get_visible():
                    w.hide()
                w.activate(vis)
        return False

    def listen(self):
        sig = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE")
        path = os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/run/user/%d" % os.getuid()), "hypr", sig or "", ".socket2.sock")
        interesting = ("workspace", "workspacev2", "openwindow", "closewindow", "movewindow", "movewindowv2",
                       "activespecial", "activespecialv2", "focusedmon", "focusedmonv2", "destroyworkspace",
                       "createworkspace", "configreloaded")
        while True:
            try:
                s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
                s.connect(path)
                buf = b""
                while True:
                    chunk = s.recv(4096)
                    if not chunk:
                        break
                    buf += chunk
                    *lines, buf = buf.split(b"\n")
                    if any(l.split(b">>", 1)[0].decode(errors="ignore") in interesting for l in lines):
                        GLib.idle_add(self.schedule)
            except Exception as e:
                log("socket2:", e)
            time.sleep(2)


def main():
    log("start, pid", os.getpid())
    App()
    Gtk.main()


if __name__ == "__main__":
    main()

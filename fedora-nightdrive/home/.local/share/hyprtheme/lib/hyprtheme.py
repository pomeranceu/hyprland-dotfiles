#!/usr/bin/env python3
"""hyprtheme – odvození barevného schématu z tapety a vykreslení šablon.

  hyprtheme.py palette <obrázek> [--hues "340 280 220 85"] [--out palette.json]
  hyprtheme.py render  <šablona> <výstup>      (paleta: $HT_PALETTE, proměnné profilu: prostředí HT_*)

Barvy se počítají v perceptuálním prostoru OKLCH, takže světlost a kontrast
jsou řízené (text čitelný na průhledných panelech) a odstíny přitom
pocházejí z tapety.
"""
import json, math, os, re, subprocess, sys

# ---------------------------------------------------------------- barvy ----
def srgb_to_lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

def lin_to_srgb(c):
    return 12.92 * c if c <= 0.0031308 else 1.055 * (c ** (1 / 2.4)) - 0.055

def rgb_to_oklab(rgb):
    r, g, b = (srgb_to_lin(x / 255) for x in rgb)
    l = 0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b
    m = 0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b
    s = 0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b
    l, m, s = (math.copysign(abs(x) ** (1 / 3), x) for x in (l, m, s))
    return (0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
            1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
            0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)

def oklab_to_lin(L, a, b):
    l = (L + 0.3963377774 * a + 0.2158037573 * b) ** 3
    m = (L - 0.1055613458 * a - 0.0638541728 * b) ** 3
    s = (L - 0.0894841775 * a - 1.2914855480 * b) ** 3
    return (4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
            -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
            -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s)

def to_lch(rgb):
    L, a, b = rgb_to_oklab(rgb)
    return L, math.hypot(a, b), math.degrees(math.atan2(b, a)) % 360

def from_lch(L, C, H):
    """OKLCH -> sRGB, s ořezem do gamutu snižováním sytosti (zachová světlost i odstín)."""
    L = max(0.0, min(1.0, L))
    for _ in range(40):
        a, b = C * math.cos(math.radians(H)), C * math.sin(math.radians(H))
        lin = oklab_to_lin(L, a, b)
        if all(-1e-4 <= x <= 1.0001 for x in lin):
            break
        C *= 0.92
    return tuple(int(round(max(0, min(1, lin_to_srgb(max(0, x)))) * 255)) for x in lin)

def hexc(rgb):
    return "#%02x%02x%02x" % rgb

def lum(rgb):
    r, g, b = (srgb_to_lin(x / 255) for x in rgb)
    return 0.2126 * r + 0.7152 * g + 0.0722 * b

def contrast(c1, c2):
    a, b = sorted((lum(c1), lum(c2)), reverse=True)
    return (a + 0.05) / (b + 0.05)

def hdist(a, b):
    d = abs(a - b) % 360
    return min(d, 360 - d)

def hmix(a, b, t):
    """Smíchá dva odstíny po kratší cestě kruhu, t=0 -> a, t=1 -> b."""
    d = ((b - a + 180) % 360) - 180
    return (a + d * t) % 360

# ------------------------------------------------------------- extrakce ----
def extract(img, n=32):
    out = subprocess.run(
        ["magick", img + "[0]", "-resize", "320x320>", "-colors", str(n), "-format", "%c", "histogram:info:"],
        capture_output=True, text=True, check=True).stdout
    cols = []
    for line in out.splitlines():
        m = re.match(r"\s*(\d+):\s*\(\s*([\d.]+),\s*([\d.]+),\s*([\d.]+)", line)
        if m:
            cnt = int(m.group(1))
            rgb = tuple(int(round(float(m.group(i)))) for i in (2, 3, 4))
            cols.append((cnt, rgb))
    if not cols:
        raise SystemExit("Nepodařilo se načíst barvy z obrázku: " + img)
    return cols

def ensure_contrast(L, C, H, against, minimum, step=0.012):
    rgb = from_lch(L, C, H)
    while contrast(rgb, against) < minimum and L < 0.97:
        L += step
        rgb = from_lch(L, C, H)
    return rgb

def build_palette(img, hints=None, overrides=None, vivid=False):
    cols = extract(img)
    total = sum(c for c, _ in cols)
    lch = [(cnt / total, to_lch(rgb), rgb) for cnt, rgb in cols]

    # -- základní (podkladový) odstín: převažující odstín tmavších ploch tapety
    sx = sy = wsum = 0.0
    for w, (L, C, H), _ in lch:
        if C < 0.015:
            continue
        weight = w * min(C, 0.12) * (1.4 if L < 0.55 else 0.6)
        sx += math.cos(math.radians(H)) * weight
        sy += math.sin(math.radians(H)) * weight
        wsum += weight
    base_h = math.degrees(math.atan2(sy, sx)) % 360 if wsum else 265.0
    avg_c = sum(w * C for w, (L, C, H), _ in lch)
    base_c = max(0.006, min(0.032, avg_c * 0.45))

    bg = from_lch(0.185, base_c, base_h)
    tone = lambda L, k=1.0: hexc(from_lch(L, base_c * k, base_h))

    # -- kandidáti na akcenty: syté a dostatečně zastoupené barvy
    cands = [(math.sqrt(w) * C * (0.6 + min(L, 0.85)), L, C, H) for w, (L, C, H), _ in lch if C > 0.045 and w > 0.002]
    cands.sort(reverse=True)

    def pick_near(h, used, tol=38):
        best = None
        for s, L, C, H in cands:
            if hdist(H, h) <= tol and all(hdist(H, u) > 18 for u in used):
                if best is None or s > best[0]:
                    best = (s, L, C, H)
        return best

    slots = [("accent", 0.80, 0.135), ("accent2", 0.77, 0.12), ("accent3", 0.81, 0.11), ("gold", 0.85, 0.115)]
    cmax, cmin_contrast = 0.16, 7.0
    if vivid:   # sytější, tmavší akcenty (např. karmínová) – kontrast stále >= 4.5
        slots = [("accent", 0.64, 0.20), ("accent2", 0.58, 0.19), ("accent3", 0.74, 0.15), ("gold", 0.83, 0.13)]
        cmax, cmin_contrast = 0.22, 4.5
    acc, used = {}, []
    if hints:
        for (name, Lt, Ct), h in zip(slots, hints):
            found = pick_near(h, used)
            if found:
                _, L, C, H = found
                H = hmix(H, h, 0.3)                       # držet charakter profilu
                C = max(Ct * 0.8, min(cmax, C * 1.15 if vivid else C * 1.05))
            else:
                H, C = h, Ct
            used.append(H)
            acc[name] = (Lt, C, H)
    else:                                                    # čistě z tapety
        for name, Lt, Ct in slots[:3]:
            found = next(((L, C, H) for s, L, C, H in cands if all(hdist(H, u) > 32 for u in used)), None)
            if found:
                L, C, H = found
                C = max(0.085, min(0.16, C * 1.05))
            else:
                H, C = ((used[0] + 45 * len(used)) % 360 if used else base_h), Ct
            used.append(H)
            acc[name] = (Lt, C, H)
        warm = pick_near(80, [], tol=35)
        acc["gold"] = (0.85, max(0.09, min(0.13, warm[2])) if warm else 0.11, hmix(warm[3], 85, 0.4) if warm else 85)

    P = {}
    for name, (L, C, H) in acc.items():
        P[name] = hexc(ensure_contrast(L, C, H, bg, cmin_contrast))

    # -- neutrální tóny tónované odstínem tapety
    P.update({
        "bg": hexc(bg), "bg_alt": tone(0.155), "surface": tone(0.235), "surface2": tone(0.29),
        "overlay": tone(0.40, 0.9), "muted": tone(0.62, 0.7), "fg_dim": tone(0.82, 0.5), "fg": tone(0.95, 0.35),
    })

    # -- sémantické / terminálové barvy, jemně přitažené k akcentům kvůli harmonii
    acc_h = [v[2] for v in acc.values()]
    def sem(h0, L, C=0.13, pull=0.18):
        near = min(acc_h, key=lambda a: hdist(a, h0))
        H = hmix(h0, near, pull) if hdist(near, h0) < 70 else h0
        return hexc(ensure_contrast(L, C, H, bg, 5.5))
    base = {"red": 22, "green": 145, "yellow": 90, "blue": 255, "magenta": 330, "cyan": 200}
    for k, h in base.items():
        P[k] = sem(h, 0.74)
        P["bright_" + k] = sem(h, 0.84, 0.11)
    P["urgent"], P["ok"], P["warn"] = P["red"], P["green"], P["yellow"]

    P.update({
        "color0": tone(0.27), "color8": tone(0.45, 0.9),
        "color1": P["red"], "color2": P["green"], "color3": P["yellow"], "color4": P["blue"],
        "color5": P["magenta"], "color6": P["cyan"], "color7": P["fg_dim"],
        "color9": P["bright_red"], "color10": P["bright_green"], "color11": P["bright_yellow"],
        "color12": P["bright_blue"], "color13": P["bright_magenta"], "color14": P["bright_cyan"], "color15": P["fg"],
    })
    if overrides:
        P.update({k: v for k, v in overrides.items() if re.fullmatch(r"#[0-9a-fA-F]{6}", v or "")})
    P["_meta"] = {"wallpaper": img, "base_hue": round(base_h, 1), "hints": hints or [],
                  "contrast_fg_bg": round(contrast(hex2rgb(P["fg"]), hex2rgb(P["bg"])), 2),
                  "contrast_accent_bg": round(contrast(hex2rgb(P["accent"]), hex2rgb(P["bg"])), 2)}
    return P

def hex2rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))

# --------------------------------------------------------------- šablony ----
TOKEN = re.compile(r"\{\{\s*([$A-Za-z0-9_]+)(?::([a-z0-9]+))?(?::([0-9.]+))?\s*\}\}")

def fmt(P, key, form, arg):
    if key.startswith("$"):
        return os.environ.get("HT_" + key[1:], "")
    if key not in P:
        return None                      # cizí šablonovací syntaxe (např. Go v oh-my-posh) – nechat být
    rgb = hex2rgb(P[key])
    a = float(arg) if arg else 1.0
    aa = "%02x" % int(round(a * 255))
    if form in (None, "hex"):
        return P[key] if form is None else P[key][1:]
    if form == "rgb":
        return "%d, %d, %d" % rgb
    if form == "rgba":
        return "rgba(%d, %d, %d, %s)" % (*rgb, ("%.2f" % a).rstrip("0").rstrip("."))
    if form == "hypr":
        return "rgba(%s%s)" % (P[key][1:], aa)
    if form == "argb":
        return "0x%s%s" % (aa, P[key][1:])
    if form == "ansi":
        return "38;2;%d;%d;%d" % rgb
    raise KeyError("Neznámý formát: " + form)

def render(tpl, out, P):
    with open(tpl, encoding="utf-8") as f:
        text = f.read()
    def sub(m):
        v = fmt(P, m.group(1), m.group(2), m.group(3))
        return m.group(0) if v is None else v
    text = TOKEN.sub(sub, text)
    os.makedirs(os.path.dirname(out) or ".", exist_ok=True)
    tmp = out + ".tmp-hyprtheme"
    with open(tmp, "w", encoding="utf-8") as f:
        f.write(text)
    os.replace(tmp, out)                       # atomický zápis – nikdy napůl zapsaný config

# ------------------------------------------------------------------ main ----
def main(argv):
    if len(argv) < 2 or argv[1] in ("-h", "--help"):
        print(__doc__); return 0
    if argv[1] == "palette":
        img = argv[2]
        hints, out, ov = None, None, {}
        i = 3
        while i < len(argv):
            if argv[i] == "--hues" and argv[i + 1].strip():
                hints = [float(x) for x in argv[i + 1].split()]; i += 2
            elif argv[i] == "--out":
                out = argv[i + 1]; i += 2
            elif argv[i] == "--set":
                k, v = argv[i + 1].split("=", 1); ov[k] = v; i += 2
            else:
                i += 1
        P = build_palette(img, hints, ov, vivid="--vivid" in argv)
        js = json.dumps(P, indent=2)
        if out:
            os.makedirs(os.path.dirname(out), exist_ok=True)
            with open(out, "w") as f:
                f.write(js + "\n")
        else:
            print(js)
        return 0
    if argv[1] == "render":
        with open(os.environ.get("HT_PALETTE", os.path.expanduser("~/.config/hyprtheme/palette.json"))) as f:
            P = json.load(f)
        render(argv[2], argv[3], P)
        return 0
    if argv[1] == "preview":                    # barevné vzorky v terminálu
        with open(argv[2]) as f:
            P = json.load(f)
        for k, v in P.items():
            if k.startswith("_") or k.startswith("color"):
                continue
            r, g, b = hex2rgb(v)
            print("\x1b[48;2;%d;%d;%dm      \x1b[0m %-15s %s" % (r, g, b, k, v))
        return 0
    print(__doc__); return 1

if __name__ == "__main__":
    sys.exit(main(sys.argv))

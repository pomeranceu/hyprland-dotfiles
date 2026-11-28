#!/usr/bin/env python3
"""Waybar: přehrávaná skladba v okně pevné šířky; delší název plynule běží dokola."""
import html, json, subprocess, sys, threading, time

WIDTH = 15          # znaků viditelného textu (jako dřívější dynamic-len)
STEP = 0.17         # s mezi posuny o jeden znak (text se v panelu posouvá jen po celých znacích)
HOLD = 9            # kroků (~1,5 s) stání na začátku, než se text rozjede
GAP = "   ·   "     # mezera mezi koncem a znovuzačátkem běžícího textu
ICONS = {"spotify": "", "firefox": "󰈹", "librewolf": "󰈹", "mpv": ""}

state = {"status": "", "title": "", "artist": "", "album": "", "player": ""}
lock = threading.Lock()


def follow():
    fmt = "{{status}}\t{{title}}\t{{artist}}\t{{album}}\t{{playerName}}"
    while True:  # playerctl skončí, když zmizí přehrávač → znovu spustit
        try:
            p = subprocess.Popen(["playerctl", "-F", "metadata", "--format", fmt],
                                 stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
            for line in p.stdout:
                parts = (line.rstrip("\n").split("\t") + [""] * 5)[:5]
                with lock:
                    state.update(zip(("status", "title", "artist", "album", "player"), parts))
        except OSError:
            pass
        with lock:
            state["status"] = ""
        time.sleep(2)


def label(title, artist):
    """Celý text, pokud se vejde; jinak jen název a první autor."""
    full = title + (" · " + artist if artist else "")
    if len(full) <= WIDTH or not artist:
        return full
    first = artist.replace(" & ", ", ").replace(" feat. ", ", ").replace(" x ", ", ").split(", ")[0]
    return title + " · " + first


def window(text, offset):
    if len(text) <= WIDTH:
        return text
    loop = text + GAP
    return (loop * 2)[offset % len(loop):offset % len(loop) + WIDTH]


def selftest():
    assert window("krátké", 5) == "krátké"
    assert label("Boyz In Paris", "Marnik, VINAI") == "Boyz In Paris · Marnik"
    assert label("Hey", "A, B") == "Hey · A, B"
    t = "Vois sur ton chemin - Techno Mix"
    assert all(len(window(t, i)) == WIDTH for i in range(100))
    assert window(t, 0) == t[:WIDTH] and window(t, len(t + GAP)) == t[:WIDTH]


def main():
    threading.Thread(target=follow, daemon=True).start()
    offset, last_key, last_out = 0, None, None
    while True:
        with lock:
            s = dict(state)
        if s["status"] not in ("Playing", "Paused") or not s["title"]:
            out = {"text": ""}
        else:
            text = label(s["title"], s["artist"])
            key = (text, s["status"])
            if key != last_key:
                offset, last_key = -HOLD, key
            playing = s["status"] == "Playing"
            shown = html.escape(window(text, max(0, offset)))
            if playing:
                body = "%s  %s" % (ICONS.get(s["player"], "󰎆"), shown)
                offset += 1
                if len(text) > WIDTH and offset >= len(text + GAP):
                    offset = -HOLD  # po celém kole zase chvíli stát na začátku
            else:  # pauza: stojí na místě
                body = "󰏤  <i>%s</i>" % shown
            out = {"text": body, "class": "playing" if playing else "paused",
                   "tooltip": html.escape("%s: %s\n%s  ·  %s" % (s["player"], s["title"], s["artist"], s["album"]))}
        line = json.dumps(out, ensure_ascii=False)
        if line != last_out:
            print(line, flush=True)
            last_out = line
        time.sleep(STEP)


if __name__ == "__main__":
    selftest() if sys.argv[1:] == ["--test"] else main()

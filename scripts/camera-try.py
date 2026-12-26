#!/usr/bin/env python3
# Tries the app's camera on an emulator whose camera looks at a room with a QR code on its wall.
import os, re, subprocess, sys, time

apk, link, out, macro = sys.argv[1:5]
os.makedirs(out, exist_ok=True)
PKG = "app.iprodev.novra"

def adb(*a, data=False):
    r = subprocess.run(["adb", *a], capture_output=True)
    return r.stdout if data else r.stdout.decode(errors="replace").strip()

shots = 0
def shot(name):
    global shots
    shots += 1
    open(f"{out}/{shots:02d}-{name}.png", "wb").write(adb("exec-out", "screencap", "-p", data=True))

def nodes():
    adb("shell", "uiautomator", "dump", "/data/local/tmp/ui.xml")
    xml = adb("shell", "cat", "/data/local/tmp/ui.xml")
    got = []
    for m in re.finditer(r"<node [^>]*>", xml):
        n = m.group(0)
        text = " ".join(re.findall(r'(?:text|content-desc)="([^"]*)"', n))
        b = re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', n)
        if text.strip() and b:
            x0, y0, x1, y1 = map(int, b.groups())
            got.append((text, (x0 + x1) // 2, (y0 + y1) // 2))
    return got

def tap(*wanted, tries=8):
    for _ in range(tries):
        seen = nodes()
        for w in wanted:
            for text, x, y in seen:
                if w.lower() in text.lower():
                    print("tap", repr(text[:60]), x, y, flush=True)
                    adb("shell", "input", "tap", str(x), str(y))
                    time.sleep(1.5)
                    return True
        time.sleep(1.5)
    print("not there:", wanted, "| seen:", [t[:40] for t, _, _ in seen], flush=True)
    shot("missing")
    return False

def found():
    log = adb("logcat", "-d", "-s", "flutter:V")
    m = re.findall(r"novra: a link to add, (\d+) characters", log)
    return int(m[-1]) if m else 0

adb("wait-for-device"); adb("root"); time.sleep(2); adb("wait-for-device")
print(adb("install", "-r", "-g", apk))
adb("logcat", "-c")
adb("shell", "am", "start", "-n", f"{PKG}/.MainActivity")
time.sleep(8)
shot("app")
tap("no server", "add a server", "choose")
shot("servers")
tap("scan a qr code") or (tap("add a server") and tap("scan a qr code"))

def scan(name):
    """Plays the walk, and says after how long the app offers the link."""
    time.sleep(3)
    subprocess.run(["adb", "emu", "automation", "play", macro], capture_output=True)
    began = time.time()
    while time.time() - began < 50:
        top = adb("shell", "dumpsys", "activity", "activities")
        if not re.search(r"(ResumedActivity|mFocusedApp).*CaptureActivity", top):
            took = time.time() - began
            time.sleep(1.5)
            seen = [t for t, _, _ in nodes()]
            shot(name + "-read")
            print(f"{name}: READ {took:.1f} s after the walk began; on the screen: {[t[:60] for t in seen][:6]}", flush=True)
            return True
        time.sleep(.2)
    shot(name + "-not-read")
    print(f"{name}: not read in 50 s", flush=True)
    return False

ok = scan("short")
if ok:
    # The code may be read a moment before it is all in the frame: what it says is whole or nothing.
    [adb("shell", "input", "tap", str(x), str(y)) for t, x, y in nodes() if t.strip() == "Add"]
    time.sleep(3)
    shot("added")
    print("after Add:", [t[:60] for t, _, _ in nodes()][:8], flush=True)
print(subprocess.run(["adb", "emu", "virtualscene-image", "wall", os.path.abspath("poster-old.png")], capture_output=True, text=True), flush=True)
subprocess.run(["adb", "emu", "automation", "play", macro.replace("Walk_to_image_room", "Reset_position")], capture_output=True)
time.sleep(4)
tap("add a server") and tap("scan a qr code")
scan("old")
sys.exit(0 if ok else 1)

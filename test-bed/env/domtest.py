#!/usr/bin/env python3
"""domtest: each test/dom/*.html through ZyN7Dom1 (oberonc, JVM) and through jsdom (node); the console lines compared."""
import subprocess, sys, os, glob, shutil, difflib, time
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
B = os.path.join(R, "build/sc"); H = os.path.join(B, "home"); os.makedirs(H, exist_ok=True)
files = sorted(glob.glob(os.path.join(R, "test/dom", (sys.argv[1] if len(sys.argv) > 1 else "") + "*.html")))
show = '-v' in sys.argv
ok = 0
for f in files:
    shutil.copy(f, os.path.join(H, "t.html"))
    for x in ("t.con", "t.out.html", "t2.con", "t2.out.html"):
        if os.path.exists(os.path.join(H, x)): os.remove(os.path.join(H, x))
    t0 = time.time()
    p = subprocess.run(["java", "-Xss64m", "-cp", os.environ.get("OZ_OBERONC", "oberonc/out") + ":" + B, "TestDom"], cwd=H, env=dict(os.environ, OZ_HOME=H), capture_output=True, text=True)
    ms = int((time.time() - t0) * 1000)
    con = open(os.path.join(H, "t.con"), encoding="utf-8", errors="replace").read().splitlines() if os.path.exists(os.path.join(H, "t.con")) else []
    got = [l for l in con if not l.startswith("ZyN7:")]
    want = subprocess.run(["node", "/tmp/jsd/run.js", f], capture_output=True, text=True).stdout.splitlines()
    name = os.path.basename(f)
    if got == want: ok += 1; print(f"ok    {name}  ({ms} ms)  {p.stdout.strip()}")
    else:
        print(f"DIFF  {name}  ({ms} ms)  {p.stdout.strip()} {p.stderr.strip()[:300]}")
        for l in difflib.unified_diff(want, got, "jsdom", "zyn7", lineterm="", n=0): print("   ", l)
    if show:
        for x in ("t.out.html", "t2.con", "t2.out.html"):
            q = os.path.join(H, x)
            if os.path.exists(q): print("---", x); print(open(q, encoding="utf-8", errors="replace").read()[:3000])
print(f"{ok}/{len(files)} the same as jsdom")

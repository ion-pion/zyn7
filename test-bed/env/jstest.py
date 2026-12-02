#!/usr/bin/env python3
"""jstest: each test/js/*.js run by Scanteie1 (oberonc, JVM) and by node; the lines compared."""
import subprocess, sys, os, glob, shutil, difflib, time
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
B = os.path.join(R, "build/sc"); H = os.path.join(B, "home"); os.makedirs(H, exist_ok=True)
files = sorted(glob.glob(os.path.join(R, "test/js", (sys.argv[1] if len(sys.argv) > 1 else "") + "*.js")))
ok = 0
for f in files:
    shutil.copy(f, os.path.join(H, "t.js"))
    t0 = time.time()
    subprocess.run(["java", "-Xss64m", "-cp", os.environ.get("OZ_OBERONC", "oberonc/out") + ":" + B, os.environ.get("TESTMOD", "TestSc")], cwd=H, env=dict(os.environ, OZ_HOME=H), capture_output=True)
    ms = int((time.time() - t0) * 1000)
    got = open(os.path.join(H, "t.out"), encoding="utf-8", errors="replace").read().splitlines()
    n = subprocess.run(["node", f], capture_output=True, text=True)
    want = n.stdout.splitlines()
    if n.returncode != 0:   # node's uncaught error: the first line of stderr that names it
        for l in n.stderr.splitlines():
            if l.startswith(("Error", "TypeError", "RangeError", "ReferenceError", "SyntaxError")): want.append("Uncaught " + l.strip()); break
    name = os.path.basename(f)
    if got == want: ok += 1; print(f"ok    {name}  ({ms} ms)")
    else:
        print(f"DIFF  {name}  ({ms} ms)")
        for l in difflib.unified_diff(want, got, "node", "scanteie", lineterm="", n=0): print("   ", l)
print(f"{ok}/{len(files)} the same as node")

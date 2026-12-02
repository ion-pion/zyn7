#!/usr/bin/env python3
"""make-zyn: src/zyn/*.Mod -> src/ZyN7v2.Mod (the language) and src/ZyN7Dom1.Mod (the page).
The DOM parts (k0 k1 k2 k3 j2) are written as if they were inside the engine; here the engine's names in them get
'ZyN7v2.' in front, and the engine marks those names exported (*)."""
import os, re, sys
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); D = os.path.join(R, "src/zyn")
P = lambda f: open(os.path.join(D, f)).read()
E = 'ZyN7v7'

def rep(t, old, new):
    assert old in t, old[:90]
    return t.replace(old, new, 1)

KW = set('''ARRAY BEGIN BY CASE CONST DIV DO ELSE ELSIF END FALSE FOR IF IMPORT IN IS MOD MODULE NIL OF OR POINTER PROCEDURE RECORD
REPEAT RETURN THEN TO TRUE TYPE UNTIL VAR WHILE INTEGER REAL BOOLEAN CHAR SET BYTE ABS ODD LEN LSL ASR ROR FLOOR FLT ORD CHR INC DEC
INCL EXCL NEW ASSERT PACK UNPK'''.split())

def tokens(t):
    """(kind, text, start, end); comments are skipped"""
    i = 0; n = len(t); out = []
    while i < n:
        c = t[i]
        if t.startswith('(*', i):
            d = 0
            while i < n:
                if t.startswith('(*', i):
                    d += 1; i += 2
                elif t.startswith('*)', i):
                    d -= 1; i += 2
                else:
                    i += 1
                if d == 0:
                    break
            continue
        if c == '"':
            j = t.index('"', i + 1); out.append(('str', t[i:j + 1], i, j + 1)); i = j + 1; continue
        if c.isalpha():
            j = i
            while j < n and (t[j].isalnum() or t[j] == '_'): j += 1
            out.append(('id', t[i:j], i, j)); i = j; continue
        if c.isdigit():
            j = i
            while j < n and (t[j].isalnum() or (t[j] == '.' and j + 1 < n and t[j + 1].isdigit())): j += 1
            out.append(('num', t[i:j], i, j)); i = j; continue
        if not c.isspace(): out.append(('other', c, i, i + 1))
        i += 1
    return out

def declared(tk, a, b):
    """the names declared in tokens a..b (a header: params, VAR, CONST lists): identifiers before ':' or '='"""
    names = set(); cur = []; depth_colon = False
    for k in range(a, b):
        kind, s = tk[k][0], tk[k][1]
        if kind == 'id' and s not in KW and not depth_colon:
            cur.append(s)
        elif s == ',' :
            pass
        elif s in (':', '='):
            names.update(cur); cur = []; depth_colon = True
        elif s in (';', '(', ')'):
            cur = []; depth_colon = False
        elif kind == 'id' and s in ('VAR', 'CONST', 'TYPE', 'PROCEDURE'):
            cur = []; depth_colon = False
    return names

# ---------- the engine ----------
f = P('f.Mod')
f = rep(f, '''    ELSIF k = kO THEN
      IF (oK[o] = oArr) & (key = aLength) THEN PushI(oLen[o])''', '''    ELSIF k = kO THEN
      IF (oK[o] = oElem) & hGet(o, key) THEN   (* the page: computed (ZyN7Dom1) *)
      ELSIF (oK[o] = oArr) & (key = aLength) THEN PushI(oLen[o])''')
f = rep(f, '''        ELSIF key = Atom("hasOwnProperty") THEN Push(kF, noHasOwn, 0.0)''', '''        ELSIF (oK[o] = oElem) & (hMethod(key) # 0) THEN Push(kF, hMethod(key), 0.0)
        ELSIF key = Atom("hasOwnProperty") THEN Push(kF, noHasOwn, 0.0)''')
f = rep(f, '''    ELSIF k = kO THEN
      IF (oK[o] = oArr) & (key = aLength) THEN
        ToNum(''', '''    ELSIF k = kO THEN
      IF (oK[o] = oElem) & hSet(o, key, vat) THEN   (* the page: it does something (ZyN7Dom1) *)
      ELSIF (oK[o] = oArr) & (key = aLength) THEN
        ToNum(''')
h = P('h.Mod')
h = rep(h, '''    IF (id >= 100) & (id < 200) THEN
      IF ((id = nsMatch)''', '''    IF (id >= 600) & (id < 800) THEN hNative(id, base, argc)   (* the page, Map and Set (ZyN7Dom) *)
    ELSIF (id >= 100) & (id < 200) THEN
      IF ((id = nsMatch)''')
j = P('j.Mod')
j = rep(j, '      Fisier.Gata(outH)\n    END\n    RETURN ok\n  END Run;', '      Fisier.Gata(outH); outH := -1\n    END\n    RETURN ok\n  END Run;')
j = rep(j, '  PROCEDURE Run*(', P('x.Mod') + '\n  PROCEDURE Run*(')
eng = '\n'.join([P('a.Mod'), P('b.Mod'), P('c.Mod'), P('d.Mod'), P('e.Mod'), f, P('g.Mod'), P('r.Mod'), P('p.Mod'), h, P('i.Mod'), j])
# the fixes of assembly (as make-scanteie)
eng = eng.replace('a := NewStrTmp(b, n); ParseNum(a, k, v, x);', 'a := AtomStr(AtomOf(b, 0, n)); ParseNum(a, k, v, x);')
eng = eng.replace('          k := 0; p := p + 2; FOR k := 0 TO 3 DO k := k END;\n', '          p := p + 2;\n')
old = '''      IF c = 22X THEN AddStr(b, n, "\\" + 22X) ELSIF c = "\\" THEN AddStr(b, n, "\\\\") ELSIF c = 0AX THEN AddStr(b, n, "\\n")
      ELSIF c = 0DX THEN AddStr(b, n, "\\r") ELSIF c = 9X THEN AddStr(b, n, "\\t") ELSIF ORD(c) < 32 THEN AddStr(b, n, "\\u00"); AddCh(b, n, "0123456789abcdef"[ORD(c) DIV 16]); AddCh(b, n, "0123456789abcdef"[ORD(c) MOD 16])'''
new = '''      IF c = 22X THEN AddCh(b, n, "\\"); AddCh(b, n, 22X) ELSIF c = "\\" THEN AddCh(b, n, "\\"); AddCh(b, n, "\\") ELSIF c = 0AX THEN AddStr(b, n, "\\n")
      ELSIF c = 0DX THEN AddStr(b, n, "\\r") ELSIF c = 9X THEN AddStr(b, n, "\\t") ELSIF ORD(c) < 32 THEN AddStr(b, n, "\\u00"); AddCh(b, n, CHR(ORD("0") + ORD(c) DIV 16)); c := HexC(ORD(c) MOD 16); AddCh(b, n, c)'''
eng = eng.replace(old, new)
eng = eng.replace('''  PROCEDURE JsonStr(''', '''  PROCEDURE HexC(v: INTEGER): CHAR;
    VAR c: CHAR;
  BEGIN IF v < 10 THEN c := CHR(ORD("0") + v) ELSE c := CHR(ORD("a") + v - 10) END
    RETURN c
  END HexC;

  PROCEDURE JsonStr(''', 1)
eng = eng.replace('''  PROCEDURE CallFn(fnAt, thisK0, thisI0: INTEGER; nargs: INTEGER);   (* the args are already on top; result on top *)
  BEGIN callP(nargs)
  END CallFn;

''', '')

# the engine's top-level names
etk = tokens(eng)
eprocs = {}; enames = {}   # name -> 'proc' / 'var' / 'const' / 'type'
k = 0; section = None
first_proc = None
for i, (kind, s, a, b) in enumerate(etk):
    if kind == 'id' and s == 'PROCEDURE' and i + 1 < len(etk) and etk[i + 1][0] == 'id':
        if first_proc is None: first_proc = i
        enames.setdefault(etk[i + 1][1], 'proc')
# vars, consts and types: in the part before the first PROCEDURE
sec = None; cur = []; after = False
for kind, s, a, b in etk[:first_proc]:
    if kind == 'id' and s in ('CONST', 'VAR', 'TYPE'):
        sec = s; cur = []; after = False; continue
    if sec is None: continue
    if kind == 'id' and not after and s not in KW: cur.append(s)
    elif s in (':', '='):
        for nm in cur: enames.setdefault(nm, {'CONST': 'const', 'VAR': 'var', 'TYPE': 'type'}[sec])
        cur = []; after = True
    elif s == ';': cur = []; after = False

# ---------- the page ----------
dom = '\n'.join([P('k0.Mod'), P('k1.Mod'), P('k2.Mod'), P('k3.Mod'), P('k4.Mod'), P('k5.Mod'), P('j2.Mod')])
dtk = tokens(dom)
dnames = set()
fp = None
for i, (kind, s, a, b) in enumerate(dtk):
    if kind == 'id' and s == 'PROCEDURE' and dtk[i + 1][0] == 'id':
        dnames.add(dtk[i + 1][1])
        if fp is None: fp = i
# DOM top-level declarations
for i in range(len(dtk)):
    if dtk[i][1] in ('CONST', 'VAR'): break
dnames |= declared(dtk, i, fp)
used = set(); edits = []
i = 0; locals_ = set()
while i < len(dtk):
    kind, s, a, b = dtk[i]
    if kind == 'id' and s == 'PROCEDURE' and dtk[i + 1][0] == 'id':
        nm = dtk[i + 1][1]
        k = i + 2
        while not (dtk[k][0] == 'id' and dtk[k][1] == 'BEGIN'): k += 1
        locals_ = declared(dtk, i + 2, k) - {nm}
    if kind == 'id' and s not in KW and s not in locals_ and s not in dnames and s in enames:
        prev = dtk[i - 1][1] if i > 0 else ''
        if prev != '.' and not (dtk[i - 1][0] == 'id' and dtk[i - 1][1] in ('PROCEDURE', 'END')):
            edits.append((a, b, s)); used.add(s)
    if kind == 'id' and s == 'END' and i + 1 < len(dtk) and dtk[i + 1][0] == 'id' and dtk[i + 1][1] not in KW and dtk[i + 2][1] == ';':
        locals_ = set()
    i += 1
out = []; last = 0
for a, b, s in edits:
    out.append(dom[last:a]); out.append(E + '.' + s); last = b
out.append(dom[last:]); dom = ''.join(out)

# the engine exports what the page uses: PROCEDURE Name*, and name* where a var / const / type is declared
mark = set(used)
etk = tokens(eng)
head_end = etk[first_proc][2]
pos = []
for i, (kind, s, a, b) in enumerate(etk):
    if kind == 'id' and s in mark and i > 0 and etk[i - 1][1] == 'PROCEDURE' and eng[b:b + 1] != '*':
        pos.append(b)
seen = set()
for i, (kind, s, a, b) in enumerate(etk):
    if a >= head_end: break
    if kind == 'id' and s in mark and s not in seen and enames.get(s) in ('var', 'const', 'type') and etk[i + 1][1] in (',', ':', '=') and eng[b:b + 1] != '*':
        seen.add(s); pos.append(b)
pos.sort(); parts = []; last = 0
for p in pos:
    parts.append(eng[last:p]); parts.append('*'); last = p
parts.append(eng[last:]); eng = ''.join(parts)

open(os.path.join(R, "src/ZyN7v7.Mod"), "w").write(eng)
open(os.path.join(R, "src/ZyN7Dom12.Mod"), "w").write(dom)
print(len(eng), "bytes ZyN7v7;", len(dom), "bytes ZyN7Dom12;", len(used), "names shared")
print(' '.join(sorted(used)))

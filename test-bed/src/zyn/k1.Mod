
  (* ---------- ZyN7 v2: the page as objects (the DOM) ---------- *)

  PROCEDURE Room;   (* before work that does not stop to collect: collect now if memory is low *)
  BEGIN
    IF ~noGc & (((oFreeL < 0) & (no > MO - 8000)) OR ((pFreeL < 0) & (np > MP - 40000)) OR (scTop > SA - 200000)
        OR ((sFree < 0) & (ns > MS - 4000))) THEN Gc
    END
  END Room;

  PROCEDURE Bit(f, b: INTEGER): BOOLEAN;   (* the flag b (1, 2, 4 ...) is in f *)
  BEGIN RETURN (f DIV b) MOD 2 = 1
  END Bit;

  PROCEDURE ObjOf(o, key: INTEGER): INTEGER;   (* the object in o's own property key; -1 *)
    VAR p, r: INTEGER;
  BEGIN
    r := -1; IF o >= 0 THEN p := FindOwn(o, key); IF (p >= 0) & (pK[p] = kO) THEN r := pI[p] END END
    RETURN r
  END ObjOf;

  PROCEDURE IsEl(k, i: INTEGER): BOOLEAN;   (* a node of the page (element, text, document, fragment) *)
  BEGIN RETURN (k = kO) & (i >= 0) & (i < no) & (oK[i] = oElem)
  END IsEl;

  PROCEDURE TagOf(e: INTEGER): INTEGER;   (* the atom of e's tag (small letters); #text, #document, #fragment *)
    VAR p, t: INTEGER;
  BEGIN
    t := 0; p := FindOwn(e, aTag); IF (p >= 0) & (pK[p] = kS) & (pI[p] < 0) THEN t := -pI[p] - 1 END
    RETURN t
  END TagOf;

  PROCEDURE IsElement(e: INTEGER): BOOLEAN;   (* an element: not text, not the document, not a fragment *)
    VAR t: INTEGER;
  BEGIN t := TagOf(e)
    RETURN (t # aHText) & (t # aDoc) & (t # aFrag) & (t # 0)
  END IsElement;

  PROCEDURE FlagOf(e: INTEGER): INTEGER;
    VAR t: INTEGER;
  BEGIN t := TagOf(e)
    RETURN tagFlag[t]
  END FlagOf;

  PROCEDURE ParentOf(e: INTEGER): INTEGER;
  BEGIN RETURN ObjOf(e, aParent)
  END ParentOf;

  PROCEDURE NewNode(tag: INTEGER): INTEGER;   (* a new node; the caller keeps it (noGc, or on the stack) *)
    VAR o: INTEGER;
  BEGIN o := NewObj(oElem, objectProto); PushO(o); SetOwn(o, aTag, kS, AtomStr(tag), 0.0); Drop(1)
    RETURN o
  END NewNode;

  PROCEDURE KidsOf(e: INTEGER): INTEGER;   (* the array of e's children, made when there is none *)
    VAR a: INTEGER;
  BEGIN
    a := ObjOf(e, aKids);
    IF a < 0 THEN a := NewObj(oArr, arrayProto); PushO(a); SetOwn(e, aKids, kO, a, 0.0); Drop(1) END
    RETURN a
  END KidsOf;

  PROCEDURE KidCount(e: INTEGER): INTEGER;
    VAR a, n: INTEGER;
  BEGIN a := ObjOf(e, aKids); IF a < 0 THEN n := 0 ELSE n := oLen[a] END
    RETURN n
  END KidCount;

  PROCEDURE Unlink(c: INTEGER);   (* c leaves its parent *)
    VAR par, a: INTEGER; gone: BOOLEAN;
  BEGIN
    par := ObjOf(c, aParent);
    IF par >= 0 THEN
      a := ObjOf(par, aKids); IF a >= 0 THEN gone := ArrRemove(a, kO, c) END;
      DelOwn(c, aParent); dirty := TRUE
    END
  END Unlink;

  PROCEDURE Inside(e, anc: INTEGER): BOOLEAN;   (* e is anc, or inside it *)
    VAR n: INTEGER;
  BEGIN
    n := 0; WHILE (e >= 0) & (e # anc) & (n < 2000) DO e := ObjOf(e, aParent); INC(n) END
    RETURN (e = anc) & (e >= 0)
  END Inside;

  PROCEDURE Attach(par, c, before: INTEGER);   (* c becomes a child of par, before the child before (-1: last) *)
    VAR a: INTEGER;
  BEGIN
    IF (c >= 0) & (par >= 0) & ~Inside(par, c) THEN
      Unlink(c); a := KidsOf(par);
      IF (before < 0) OR ~ArrInsert(a, kO, before, kO, c) THEN ArrPush(a, kO, c, 0.0) END;
      SetOwn(c, aParent, kO, par, 0.0); dirty := TRUE
    END
  END Attach;

  PROCEDURE ClearKids(e: INTEGER);
    VAR a, p: INTEGER;
  BEGIN
    a := ObjOf(e, aKids);
    IF a >= 0 THEN
      p := oFirst[a]; WHILE p >= 0 DO IF pK[p] = kO THEN DelOwn(pI[p], aParent) END; p := pNext[p] END;
      SetLen(a, 0); dirty := TRUE
    END
  END ClearKids;

  PROCEDURE KidAt(e, k: INTEGER): INTEGER;   (* child k; k < 0 from the end; -1 *)
    VAR a, p, r: INTEGER;
  BEGIN
    r := -1; a := ObjOf(e, aKids);
    IF a >= 0 THEN
      IF k < 0 THEN k := oLen[a] + k END;
      IF (k >= 0) & (k < oLen[a]) THEN p := ArrGet(a, k); IF (p >= 0) & (pK[p] = kO) THEN r := pI[p] END END
    END
    RETURN r
  END KidAt;

  PROCEDURE Sibling(e, dir: INTEGER; elOnly: BOOLEAN): INTEGER;   (* the next (dir 1) or the one before (-1); -1 *)
    VAR par, a, p, prev, r: INTEGER; found: BOOLEAN;
  BEGIN
    r := -1; par := ObjOf(e, aParent); a := ObjOf(par, aKids);
    IF a >= 0 THEN
      p := oFirst[a]; prev := -1; found := FALSE;
      WHILE (p >= 0) & ~found DO
        IF (pK[p] = kO) & (pI[p] = e) THEN found := TRUE; IF dir < 0 THEN r := prev END
        ELSIF (pK[p] = kO) & (~elOnly OR IsElement(pI[p])) THEN prev := pI[p]
        END;
        p := pNext[p]
      END;
      IF found & (dir > 0) THEN
        WHILE (p >= 0) & (r < 0) DO IF (pK[p] = kO) & (~elOnly OR IsElement(pI[p])) THEN r := pI[p] END; p := pNext[p] END
      END
    END
    RETURN r
  END Sibling;

  PROCEDURE ElKid(e: INTEGER; last: BOOLEAN): INTEGER;   (* the first (last) child that is an element; -1 *)
    VAR a, p, r: INTEGER;
  BEGIN
    r := -1; a := ObjOf(e, aKids);
    IF a >= 0 THEN p := oFirst[a]; WHILE p >= 0 DO IF (pK[p] = kO) & IsElement(pI[p]) & ((r < 0) OR last) THEN r := pI[p] END; p := pNext[p] END END
    RETURN r
  END ElKid;

  (* ---------- attributes: in the object #attrs; a value is a piece of hb (kI: where, and its length as REAL) or a string ---------- *)

  PROCEDURE AttrP(e, name: INTEGER): INTEGER;   (* the property that holds attribute name of e; -1 *)
    VAR a, p: INTEGER;
  BEGIN p := -1; a := ObjOf(e, aAttrs); IF a >= 0 THEN p := FindOwn(a, name) END
    RETURN p
  END AttrP;

  PROCEDURE ALen(p: INTEGER): INTEGER;
    VAR n: INTEGER;
  BEGIN IF pK[p] = kI THEN n := FLOOR(pR[p]) ELSIF pK[p] = kS THEN n := SLen(pI[p]) ELSE n := 0 END
    RETURN n
  END ALen;

  PROCEDURE ACh(p, j: INTEGER): CHAR;
    VAR c: CHAR;
  BEGIN IF pK[p] = kI THEN c := hb[pI[p] + j] ELSE c := SCh(pI[p], j) END
    RETURN c
  END ACh;

  PROCEDURE AttrsObj(e: INTEGER): INTEGER;
    VAR a: INTEGER;
  BEGIN
    a := ObjOf(e, aAttrs);
    IF a < 0 THEN a := NewObj(oPlain, -1); PushO(a); SetOwn(e, aAttrs, kO, a, 0.0); Drop(1) END
    RETURN a
  END AttrsObj;

  PROCEDURE SetAttrRaw(e, name, from, len: INTEGER);
    VAR a: INTEGER;
  BEGIN a := AttrsObj(e); SetOwn(a, name, kI, from, FLT(len))
  END SetAttrRaw;

  PROCEDURE SetAttrS(e, name, s: INTEGER);   (* attribute name := the string s *)
    VAR a: INTEGER;
  BEGIN a := AttrsObj(e); SetOwn(a, name, kS, s, 0.0); dirty := TRUE
  END SetAttrS;

  PROCEDURE DelAttr(e, name: INTEGER);
    VAR a: INTEGER;
  BEGIN a := ObjOf(e, aAttrs); IF a >= 0 THEN DelOwn(a, name); dirty := TRUE END
  END DelAttr;

  PROCEDURE AttrIs(e, name: INTEGER; s: ARRAY OF CHAR): BOOLEAN;   (* attribute name is s (small and capital letters alike) *)
    VAR p, n, j: INTEGER; ok: BOOLEAN; c: CHAR;
  BEGIN
    p := AttrP(e, name); ok := p >= 0;
    IF ok THEN
      n := ALen(p); j := 0;
      WHILE ok & (j < n) DO
        c := ACh(p, j); IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END;
        IF (j >= LEN(s)) OR (s[j] # c) THEN ok := FALSE END; INC(j)
      END;
      ok := ok & ((n >= LEN(s)) OR (s[n] = 0X))
    END
    RETURN ok
  END AttrIs;

  PROCEDURE AttrStarts(e, name: INTEGER; s: ARRAY OF CHAR): BOOLEAN;
    VAR p, n, j: INTEGER; ok: BOOLEAN; c: CHAR;
  BEGIN
    p := AttrP(e, name); ok := p >= 0;
    IF ok THEN
      n := ALen(p); j := 0;
      WHILE ok & (j < LEN(s)) & (s[j] # 0X) DO
        IF j >= n THEN ok := FALSE ELSE c := ACh(p, j); IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END; IF c # s[j] THEN ok := FALSE END END;
        INC(j)
      END
    END
    RETURN ok
  END AttrStarts;

  (* ---------- text: entities ---------- *)

  PROCEDURE HbIs(i: INTEGER; s: ARRAY OF CHAR): BOOLEAN;   (* hb[i ..] starts with s *)
    VAR j: INTEGER; ok: BOOLEAN;
  BEGIN
    j := 0; ok := TRUE;
    WHILE ok & (j < LEN(s)) & (s[j] # 0X) DO IF (i + j >= HB) OR (hb[i + j] # s[j]) THEN ok := FALSE END; INC(j) END
    RETURN ok
  END HbIs;

  PROCEDURE Entity(VAR i: INTEGER; to: INTEGER; VAR b: ARRAY OF CHAR; VAR n: INTEGER);   (* hb[i] = "&" *)
    VAR v, j, d, u: INTEGER; c: CHAR; ok: BOOLEAN;
  BEGIN
    u := -1; j := i + 1;
    IF (j < to) & (hb[j] = "#") THEN
      INC(j); v := 0; ok := FALSE;
      IF (j < to) & ((hb[j] = "x") OR (hb[j] = "X")) THEN
        INC(j); WHILE (j < to) & (HexV(hb[j]) >= 0) & (v < 1114112) DO v := v * 16 + HexV(hb[j]); INC(j); ok := TRUE END
      ELSE WHILE (j < to) & IsDigit(hb[j]) & (v < 1114112) DO v := v * 10 + ORD(hb[j]) - ORD("0"); INC(j); ok := TRUE END
      END;
      IF ok THEN u := v; IF (j < to) & (hb[j] = ";") THEN INC(j) END END
    ELSIF HbIs(j, "amp;") THEN u := 38; j := j + 4
    ELSIF HbIs(j, "lt;") THEN u := 60; j := j + 3
    ELSIF HbIs(j, "gt;") THEN u := 62; j := j + 3
    ELSIF HbIs(j, "quot;") THEN u := 34; j := j + 5
    ELSIF HbIs(j, "apos;") THEN u := 39; j := j + 5
    ELSIF HbIs(j, "nbsp;") THEN u := 160; j := j + 5
    ELSIF HbIs(j, "copy;") THEN u := 169; j := j + 5
    ELSIF HbIs(j, "laquo;") THEN u := 171; j := j + 6
    ELSIF HbIs(j, "raquo;") THEN u := 187; j := j + 6
    ELSIF HbIs(j, "ndash;") THEN u := 8211; j := j + 6
    ELSIF HbIs(j, "mdash;") THEN u := 8212; j := j + 6
    ELSIF HbIs(j, "rsquo;") THEN u := 8217; j := j + 6
    ELSIF HbIs(j, "lsquo;") THEN u := 8216; j := j + 6
    ELSIF HbIs(j, "ldquo;") THEN u := 8220; j := j + 6
    ELSIF HbIs(j, "rdquo;") THEN u := 8221; j := j + 6
    ELSIF HbIs(j, "hellip;") THEN u := 8230; j := j + 7
    ELSIF HbIs(j, "amp") THEN u := 38; j := j + 3
    END;
    IF u > 0 THEN d := u; Utf8(b, n, d); i := j ELSE c := "&"; AddCh(b, n, c); INC(i) END
  END Entity;

  PROCEDURE Decode(from, len: INTEGER; VAR b: ARRAY OF CHAR; VAR n: INTEGER);   (* hb[from ..] with its entities, onto b *)
    VAR i, to: INTEGER; c: CHAR;
  BEGIN
    i := from; to := from + len;
    WHILE i < to DO IF hb[i] = "&" THEN Entity(i, to, b, n) ELSE c := hb[i]; AddCh(b, n, c); INC(i) END END
  END Decode;

  PROCEDURE AddAttr(p: INTEGER; VAR b: ARRAY OF CHAR; VAR n: INTEGER);   (* the value of the attribute property p *)
    VAR s, from, len: INTEGER;
  BEGIN
    IF pK[p] = kI THEN from := pI[p]; len := FLOOR(pR[p]); Decode(from, len, b, n) ELSIF pK[p] = kS THEN s := pI[p]; AddS(b, n, s, 0, -1) END
  END AddAttr;

  PROCEDURE AttrStr(e, name: INTEGER): INTEGER;   (* the string of attribute name; noStr when there is none *)
    VAR p, n, s: INTEGER;
  BEGIN
    p := AttrP(e, name); s := noStr;
    IF p >= 0 THEN
      IF pK[p] = kS THEN s := pI[p] ELSE n := 0; AddAttr(p, hob, n); s := NewStr(hob, n) END
    END
    RETURN s
  END AttrStr;

  PROCEDURE TextOf(e: INTEGER; inner: BOOLEAN; VAR b: ARRAY OF CHAR; VAR n: INTEGER);   (* the letters of e and inside it *)
    VAR a, p, s, par: INTEGER;
  BEGIN
    IF TagOf(e) = aHText THEN
      p := FindOwn(e, aText);
      IF p >= 0 THEN
        IF pK[p] = kS THEN s := pI[p]; AddS(b, n, s, 0, -1)
        ELSIF pK[p] = kI THEN
          par := ObjOf(e, aParent);
          IF (par >= 0) & Bit(FlagOf(par), fRaw) & ~Bit(FlagOf(par), fRc) THEN
            s := pI[p]; WHILE s < pI[p] + FLOOR(pR[p]) DO AddCh(b, n, hb[s]); INC(s) END
          ELSE s := pI[p]; par := FLOOR(pR[p]); Decode(s, par, b, n)
          END
        END
      END
    ELSIF ~inner OR ~Bit(FlagOf(e), fHide) & (TagOf(e) # Atom("style")) THEN
      a := ObjOf(e, aKids);
      IF a >= 0 THEN p := oFirst[a]; WHILE p >= 0 DO IF pK[p] = kO THEN TextOf(pI[p], inner, b, n) END; p := pNext[p] END END
    END
  END TextOf;

  PROCEDURE SetText(e, s: INTEGER);   (* textContent := s *)
    VAR t: INTEGER;
  BEGIN
    IF TagOf(e) = aHText THEN SetOwn(e, aText, kS, s, 0.0); dirty := TRUE
    ELSE
      ClearKids(e);
      IF SLen(s) > 0 THEN t := NewNode(aHText); SetOwn(t, aText, kS, s, 0.0); Attach(e, t, -1) END
    END
  END SetText;

  (* ---------- reading HTML into nodes ---------- *)

  PROCEDURE HLetter(c: CHAR): BOOLEAN;
  BEGIN RETURN (c >= "a") & (c <= "z") OR (c >= "A") & (c <= "Z")
  END HLetter;

  PROCEDURE HName(VAR p: INTEGER; to: INTEGER): INTEGER;   (* a name of a tag or an attribute, in small letters: its atom *)
    VAR b: ARRAY 64 OF CHAR; n: INTEGER; c: CHAR;
  BEGIN
    n := 0;
    WHILE (p < to) & ~IsSpace(hb[p]) & (hb[p] # ">") & (hb[p] # "/") & (hb[p] # "=") DO
      c := hb[p]; IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END;
      IF n < 63 THEN b[n] := c; INC(n) END; INC(p)
    END
    RETURN AtomOf(b, 0, n)
  END HName;

  PROCEDURE CloseAt(q, t: INTEGER): BOOLEAN;   (* hb[q ..] is </ and the tag t *)
    VAR k, n: INTEGER; ok: BOOLEAN; c: CHAR;
  BEGIN
    ok := (hb[q] = "<") & (hb[q + 1] = "/");
    IF ok THEN
      n := atLen[t]; k := 0;
      WHILE ok & (k < n) DO
        c := hb[q + 2 + k]; IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END;
        IF c # atC[atOff[t] + k] THEN ok := FALSE END; INC(k)
      END;
      ok := ok & ~HLetter(hb[q + 2 + n])
    END
    RETURN ok
  END CloseAt;

  PROCEDURE NewText(par, from, len: INTEGER);
    VAR t: INTEGER;
  BEGIN
    IF len > 0 THEN t := NewNode(aHText); SetOwn(t, aText, kI, from, FLT(len)); Attach(par, t, -1) END
  END NewText;

  PROCEDURE ParseHtml(from, to, root: INTEGER);   (* hb[from .. to) -> nodes, children of root *)
    VAR p, q, t, e, d, k, an, vs, vl, f, p0: INTEGER; st, stT: ARRAY 512 OF INTEGER; qc: CHAR; old: BOOLEAN;
  BEGIN
    old := noGc; SetNoGc(TRUE);
    d := 1; st[0] := root; stT[0] := 0; p := from;
    WHILE (p < to) & ~err DO
      IF (hb[p] = "<") & (p + 1 < to) & ((hb[p + 1] = "!") OR (hb[p + 1] = "?")) THEN   (* a comment, <!DOCTYPE> *)
        IF (p + 3 < to) & (hb[p + 2] = "-") & (hb[p + 3] = "-") THEN
          p := p + 4; WHILE (p + 2 < to) & ~((hb[p] = "-") & (hb[p + 1] = "-") & (hb[p + 2] = ">")) DO INC(p) END; p := p + 3
        ELSE WHILE (p < to) & (hb[p] # ">") DO INC(p) END; INC(p)
        END
      ELSIF (hb[p] = "<") & (p + 2 < to) & (hb[p + 1] = "/") & HLetter(hb[p + 2]) THEN   (* </tag> *)
        p := p + 2; t := HName(p, to); WHILE (p < to) & (hb[p] # ">") DO INC(p) END; INC(p);
        k := d - 1; WHILE (k > 0) & (stT[k] # t) DO DEC(k) END;
        IF k > 0 THEN d := k END
      ELSIF (hb[p] = "<") & (p + 1 < to) & HLetter(hb[p + 1]) THEN   (* <tag ...> *)
        INC(p); t := HName(p, to); f := tagFlag[t];
        IF Bit(f, fClosesP) THEN
          k := d - 1; WHILE (k > 0) & ~Bit(tagFlag[stT[k]], fP) & ~Bit(tagFlag[stT[k]], fClosesP) & (d - 1 - k < 4) DO DEC(k) END;
          IF (k > 0) & Bit(tagFlag[stT[k]], fP) THEN d := k END
        END;
        IF Bit(f, fLi) THEN
          k := d - 1; WHILE (k > 0) & ~Bit(tagFlag[stT[k]], fLi) & ~Bit(tagFlag[stT[k]], fUlOl) DO DEC(k) END;
          IF (k > 0) & Bit(tagFlag[stT[k]], fLi) THEN d := k END
        ELSIF Bit(f, fDtDd) THEN
          k := d - 1; WHILE (k > 0) & ~Bit(tagFlag[stT[k]], fDtDd) & ~Bit(tagFlag[stT[k]], fDl) DO DEC(k) END;
          IF (k > 0) & Bit(tagFlag[stT[k]], fDtDd) THEN d := k END
        ELSIF Bit(f, fTr) THEN
          k := d - 1; WHILE (k > 0) & ~Bit(tagFlag[stT[k]], fTr) & ~Bit(tagFlag[stT[k]], fTableBox) DO DEC(k) END;
          IF (k > 0) & Bit(tagFlag[stT[k]], fTr) THEN d := k END
        ELSIF Bit(f, fCell) THEN
          k := d - 1; WHILE (k > 0) & ~Bit(tagFlag[stT[k]], fCell) & ~Bit(tagFlag[stT[k]], fTr) & ~Bit(tagFlag[stT[k]], fTableBox) DO DEC(k) END;
          IF (k > 0) & Bit(tagFlag[stT[k]], fCell) THEN d := k END
        ELSIF Bit(f, fOpt) THEN
          IF (d > 1) & Bit(tagFlag[stT[d - 1]], fOpt) THEN DEC(d) END
        END;
        e := NewNode(t); Attach(st[d - 1], e, -1);
        WHILE (p < to) & (hb[p] # ">") DO   (* the attributes *)
          IF IsSpace(hb[p]) OR (hb[p] = "/") OR (hb[p] = 22X) OR (hb[p] = "'") THEN INC(p)
          ELSE
            p0 := p; an := HName(p, to);
            WHILE (p < to) & IsSpace(hb[p]) DO INC(p) END;
            vs := p; vl := 0;
            IF (p < to) & (hb[p] = "=") THEN
              INC(p); WHILE (p < to) & IsSpace(hb[p]) DO INC(p) END;
              IF (p < to) & ((hb[p] = 22X) OR (hb[p] = "'")) THEN
                qc := hb[p]; INC(p); vs := p; WHILE (p < to) & (hb[p] # qc) DO INC(p) END; vl := p - vs; INC(p)
              ELSE vs := p; WHILE (p < to) & ~IsSpace(hb[p]) & (hb[p] # ">") DO INC(p) END; vl := p - vs
              END
            ELSIF p = p0 THEN INC(p)
            END;
            IF (an # 0) & (AttrP(e, an) < 0) THEN SetAttrRaw(e, an, vs, vl) END
          END
        END;
        INC(p);
        IF Bit(f, fRaw) THEN   (* script, style, textarea, title, noscript: their text up to </tag *)
          q := p; WHILE (q < to) & ~CloseAt(q, t) DO INC(q) END;
          NewText(e, p, q - p);
          p := q; WHILE (p < to) & (hb[p] # ">") DO INC(p) END; INC(p)
        ELSIF ~Bit(f, fVoid) & (hb[p - 2] # "/") & (d < 511) THEN st[d] := e; stT[d] := t; INC(d)
        END
      ELSE   (* text *)
        vs := p; INC(p);
        WHILE (p < to) & ~((hb[p] = "<") & (p + 1 < to) & (HLetter(hb[p + 1]) OR (hb[p + 1] = "/") OR (hb[p + 1] = "!") OR (hb[p + 1] = "?"))) DO INC(p) END;
        NewText(st[d - 1], vs, p - vs)
      END
    END;
    SetNoGc(old)
  END ParseHtml;

  (* ---------- writing nodes as HTML (into hob) ---------- *)

  PROCEDURE OCh(c: CHAR);
  BEGIN IF hon < HOB - 1 THEN hob[hon] := c; INC(hon) END
  END OCh;

  PROCEDURE OStr(s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO OCh(s[i]); INC(i) END
  END OStr;

  PROCEDURE OAtom(a: INTEGER);
    VAR k: INTEGER; c: CHAR;
  BEGIN FOR k := 0 TO atLen[a] - 1 DO c := atC[atOff[a] + k]; OCh(c) END
  END OAtom;

  PROCEDURE OInt(v: INTEGER);
    VAR t: ARRAY 12 OF CHAR; k: INTEGER;
  BEGIN
    IF v < 0 THEN OCh("-"); v := -v END;
    k := 0; REPEAT t[k] := CHR(ORD("0") + v MOD 10); v := v DIV 10; INC(k) UNTIL v = 0;
    WHILE k > 0 DO DEC(k); OCh(t[k]) END
  END OInt;

  PROCEDURE OEsc(s: INTEGER; attr, esc: BOOLEAN);   (* the string s, with & < > (and " in attributes) as entities *)
    VAR k: INTEGER; c: CHAR;
  BEGIN
    FOR k := 0 TO SLen(s) - 1 DO
      c := SCh(s, k);
      IF ~esc THEN OCh(c)
      ELSIF c = "&" THEN OStr("&amp;") ELSIF c = "<" THEN OStr("&lt;") ELSIF c = ">" THEN OStr("&gt;")
      ELSIF (c = 22X) & attr THEN OStr("&quot;")
      ELSE OCh(c)
      END
    END
  END OEsc;

  PROCEDURE ORaw(from, len: INTEGER);
    VAR k: INTEGER;
  BEGIN FOR k := from TO from + len - 1 DO OCh(hb[k]) END
  END ORaw;

  PROCEDURE OVal(p: INTEGER; attr: BOOLEAN);   (* the value of property p *)
    VAR n, k: INTEGER; c: CHAR;
  BEGIN
    IF pK[p] = kI THEN ORaw(pI[p], FLOOR(pR[p]))
    ELSIF pK[p] = kS THEN OEsc(pI[p], attr, TRUE)
    ELSE n := 0; AddVal(tb, n, pK[p], pI[p], pR[p], FALSE, FALSE, 0); FOR k := 0 TO n - 1 DO c := tb[k]; OCh(c) END
    END
  END OVal;

  PROCEDURE OCss(a: INTEGER);   (* a name of a style property: backgroundColor -> background-color *)
    VAR k: INTEGER; c: CHAR;
  BEGIN
    FOR k := 0 TO atLen[a] - 1 DO
      c := atC[atOff[a] + k]; IF (c >= "A") & (c <= "Z") THEN OCh("-"); OCh(CHR(ORD(c) + 32)) ELSE OCh(c) END
    END
  END OCss;

  PROCEDURE StyleNone(e: INTEGER): BOOLEAN;   (* e.style.display is none *)
    VAR st, p: INTEGER;
  BEGIN
    st := ObjOf(e, aStyle); p := -1; IF st >= 0 THEN p := FindOwn(st, aDisplay) END
    RETURN (p >= 0) & (pK[p] = kS) & SameStr(pI[p], AtomStr(aNone))
  END StyleNone;

  PROCEDURE Listens(o, type: INTEGER): BOOLEAN;   (* o has listeners for type, or an on... property or attribute *)
    VAR on, arr, p: INTEGER; r: BOOLEAN;
  BEGIN
    on := ObjOf(o, aOn); arr := ObjOf(on, type); r := (arr >= 0) & (oLen[arr] > 0);
    IF ~r & (type = aClick) THEN
      p := FindOwn(o, aOnclick); r := (p >= 0) & ((pK[p] = kO) & (oK[pI[p]] = oFun) OR (pK[p] = kF));
      IF ~r THEN r := AttrP(o, aOnclick) >= 0 END
    END
    RETURN r
  END Listens;

  PROCEDURE Buttonish(e: INTEGER; under: BOOLEAN): BOOLEAN;   (* tapped, it may do something for a listener above it *)
    VAR t: INTEGER;
  BEGIN
    t := TagOf(e)
    RETURN Bit(tagFlag[t], fButton) OR AttrIs(e, aRole, "button")
      OR (t = Atom("a")) & ((AttrP(e, aHref) < 0) OR AttrStarts(e, aHref, "#") OR AttrStarts(e, aHref, "javascript"))
      OR under & ((t = Atom("li")) OR (t = Atom("td")) OR (t = Atom("img")) OR (t = Atom("span")))
  END Buttonish;

  PROCEDURE ButtonKids(e: INTEGER): BOOLEAN;   (* a child of e can be tapped for a listener of e *)
    VAR a, p: INTEGER; r: BOOLEAN;
  BEGIN
    r := FALSE; a := ObjOf(e, aKids);
    IF a >= 0 THEN p := oFirst[a]; WHILE (p >= 0) & ~r DO IF (pK[p] = kO) & IsElement(pI[p]) & Buttonish(pI[p], TRUE) THEN r := TRUE END; p := pNext[p] END END
    RETURN r
  END ButtonKids;

  PROCEDURE HasWords(e: INTEGER): BOOLEAN;   (* some letter that is not a space inside e *)
    VAR n, k: INTEGER; r: BOOLEAN;
  BEGIN
    n := 0; TextOf(e, TRUE, tb, n); r := FALSE; k := 0;
    WHILE ~r & (k < n) DO IF ~IsSpace(tb[k]) THEN r := TRUE END; INC(k) END
    RETURN r
  END HasWords;

  PROCEDURE OLink(e: INTEGER);
  BEGIN OStr(" href="); OCh(22X); OStr("nora:jsclick?"); OInt(zGen); OCh("."); OInt(e); OCh(22X)
  END OLink;

  PROCEDURE Ser(e: INTEGER; page, under, inLink: BOOLEAN);   (* node e as HTML; page: for Nora (no scripts, taps as links) *)
    VAR t, f, a, p, st, n, vA: INTEGER; click, btn, isA, raw: BOOLEAN;
  BEGIN
    t := TagOf(e); f := tagFlag[t]; vA := Atom("value");
    IF t = aHText THEN
      p := FindOwn(e, aText); a := ObjOf(e, aParent);
      raw := (a >= 0) & Bit(FlagOf(a), fRaw) & ~Bit(FlagOf(a), fRc);
      IF p >= 0 THEN IF pK[p] = kI THEN ORaw(pI[p], FLOOR(pR[p])) ELSIF pK[p] = kS THEN OEsc(pI[p], FALSE, ~raw) END END
    ELSIF (t = aDoc) OR (t = aFrag) THEN
      a := ObjOf(e, aKids); IF a >= 0 THEN p := oFirst[a]; WHILE p >= 0 DO IF pK[p] = kO THEN Ser(pI[p], page, under, inLink) END; p := pNext[p] END END
    ELSIF page & (Bit(f, fHide) OR (AttrP(e, aHidden) >= 0) OR StyleNone(e) OR (FindOwn(e, aCss) >= 0)) THEN   (* not shown (CSS too) *)
    ELSE
      click := FALSE; btn := FALSE; isA := t = Atom("a");
      IF page THEN
        IF Listens(e, aClick) THEN under := TRUE; click := ~ButtonKids(e)   (* a list that listens: its items become the links *)
        ELSIF (under OR anyDelegate) & ~inLink & Buttonish(e, under) THEN click := TRUE
        END;
        btn := click & (Bit(f, fButton) OR (t = Atom("input")))
      END;
      IF btn THEN
        OStr("<a"); OLink(e); OStr(">[");
        IF ~HasWords(e) THEN
          p := AttrP(e, aLabel); IF p < 0 THEN p := AttrP(e, aTitle) END; IF p < 0 THEN p := AttrP(e, Atom("value")) END;
          IF p >= 0 THEN OVal(p, FALSE) ELSE OCh("*") END
        END
      ELSE
        OCh("<"); OAtom(t);
        a := ObjOf(e, aAttrs); st := ObjOf(e, aStyle);
        IF a >= 0 THEN
          p := oFirst[a];
          WHILE p >= 0 DO
            IF ~(click & isA & (pKey[p] = aHref)) & ~((st >= 0) & (pKey[p] = aStyleA)) & ~(pK[p] = kU) & ~((pKey[p] = vA) & (FindOwn(e, aValue) >= 0)) THEN
              OCh(" "); OAtom(pKey[p]); OStr("="); OCh(22X); OVal(p, TRUE); OCh(22X)
            END;
            p := pNext[p]
          END
        END;
        IF st >= 0 THEN
          OStr(" style="); OCh(22X); p := oFirst[st]; n := 0;
          WHILE p >= 0 DO
            IF (pKey[p] >= 0) & (pK[p] # kU) & ~((pK[p] = kS) & (SLen(pI[p]) = 0)) THEN
              IF n > 0 THEN OStr("; ") END; OCss(pKey[p]); OStr(": "); OVal(p, TRUE); INC(n)
            END;
            p := pNext[p]
          END;
          OCh(22X)
        END;
        p := FindOwn(e, aValue); IF p >= 0 THEN OStr(" value="); OCh(22X); OVal(p, TRUE); OCh(22X) END;
        IF click & isA THEN OLink(e) END;
        OCh(">");
        IF click & ~isA THEN OStr("<a"); OLink(e); OCh(">") END
      END;
      IF ~Bit(f, fVoid) OR btn THEN
        a := ObjOf(e, aKids);
        IF a >= 0 THEN p := oFirst[a]; WHILE p >= 0 DO IF pK[p] = kO THEN Ser(pI[p], page, under, inLink OR click) END; p := pNext[p] END END;
        IF btn THEN OStr("]</a> ")
        ELSE IF click & ~isA THEN OStr("</a>") END; OStr("</"); OAtom(t); OCh(">")
        END
      END
    END
  END Ser;

  (* ---------- the style of an element: an object of its own, from the attribute style ---------- *)

  PROCEDURE CssName(VAR p: INTEGER; to: INTEGER; VAR b: ARRAY OF CHAR; VAR n: INTEGER);   (* background-color -> backgroundColor *)
    VAR up: BOOLEAN; c: CHAR;
  BEGIN
    up := FALSE;
    WHILE (p < to) & (hb[p] # ":") & (hb[p] # ";") DO
      c := hb[p];
      IF c = "-" THEN up := n > 0
      ELSIF ~IsSpace(c) THEN
        IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END;
        IF up & (c >= "a") & (c <= "z") THEN c := CHR(ORD(c) - 32) END; up := FALSE; AddCh(b, n, c)
      END;
      INC(p)
    END
  END CssName;

  PROCEDURE ParseCss(st, from, to: INTEGER);   (* "a: b; c-d: e" (in hb) -> st.a = "b", st.cD = "e" *)
    VAR p, n, key, vs, ve, m, s: INTEGER; b: ARRAY 64 OF CHAR;
  BEGIN
    p := from;
    WHILE p < to DO
      n := 0; CssName(p, to, b, n);
      IF (p < to) & (hb[p] = ":") THEN
        INC(p); WHILE (p < to) & IsSpace(hb[p]) DO INC(p) END;
        vs := p; WHILE (p < to) & (hb[p] # ";") DO INC(p) END; ve := p; WHILE (ve > vs) & IsSpace(hb[ve - 1]) DO DEC(ve) END;
        IF n > 0 THEN key := AtomOf(b, 0, n); m := 0; Decode(vs, ve - vs, tb, m); s := NewStr(tb, m); SetOwn(st, key, kS, s, 0.0) END
      END;
      IF p < to THEN INC(p) END
    END
  END ParseCss;

  PROCEDURE StyleOf(e: INTEGER): INTEGER;   (* e.style (made from the attribute the first time); noGc *)
    VAR st, p, k, n: INTEGER;
  BEGIN
    st := ObjOf(e, aStyle);
    IF st < 0 THEN
      st := NewObj(oPlain, objectProto); SetOwn(e, aStyle, kO, st, 0.0);
      p := AttrP(e, aStyleA);
      IF p >= 0 THEN
        IF pK[p] = kI THEN ParseCss(st, pI[p], pI[p] + FLOOR(pR[p]))
        ELSIF (pK[p] = kS) & (hTop + SLen(pI[p]) < HB) THEN
          n := SLen(pI[p]); FOR k := 0 TO n - 1 DO hb[hTop + k] := SCh(pI[p], k) END; ParseCss(st, hTop, hTop + n); hTop := hTop + n
        END
      END;
      dirty := TRUE
    END
    RETURN st
  END StyleOf;

  (* ---------- finding elements: selectors ---------- *)

  PROCEDURE SelLow(s, k: INTEGER): CHAR;
    VAR c: CHAR;
  BEGIN c := SCh(s, k); IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END
    RETURN c
  END SelLow;

  PROCEDURE NameCh(c: CHAR): BOOLEAN;   (* a letter of a name in a selector *)
  BEGIN RETURN HLetter(c) OR IsDigit(c) OR (c = "-") OR (c = "_") OR (ORD(c) >= 128)
  END NameCh;

  PROCEDURE AtomEqSel(a, s, from, to: INTEGER; low: BOOLEAN): BOOLEAN;   (* the atom a is s[from .. to) *)
    VAR k: INTEGER; ok: BOOLEAN; c: CHAR;
  BEGIN
    ok := atLen[a] = to - from; k := 0;
    WHILE ok & (k < to - from) DO IF low THEN c := SelLow(s, from + k) ELSE c := SCh(s, from + k) END; IF atC[atOff[a] + k] # c THEN ok := FALSE END; INC(k) END
    RETURN ok
  END AtomEqSel;

  PROCEDURE AtomOfSel(s, from, to: INTEGER; low: BOOLEAN): INTEGER;
    VAR b: ARRAY 64 OF CHAR; n, k: INTEGER; c: CHAR;
  BEGIN
    n := 0; k := from; WHILE (k < to) & (n < 63) DO IF low THEN c := SelLow(s, k) ELSE c := SCh(s, k) END; b[n] := c; INC(n); INC(k) END
    RETURN AtomOf(b, 0, n)
  END AtomOfSel;

  PROCEDURE ValMatch(p, s, from, to, op: INTEGER): BOOLEAN;   (* attribute value of property p against s[from .. to); op: = ^ $ * ~ *)
    VAR n, m, k, j, st: INTEGER; ok: BOOLEAN;
  BEGIN
    n := ALen(p); m := to - from; ok := FALSE;
    IF op = ORD("=") THEN
      ok := n = m; k := 0; WHILE ok & (k < m) DO IF ACh(p, k) # SCh(s, from + k) THEN ok := FALSE END; INC(k) END
    ELSIF op = ORD("^") THEN
      ok := n >= m; k := 0; WHILE ok & (k < m) DO IF ACh(p, k) # SCh(s, from + k) THEN ok := FALSE END; INC(k) END
    ELSIF op = ORD("$") THEN
      ok := n >= m; k := 0; WHILE ok & (k < m) DO IF ACh(p, n - m + k) # SCh(s, from + k) THEN ok := FALSE END; INC(k) END
    ELSIF op = ORD("*") THEN
      j := 0; WHILE ~ok & (j + m <= n) DO ok := TRUE; k := 0; WHILE ok & (k < m) DO IF ACh(p, j + k) # SCh(s, from + k) THEN ok := FALSE END; INC(k) END; INC(j) END
    ELSE   (* ~ : one of the words *)
      j := 0;
      WHILE ~ok & (j < n) DO
        WHILE (j < n) & IsSpace(ACh(p, j)) DO INC(j) END; st := j;
        WHILE (j < n) & ~IsSpace(ACh(p, j)) DO INC(j) END;
        IF (j - st = m) & (m > 0) THEN ok := TRUE; k := 0; WHILE ok & (k < m) DO IF ACh(p, st + k) # SCh(s, from + k) THEN ok := FALSE END; INC(k) END END
      END
    END
    RETURN ok
  END ValMatch;

  PROCEDURE Compound(e, s, from, to: INTEGER): BOOLEAN;   (* e matches the simple selectors s[from .. to): tag#id.class[a=v]:first-child *)
    VAR k, st, en, p, op, vs, ve, nm: INTEGER; ok: BOOLEAN; q: CHAR;
  BEGIN
    ok := IsElement(e); k := from;
    WHILE ok & (k < to) DO
      q := SCh(s, k);
      IF q = "*" THEN INC(k)
      ELSIF (q = "#") OR (q = ".") THEN
        INC(k); st := k; WHILE (k < to) & NameCh(SCh(s, k)) DO INC(k) END;
        IF q = "#" THEN p := AttrP(e, aId); ok := (p >= 0) & ValMatch(p, s, st, k, ORD("="))
        ELSE p := AttrP(e, aClass); ok := (p >= 0) & ValMatch(p, s, st, k, ORD("~"))
        END
      ELSIF q = "[" THEN
        INC(k); WHILE (k < to) & IsSpace(SCh(s, k)) DO INC(k) END;
        st := k; WHILE (k < to) & NameCh(SCh(s, k)) DO INC(k) END; en := k;
        nm := AtomOfSel(s, st, en, TRUE); p := AttrP(e, nm);
        WHILE (k < to) & IsSpace(SCh(s, k)) DO INC(k) END;
        op := 0;
        IF (k < to) & (SCh(s, k) # "]") THEN
          IF SCh(s, k) = "=" THEN op := ORD("="); INC(k) ELSE op := ORD(SCh(s, k)); k := k + 2 END;
          WHILE (k < to) & IsSpace(SCh(s, k)) DO INC(k) END;
          IF (k < to) & ((SCh(s, k) = 22X) OR (SCh(s, k) = "'")) THEN
            q := SCh(s, k); INC(k); vs := k; WHILE (k < to) & (SCh(s, k) # q) DO INC(k) END; ve := k; INC(k)
          ELSE vs := k; WHILE (k < to) & (SCh(s, k) # "]") & ~IsSpace(SCh(s, k)) DO INC(k) END; ve := k
          END
        END;
        WHILE (k < to) & (SCh(s, k) # "]") DO INC(k) END; INC(k);
        ok := (p >= 0) & ((op = 0) OR ValMatch(p, s, vs, ve, op))
      ELSIF q = ":" THEN
        INC(k); IF (k < to) & (SCh(s, k) = ":") THEN INC(k) END;
        st := k; WHILE (k < to) & NameCh(SCh(s, k)) DO INC(k) END; en := k;
        IF (k < to) & (SCh(s, k) = "(") THEN WHILE (k < to) & (SCh(s, k) # ")") DO INC(k) END; INC(k) END;
        IF AtomEqSel(Atom("first-child"), s, st, en, TRUE) THEN ok := Sibling(e, -1, TRUE) < 0
        ELSIF AtomEqSel(Atom("last-child"), s, st, en, TRUE) THEN ok := Sibling(e, 1, TRUE) < 0
        ELSIF AtomEqSel(Atom("checked"), s, st, en, TRUE) THEN ok := AttrP(e, Atom("checked")) >= 0
        END
      ELSIF NameCh(q) THEN
        st := k; WHILE (k < to) & NameCh(SCh(s, k)) DO INC(k) END;
        ok := AtomEqSel(TagOf(e), s, st, k, TRUE)
      ELSE INC(k)
      END
    END
    RETURN ok
  END Compound;

  PROCEDURE Comb(c: CHAR): BOOLEAN;   (* a space or a combinator between compounds *)
  BEGIN RETURN IsSpace(c) OR (c = ">") OR (c = "+") OR (c = "~")
  END Comb;

  PROCEDURE MatchCx(e, s, from, to: INTEGER): BOOLEAN;   (* a selector without commas: compounds joined by spaces and > *)
    VAR k, cs, ce, depth: INTEGER; ok, child: BOOLEAN; c: CHAR; a: INTEGER;
  BEGIN
    ce := to; WHILE (ce > from) & IsSpace(SCh(s, ce - 1)) DO DEC(ce) END;
    k := ce; depth := 0;   (* back to the start of the last compound (not inside [ ] or ( )) *)
    WHILE (k > from) & ((depth > 0) OR ~Comb(SCh(s, k - 1))) DO
      c := SCh(s, k - 1); IF (c = "]") OR (c = ")") THEN INC(depth) ELSIF (c = "[") OR (c = "(") THEN DEC(depth) END; DEC(k)
    END;
    cs := k; ok := Compound(e, s, cs, ce);
    IF ok THEN
      WHILE (k > from) & IsSpace(SCh(s, k - 1)) DO DEC(k) END;
      child := FALSE;
      IF (k > from) & (SCh(s, k - 1) = ">") THEN child := TRUE; DEC(k) END;
      WHILE (k > from) & IsSpace(SCh(s, k - 1)) DO DEC(k) END;
      IF k > from THEN
        a := ObjOf(e, aParent);
        IF child THEN ok := (a >= 0) & MatchCx(a, s, from, k)
        ELSE ok := FALSE; WHILE ~ok & (a >= 0) DO IF MatchCx(a, s, from, k) THEN ok := TRUE ELSE a := ObjOf(a, aParent) END END
        END
      END
    END
    RETURN ok
  END MatchCx;

  PROCEDURE Matches(e, s: INTEGER): BOOLEAN;   (* e matches the selector s (with commas) *)
    VAR k, st, n, depth: INTEGER; ok: BOOLEAN; c: CHAR;
  BEGIN
    n := SLen(s); k := 0; ok := FALSE;
    WHILE ~ok & (k < n) DO
      st := k; depth := 0;
      WHILE (k < n) & ((SCh(s, k) # ",") OR (depth > 0)) DO
        c := SCh(s, k); IF (c = "[") OR (c = "(") THEN INC(depth) ELSIF (c = "]") OR (c = ")") THEN DEC(depth) END; INC(k)
      END;
      WHILE (st < k) & IsSpace(SCh(s, st)) DO INC(st) END;
      IF st < k THEN ok := MatchCx(e, s, st, k) END;
      INC(k)
    END
    RETURN ok
  END Matches;

  PROCEDURE Hit(e, mode, s: INTEGER): BOOLEAN;   (* mode 1: #id = s, 2: tag s (or all, with a star), 3: the classes in s, 4: the selector s, 5: name = s *)
    VAR ok: BOOLEAN; p, k, st, n: INTEGER;
  BEGIN
    ok := FALSE;
    IF IsElement(e) THEN
      IF mode = 1 THEN p := AttrP(e, aId); ok := (p >= 0) & ValMatch(p, s, 0, SLen(s), ORD("="))
      ELSIF mode = 5 THEN p := AttrP(e, aName); ok := (p >= 0) & ValMatch(p, s, 0, SLen(s), ORD("="))
      ELSIF mode = 2 THEN ok := ((SLen(s) = 1) & (SCh(s, 0) = "*")) OR AtomEqSel(TagOf(e), s, 0, SLen(s), TRUE)
      ELSIF mode = 3 THEN
        p := AttrP(e, aClass); ok := p >= 0; n := SLen(s); k := 0;
        WHILE ok & (k < n) DO
          WHILE (k < n) & IsSpace(SCh(s, k)) DO INC(k) END; st := k; WHILE (k < n) & ~IsSpace(SCh(s, k)) DO INC(k) END;
          IF k > st THEN ok := ValMatch(p, s, st, k, ORD("~")) END
        END
      ELSE ok := Matches(e, s)
      END
    END
    RETURN ok
  END Hit;

  PROCEDURE Search(root, mode, s, res: INTEGER): INTEGER;   (* the elements inside root that Hit; res >= 0: all, into the array res; else the first (-1) *)
    VAR wp: ARRAY 1000 OF INTEGER; d, p, e, a, r: INTEGER;
  BEGIN
    r := -1; d := 0; a := ObjOf(root, aKids); IF a >= 0 THEN wp[0] := oFirst[a]; d := 1 END;
    WHILE (d > 0) & ((r < 0) OR (res >= 0)) DO
      p := wp[d - 1];
      IF p < 0 THEN DEC(d)
      ELSE
        wp[d - 1] := pNext[p];
        IF (pK[p] = kO) & (oK[pI[p]] = oElem) THEN
          e := pI[p];
          IF Hit(e, mode, s) THEN IF res >= 0 THEN ArrPush(res, kO, e, 0.0) ELSE r := e END END;
          a := ObjOf(e, aKids); IF (a >= 0) & (d < 1000) THEN wp[d] := oFirst[a]; INC(d) END
        END
      END
    END
    RETURN r
  END Search;

  PROCEDURE FindTag(t: INTEGER): INTEGER;   (* the first element with tag t in the document *)
    VAR s: INTEGER;
  BEGIN s := AtomStr(t)
    RETURN Search(document, 2, s, -1)
  END FindTag;

  PROCEDURE Clone(e: INTEGER; deep: BOOLEAN): INTEGER;   (* noGc *)
    VAR c, a, b, p: INTEGER;
  BEGIN
    c := NewNode(TagOf(e));
    p := FindOwn(e, aText); IF p >= 0 THEN SetOwn(c, aText, pK[p], pI[p], pR[p]) END;
    a := ObjOf(e, aAttrs); IF a >= 0 THEN b := AttrsObj(c); p := oFirst[a]; WHILE p >= 0 DO SetOwn(b, pKey[p], pK[p], pI[p], pR[p]); p := pNext[p] END END;
    a := ObjOf(e, aStyle); IF a >= 0 THEN b := StyleOf(c); p := oFirst[a]; WHILE p >= 0 DO SetOwn(b, pKey[p], pK[p], pI[p], pR[p]); p := pNext[p] END END;
    IF deep THEN a := ObjOf(e, aKids); IF a >= 0 THEN p := oFirst[a]; WHILE p >= 0 DO IF pK[p] = kO THEN b := Clone(pI[p], TRUE); Attach(c, b, -1) END; p := pNext[p] END END END
    RETURN c
  END Clone;

  PROCEDURE HtmlInto(e, s, before: INTEGER);   (* the HTML in string s, parsed, as children of e (before child before) *)
    VAR n, k, fr, a, p, c: INTEGER;
  BEGIN
    n := SLen(s);
    IF hTop + n < HB THEN
      FOR k := 0 TO n - 1 DO hb[hTop + k] := SCh(s, k) END;
      fr := NewNode(aFrag); ParseHtml(hTop, hTop + n, fr); hTop := hTop + n;
      a := ObjOf(fr, aKids);
      IF a >= 0 THEN
        WHILE oFirst[a] >= 0 DO p := oFirst[a]; c := pI[p]; Attach(e, c, before) END
      END;
      dirty := TRUE
    END
  END HtmlInto;

  PROCEDURE ClassToggle(e, cls, mode: INTEGER): BOOLEAN;   (* mode 1 add, 2 remove, 3 toggle, 4 has; TRUE: it is there after *)
    VAR p, n, k, st, m, j: INTEGER; there, same: BOOLEAN; c: CHAR;
  BEGIN
    p := AttrP(e, aClass); n := 0; there := FALSE; m := SLen(cls);
    IF p >= 0 THEN there := ValMatch(p, cls, 0, m, ORD("~")) END;
    IF (mode = 1) & ~there OR (mode = 3) & ~there THEN
      IF p >= 0 THEN AddAttr(p, hob, n) END;
      IF n > 0 THEN AddCh(hob, n, " ") END; AddS(hob, n, cls, 0, -1);
      k := NewStr(hob, n); SetAttrS(e, aClass, k); there := TRUE
    ELSIF ((mode = 2) OR (mode = 3)) & there THEN
      n := 0; k := 0; j := ALen(p);
      WHILE k < j DO
        WHILE (k < j) & IsSpace(ACh(p, k)) DO INC(k) END; st := k; WHILE (k < j) & ~IsSpace(ACh(p, k)) DO INC(k) END;
        same := k - st = m; IF same THEN m := 0; WHILE same & (m < k - st) DO IF ACh(p, st + m) # SCh(cls, m) THEN same := FALSE END; INC(m) END; m := SLen(cls) END;
        IF (k > st) & ~same THEN IF n > 0 THEN AddCh(hob, n, " ") END; WHILE st < k DO c := ACh(p, st); AddCh(hob, n, c); INC(st) END END
      END;
      k := NewStr(hob, n); SetAttrS(e, aClass, k); there := FALSE
    END
    RETURN there
  END ClassToggle;

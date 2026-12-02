
  (* ---------- ZyN7 v2: the functions of the page, its events and its timers ---------- *)




  PROCEDURE B2I(b: BOOLEAN): INTEGER;
    VAR i: INTEGER;
  BEGIN IF b THEN i := 1 ELSE i := 0 END
    RETURN i
  END B2I;


  PROCEDURE OnAtom(type: INTEGER): INTEGER;   (* click -> onclick *)
    VAR b: ARRAY 64 OF CHAR; n, k: INTEGER;
  BEGIN
    b[0] := "o"; b[1] := "n"; n := 2; k := 0; WHILE (k < atLen[type]) & (n < 63) DO b[n] := atC[atOff[type] + k]; INC(n); INC(k) END
    RETURN AtomOf(b, 0, n)
  END OnAtom;


  PROCEDURE CallListener(fk, fi, this, evAt: INTEGER; handler: BOOLEAN);   (* fn.call(this, event); a handler that gives false: preventDefault *)
  BEGIN
    Push(fk, fi, 0.0); PushO(this); Dup(evAt); Call(1);
    IF handler & (sk[sp - 1] = kB) & (si[sp - 1] = 0) & (sk[evAt] = kO) THEN SetOwn(si[evAt], aPrevented, kB, 1, 0.0) END;
    Drop(1); Uncaught
  END CallListener;

  PROCEDURE Fire(o, type, evAt: INTEGER);   (* the listeners of o for type, and its on... handler *)
    VAR on, arr, n, j, p, hk: INTEGER;
  BEGIN
    on := ObjOf(o, aOn); arr := ObjOf(on, type);
    IF arr >= 0 THEN
      PushO(arr); n := oLen[arr]; j := 0;
      WHILE (j < n) & ~err & (FindOwn(si[evAt], aStopNow) < 0) DO
        p := ArrGet(arr, j);
        IF (p >= 0) & ((pK[p] = kO) & (oK[pI[p]] = oFun) OR (pK[p] = kF)) THEN CallListener(pK[p], pI[p], o, evAt, FALSE) END;
        INC(j)
      END;
      Drop(1)
    END;
    IF ~err & (FindOwn(si[evAt], aStopNow) < 0) THEN
      hk := OnAtom(type); p := FindOwn(o, hk);
      IF (p >= 0) & ((pK[p] = kO) & (oK[pI[p]] = oFun) OR (pK[p] = kF)) THEN CallListener(pK[p], pI[p], o, evAt, TRUE)
      ELSIF (oK[o] = oElem) THEN
        p := AttrP(o, hk);
        IF p >= 0 THEN
          n := 0; AddAttr(p, hob, n);
          IF CompileFn(hob, n) THEN CallListener(sk[sp - 1], si[sp - 1], o, evAt, TRUE) END;
          IF ~err THEN Drop(1) END;
          Uncaught
        END
      END
    END
  END Fire;

  PROCEDURE Dispatch(target, type: INTEGER; bubbles: BOOLEAN): BOOLEAN;   (* the event type, at target and up; TRUE: not prevented *)
    VAR ev, evAt, e, p, base: INTEGER; stop, old, ok: BOOLEAN;
  BEGIN
    old := noGc; SetNoGc(FALSE); base := sp;
    PushO(target); ev := NewObj(oPlain, objectProto); PushO(ev); evAt := sp - 1;
    SetOwn(ev, aType, kS, AtomStr(type), 0.0); SetOwn(ev, aTarget, kO, target, 0.0); SetOwn(ev, aCurTarget, kO, target, 0.0);
    SetOwn(ev, aPrevented, kB, 0, 0.0); SetOwn(ev, Atom("bubbles"), kB, B2I(bubbles), 0.0);
    SetOwn(ev, Atom("preventDefault"), kF, xPrevent, 0.0); SetOwn(ev, Atom("stopPropagation"), kF, xStop, 0.0);
    SetOwn(ev, Atom("stopImmediatePropagation"), kF, xStopNow, 0.0); SetOwn(ev, Atom("timeStamp"), kI, vnow, 0.0);
    e := target; stop := FALSE;
    WHILE (e >= 0) & ~stop & ~err DO
      SetOwn(ev, aCurTarget, kO, e, 0.0);
      Fire(e, type, evAt);
      stop := (FindOwn(ev, aStop) >= 0) OR ~bubbles;
      IF e = document THEN e := global ELSIF e = global THEN e := -1 ELSE e := ObjOf(e, aParent) END
    END;
    p := FindOwn(ev, aPrevented); ok := ~((p >= 0) & (pK[p] = kB) & (pI[p] # 0));
    IF ~err THEN SetSp(base) END;
    SetNoGc(old)
    RETURN ok
  END Dispatch;

  PROCEDURE Listen(o, type, fnAt: INTEGER; add: BOOLEAN);   (* noGc *)
    VAR on, arr, j, p: INTEGER; there: BOOLEAN;
  BEGIN
    IF (sk[fnAt] = kO) & (oK[si[fnAt]] = oFun) OR (sk[fnAt] = kF) THEN
      on := ObjOf(o, aOn); IF on < 0 THEN on := NewObj(oPlain, -1); SetOwn(o, aOn, kO, on, 0.0) END;
      arr := ObjOf(on, type); IF arr < 0 THEN arr := NewArr(); SetOwn(on, type, kO, arr, 0.0) END;
      there := FALSE; j := 0;
      WHILE j < oLen[arr] DO
        p := ArrGet(arr, j);
        IF (p >= 0) & (pK[p] = sk[fnAt]) & (pI[p] = si[fnAt]) THEN there := TRUE; IF ~add THEN SetFn(arr, pKey[p], kU, 0) END END;
        INC(j)
      END;
      IF add & ~there THEN
        ArrPush(arr, sk[fnAt], si[fnAt], sr[fnAt]);
        IF type = aClick THEN
          dirty := TRUE;
          IF (o = document) OR (o = global) OR (oK[o] = oElem) & ((TagOf(o) = aBody) OR (TagOf(o) = aHtml)) THEN anyDelegate := TRUE END
        END
      END
    END
  END Listen;

  PROCEDURE AddTimer(base, argc: INTEGER; every, once: INTEGER): INTEGER;   (* setTimeout/setInterval: the id; noGc *)
    VAR arr, t, d: INTEGER;
  BEGIN
    INC(timerSeq);
    IF (argc > 0) & ((sk[base + 2] = kO) & (oK[si[base + 2]] = oFun) OR (sk[base + 2] = kF)) THEN
      arr := ObjOf(document, aTimers); IF arr < 0 THEN arr := NewArr(); SetOwn(document, aTimers, kO, arr, 0.0) END;
      IF once >= 0 THEN d := once ELSE d := ArgInt(base, argc, 1, 0); IF d < 0 THEN d := 0 END END;
      IF (every > 0) & (d < 1) THEN d := 1 END;
      t := NewObj(oPlain, -1); ArrPush(arr, kO, t, 0.0);
      SetOwn(t, aFn, sk[base + 2], si[base + 2], 0.0); SetOwn(t, aDue, kI, vnow + d, 0.0);
      SetOwn(t, aEvery, kI, every * d, 0.0); SetOwn(t, aTid, kI, timerSeq, 0.0)
    END
    RETURN timerSeq
  END AddTimer;

  PROCEDURE IntOf(o, key: INTEGER): INTEGER;
    VAR p, v: INTEGER;
  BEGIN p := FindOwn(o, key); v := 0; IF (p >= 0) & (pK[p] = kI) THEN v := pI[p] END
    RETURN v
  END IntOf;

  PROCEDURE RunTimers(horizon: INTEGER);   (* the timers, in the order of when they are due, up to horizon ms from now *)
    VAR arr, j, p, t, best, due, bd, ev: INTEGER; quit: BOOLEAN;
  BEGIN
    quit := FALSE; horizon := vnow + horizon;
    WHILE ~quit & (runs < 400) DO
      arr := ObjOf(document, aTimers); best := -1; bd := 0;
      IF arr >= 0 THEN
        FOR j := 0 TO oLen[arr] - 1 DO
          p := ArrGet(arr, j);
          IF (p >= 0) & (pK[p] = kO) THEN
            t := pI[p];
            IF FindOwn(t, aDead) < 0 THEN due := IntOf(t, aDue); IF (best < 0) OR (due < bd) THEN best := t; bd := due END END
          END
        END
      END;
      IF (best < 0) OR (bd > horizon) THEN quit := TRUE
      ELSE
        IF bd > vnow THEN vnow := bd END;
        ev := IntOf(best, aEvery);
        IF ev > 0 THEN SetOwn(best, aDue, kI, vnow + ev, 0.0) ELSE SetOwn(best, aDead, kB, 1, 0.0) END;
        p := FindOwn(best, aFn); Push(pK[p], pI[p], 0.0); PushU; Call(0); Drop(1);
        TopReset; INC(runs)
      END
    END
  END RunTimers;

  PROCEDURE NodeArg(base, argc, j: INTEGER): INTEGER;   (* argument j as a node; -1 *)
    VAR r: INTEGER;
  BEGIN r := -1; IF (j < argc) & IsEl(sk[base + 2 + j], si[base + 2 + j]) THEN r := si[base + 2 + j] END
    RETURN r
  END NodeArg;

  PROCEDURE NodeOrText(base, argc, j: INTEGER): INTEGER;   (* a node, or a string as a new text node; noGc *)
    VAR r, s: INTEGER;
  BEGIN
    r := NodeArg(base, argc, j);
    IF (r < 0) & (j < argc) THEN s := ToStr(base + 2 + j); r := NewNode(aHText); SetOwn(r, aText, kS, s, 0.0) END
    RETURN r
  END NodeOrText;

  PROCEDURE RetNode(base, e: INTEGER);
  BEGIN IF e >= 0 THEN Ret(base, kO, e, 0.0) ELSE Ret(base, kNull, 0, 0.0) END
  END RetNode;

  PROCEDURE AddNode(par, c, before: INTEGER);   (* c (a fragment: its children) into par *)
    VAR a, n: INTEGER;
  BEGIN
    IF (par >= 0) & (c >= 0) THEN
      IF TagOf(c) = aFrag THEN
        a := ObjOf(c, aKids); n := 0;
        IF a >= 0 THEN WHILE (oFirst[a] >= 0) & (n < 100000) DO Attach(par, pI[oFirst[a]], before); INC(n) END END
      ELSE Attach(par, c, before)
      END
    END
  END AddNode;

  PROCEDURE ArgAtom(base, argc, j: INTEGER; low: BOOLEAN): INTEGER;   (* argument j as an atom (a name) *)
    VAR s: INTEGER;
  BEGIN s := ArgStr(base, argc, j)
    RETURN AtomOfSel(s, 0, SLen(s), low)
  END ArgAtom;

  PROCEDURE UriEnc(s: INTEGER; all: BOOLEAN);   (* encodeURIComponent (all) / encodeURI into hob *)
    VAR k, c: INTEGER; ok: BOOLEAN; h: ARRAY 17 OF CHAR; ch: CHAR;
  BEGIN
    h := "0123456789ABCDEF"; hon := 0;
    FOR k := 0 TO SLen(s) - 1 DO
      c := ORD(SCh(s, k));
      ok := (c >= ORD("a")) & (c <= ORD("z")) OR (c >= ORD("A")) & (c <= ORD("Z")) OR (c >= ORD("0")) & (c <= ORD("9"))
        OR (c = ORD("-")) OR (c = ORD("_")) OR (c = ORD(".")) OR (c = ORD("!")) OR (c = ORD("~")) OR (c = ORD("*")) OR (c = ORD("'"))
        OR (c = ORD("(")) OR (c = ORD(")"));
      IF ~ok & ~all THEN
        ok := (c = ORD(";")) OR (c = ORD(",")) OR (c = ORD("/")) OR (c = ORD("?")) OR (c = ORD(":")) OR (c = ORD("@")) OR (c = ORD("&"))
          OR (c = ORD("=")) OR (c = ORD("+")) OR (c = ORD("$")) OR (c = ORD("#"))
      END;
      IF ok THEN ch := CHR(c); OCh(ch) ELSE OCh("%"); ch := h[c DIV 16]; OCh(ch); ch := h[c MOD 16]; OCh(ch) END
    END
  END UriEnc;

  PROCEDURE UriDec(s: INTEGER);
    VAR k, n: INTEGER; c: CHAR;
  BEGIN
    hon := 0; k := 0; n := SLen(s);
    WHILE k < n DO
      c := SCh(s, k);
      IF (c = "%") & (k + 2 < n) & (HexV(SCh(s, k + 1)) >= 0) & (HexV(SCh(s, k + 2)) >= 0) THEN
        c := CHR(HexV(SCh(s, k + 1)) * 16 + HexV(SCh(s, k + 2))); OCh(c); k := k + 3
      ELSE OCh(c); INC(k)
      END
    END
  END UriDec;

  PROCEDURE ValMatchS(s: INTEGER; t: ARRAY OF CHAR): BOOLEAN;   (* the string s is t (small and capital letters alike) *)
    VAR k, n: INTEGER; ok: BOOLEAN; c: CHAR;
  BEGIN
    n := SLen(s); ok := TRUE; k := 0;
    WHILE ok & (k < n) DO c := SelLow(s, k); IF (k >= LEN(t)) OR (t[k] # c) THEN ok := FALSE END; INC(k) END
    RETURN ok & ((n >= LEN(t)) OR (t[n] = 0X))
  END ValMatchS;

  PROCEDURE NativeDom(id, base, argc: INTEGER);   (* document, elements, events, timers, storage *)
    VAR o, e, c, r, s, x, j, nm, par, before, p: INTEGER; old, b: BOOLEAN; ch: CHAR;
  BEGIN
    Room; old := noGc; SetNoGc(TRUE);
    IF sk[base + 1] = kO THEN o := si[base + 1] ELSE o := global END;
    IF (id >= xGetById) & (id < xClsAdd) & (oK[o] # oElem) & (id # xListen) & (id # xUnlisten) THEN
      IF (id = xGetById) OR (id = xQuery) OR (id = xQueryAll) OR (id = xByTag) OR (id = xByClass) OR (id = xCreate) THEN o := document
      ELSE id := xNoop
      END
    END;
    IF id = xGetById THEN s := ArgStr(base, argc, 0); RetNode(base, Search(document, 1, s, -1))
    ELSIF id = xGetByName THEN s := ArgStr(base, argc, 0); r := NewArr(); PushO(r); x := Search(document, 5, s, r); Ret(base, kO, r, 0.0)
    ELSIF id = xQuery THEN s := ArgStr(base, argc, 0); RetNode(base, Search(o, 4, s, -1))
    ELSIF (id = xQueryAll) OR (id = xByTag) OR (id = xByClass) THEN
      s := ArgStr(base, argc, 0); r := NewArr(); PushO(r);
      IF id = xQueryAll THEN x := Search(o, 4, s, r) ELSIF id = xByTag THEN x := Search(o, 2, s, r) ELSE x := Search(o, 3, s, r) END;
      Ret(base, kO, r, 0.0)
    ELSIF id = xCreate THEN nm := ArgAtom(base, argc, 0, TRUE); e := NewNode(nm); Ret(base, kO, e, 0.0)
    ELSIF id = xCreateText THEN s := ArgStr(base, argc, 0); e := NewNode(aHText); SetOwn(e, aText, kS, s, 0.0); Ret(base, kO, e, 0.0)
    ELSIF id = xFragment THEN e := NewNode(aFrag); Ret(base, kO, e, 0.0)
    ELSIF id = xAppend THEN c := NodeArg(base, argc, 0); AddNode(o, c, -1); RetNode(base, c)
    ELSIF id = xRemoveChild THEN c := NodeArg(base, argc, 0); IF (c >= 0) & (ParentOf(c) = o) THEN Unlink(c) END; RetNode(base, c)
    ELSIF id = xInsertBefore THEN c := NodeArg(base, argc, 0); r := NodeArg(base, argc, 1); AddNode(o, c, r); RetNode(base, c)
    ELSIF id = xReplaceChild THEN
      c := NodeArg(base, argc, 0); r := NodeArg(base, argc, 1);
      IF (c >= 0) & (r >= 0) & (ParentOf(r) = o) THEN AddNode(o, c, r); Unlink(r) END; RetNode(base, r)
    ELSIF id = xSetAttr THEN
      nm := ArgAtom(base, argc, 0, TRUE); s := ArgStr(base, argc, 1); SetAttrS(o, nm, s);
      IF nm = aStyleA THEN DelOwn(o, aStyle) END; Ret(base, kU, 0, 0.0)
    ELSIF id = xGetAttr THEN
      nm := ArgAtom(base, argc, 0, TRUE); s := AttrStr(o, nm); IF s = noStr THEN Ret(base, kNull, 0, 0.0) ELSE Ret(base, kS, s, 0.0) END
    ELSIF id = xRemoveAttr THEN nm := ArgAtom(base, argc, 0, TRUE); DelAttr(o, nm); IF nm = aStyleA THEN DelOwn(o, aStyle) END; Ret(base, kU, 0, 0.0)
    ELSIF id = xHasAttr THEN nm := ArgAtom(base, argc, 0, TRUE); Ret(base, kB, B2I(AttrP(o, nm) >= 0), 0.0)
    ELSIF id = xToggleAttr THEN
      nm := ArgAtom(base, argc, 0, TRUE);
      IF AttrP(o, nm) >= 0 THEN DelAttr(o, nm); Ret(base, kB, 0, 0.0) ELSE SetAttrS(o, nm, AtomStr(0)); Ret(base, kB, 1, 0.0) END
    ELSIF (id = xListen) OR (id = xUnlisten) THEN
      IF argc >= 2 THEN nm := ArgAtom(base, argc, 0, FALSE); Listen(o, nm, base + 3, id = xListen) END; Ret(base, kU, 0, 0.0)
    ELSIF id = xRemove THEN Unlink(o); Ret(base, kU, 0, 0.0)
    ELSIF (id = xAppendN) OR (id = xPrepend) OR (id = xAfter) OR (id = xBefore) OR (id = xReplaceWith) THEN
      IF id = xAppendN THEN par := o; before := -1
      ELSIF id = xPrepend THEN par := o; before := KidAt(o, 0)
      ELSIF id = xAfter THEN par := ParentOf(o); before := Sibling(o, 1, FALSE)
      ELSE par := ParentOf(o); before := o
      END;
      IF par >= 0 THEN FOR j := 0 TO argc - 1 DO c := NodeOrText(base, argc, j); IF c # o THEN AddNode(par, c, before) END END END;
      IF (id = xReplaceWith) & (par >= 0) THEN Unlink(o) END;
      Ret(base, kU, 0, 0.0)
    ELSIF id = xClosest THEN
      s := ArgStr(base, argc, 0); e := o; WHILE (e >= 0) & ~Hit(e, 4, s) DO e := ParentOf(e) END; RetNode(base, e)
    ELSIF id = xMatches THEN s := ArgStr(base, argc, 0); Ret(base, kB, B2I(Hit(o, 4, s)), 0.0)
    ELSIF id = xContains THEN c := NodeArg(base, argc, 0); Ret(base, kB, B2I((c >= 0) & Inside(c, o)), 0.0)
    ELSIF id = xHasKids THEN Ret(base, kB, B2I(KidCount(o) > 0), 0.0)
    ELSIF id = xClone THEN
      b := (argc > 0) & Truthy(sk[base + 2], si[base + 2], sr[base + 2]); e := Clone(o, b); Ret(base, kO, e, 0.0)
    ELSIF (id = xWrite) OR (id = xWriteln) THEN
      hon := 0;
      FOR j := 0 TO argc - 1 DO s := ToStr(base + 2 + j); FOR x := 0 TO SLen(s) - 1 DO ch := SCh(s, x); OCh(ch) END END;
      IF id = xWriteln THEN OCh(0AX) END;
      s := NewStr(hob, hon);
      IF (curScript >= 0) & (ParentOf(curScript) >= 0) THEN par := ParentOf(curScript); before := Sibling(curScript, 1, FALSE)
      ELSE par := FindTag(aBody); IF par < 0 THEN par := document END; before := -1
      END;
      HtmlInto(par, s, before); Ret(base, kU, 0, 0.0)
    ELSIF id = xClick THEN SetNoGc(FALSE); b := Dispatch(o, aClick, TRUE); Ret(base, kU, 0, 0.0)
    ELSIF id = xAdjacent THEN
      s := ArgStr(base, argc, 0); x := ArgStr(base, argc, 1);
      IF ValMatchS(s, "beforebegin") THEN par := ParentOf(o); before := o
      ELSIF ValMatchS(s, "afterbegin") THEN par := o; before := KidAt(o, 0)
      ELSIF ValMatchS(s, "afterend") THEN par := ParentOf(o); before := Sibling(o, 1, FALSE)
      ELSE par := o; before := -1
      END;
      IF par >= 0 THEN HtmlInto(par, x, before) END; Ret(base, kU, 0, 0.0)
    ELSIF id = xRect THEN
      e := NewObj(oPlain, objectProto); PushO(e);
      SetOwn(e, Atom("top"), kI, 0, 0.0); SetOwn(e, Atom("left"), kI, 0, 0.0); SetOwn(e, Atom("right"), kI, 0, 0.0);
      SetOwn(e, Atom("bottom"), kI, 0, 0.0); SetOwn(e, Atom("width"), kI, 0, 0.0); SetOwn(e, Atom("height"), kI, 0, 0.0);
      SetOwn(e, Atom("x"), kI, 0, 0.0); SetOwn(e, Atom("y"), kI, 0, 0.0); Ret(base, kO, e, 0.0)
    ELSIF (id >= xClsAdd) & (id <= xClsHas) THEN
      e := ObjOf(o, aEl); b := FALSE;
      IF e >= 0 THEN
        IF (id = xClsAdd) OR (id = xClsRemove) THEN
          FOR j := 0 TO argc - 1 DO s := ToStr(base + 2 + j); b := ClassToggle(e, s, id - xClsAdd + 1) END
        ELSIF id = xClsToggle THEN
          s := ArgStr(base, argc, 0);
          IF argc > 1 THEN
            IF Truthy(sk[base + 3], si[base + 3], sr[base + 3]) THEN b := ClassToggle(e, s, 1) ELSE b := ClassToggle(e, s, 2) END
          ELSE b := ClassToggle(e, s, 3)
          END
        ELSE s := ArgStr(base, argc, 0); b := ClassToggle(e, s, 4)
        END
      END;
      IF (id = xClsToggle) OR (id = xClsHas) THEN Ret(base, kB, B2I(b), 0.0) ELSE Ret(base, kU, 0, 0.0) END
    ELSIF id = xPrevent THEN SetOwn(o, aPrevented, kB, 1, 0.0); Ret(base, kU, 0, 0.0)
    ELSIF id = xStop THEN SetOwn(o, aStop, kB, 1, 0.0); Ret(base, kU, 0, 0.0)
    ELSIF id = xStopNow THEN SetOwn(o, aStop, kB, 1, 0.0); SetOwn(o, aStopNow, kB, 1, 0.0); Ret(base, kU, 0, 0.0)
    ELSIF id = xTimeout THEN x := AddTimer(base, argc, 0, -1); Ret(base, kI, x, 0.0)
    ELSIF id = xInterval THEN x := AddTimer(base, argc, 1, -1); Ret(base, kI, x, 0.0)
    ELSIF id = xFrame THEN x := AddTimer(base, argc, 0, 16); Ret(base, kI, x, 0.0)
    ELSIF id = xMicro THEN x := AddTimer(base, argc, 0, 0); Ret(base, kU, 0, 0.0)
    ELSIF id = xClear THEN
      x := ArgInt(base, argc, 0, -1); r := ObjOf(document, aTimers);
      IF r >= 0 THEN FOR j := 0 TO oLen[r] - 1 DO p := ArrGet(r, j); IF (p >= 0) & (pK[p] = kO) & (IntOf(pI[p], aTid) = x) THEN SetOwn(pI[p], aDead, kB, 1, 0.0) END END END;
      Ret(base, kU, 0, 0.0)
    ELSIF id = xAlert THEN
      x := 0; AddStr(tb, x, "[alert] "); IF argc > 0 THEN s := ToStr(base + 2); AddS(tb, x, s, 0, -1) END; WriteOut(tb, x); Ret(base, kU, 0, 0.0)
    ELSIF id = xConfirm THEN Ret(base, kB, 0, 0.0)
    ELSIF id = xPrompt THEN Ret(base, kNull, 0, 0.0)
    ELSIF id = xComputed THEN
      e := NodeArg(base, argc, 0); IF e >= 0 THEN x := StyleOf(e) ELSE x := NewObj(oPlain, objectProto) END; Ret(base, kO, x, 0.0)
    ELSIF (id >= xGetItem) & (id <= xClearItems) THEN
      r := ObjOf(o, aEl); IF r < 0 THEN r := NewObj(oPlain, -1); SetOwn(o, aEl, kO, r, 0.0) END;
      IF id = xGetItem THEN
        s := ArgStr(base, argc, 0); p := FindOwn(r, StrAtom(s)); IF p >= 0 THEN Ret(base, pK[p], pI[p], 0.0) ELSE Ret(base, kNull, 0, 0.0) END
      ELSIF id = xSetItem THEN s := ArgStr(base, argc, 0); x := ArgStr(base, argc, 1); SetOwn(r, StrAtom(s), kS, x, 0.0); Ret(base, kU, 0, 0.0)
      ELSIF id = xRemoveItem THEN s := ArgStr(base, argc, 0); DelOwn(r, StrAtom(s)); Ret(base, kU, 0, 0.0)
      ELSE r := NewObj(oPlain, -1); SetOwn(o, aEl, kO, r, 0.0); Ret(base, kU, 0, 0.0)
      END
    ELSIF (id = xEncURI) OR (id = xEncURI + 10) THEN s := ArgStr(base, argc, 0); UriEnc(s, id = xEncURI); s := NewStr(hob, hon); Ret(base, kS, s, 0.0)
    ELSIF id = xDecURI THEN s := ArgStr(base, argc, 0); UriDec(s); s := NewStr(hob, hon); Ret(base, kS, s, 0.0)
    ELSIF id = xMedia THEN
      e := NewObj(oPlain, objectProto); PushO(e); s := ArgStr(base, argc, 0);
      SetOwn(e, Atom("matches"), kB, 0, 0.0); SetOwn(e, Atom("media"), kS, s, 0.0);
      SetOwn(e, Atom("addListener"), kF, xNoop, 0.0); SetOwn(e, Atom("removeListener"), kF, xNoop, 0.0);
      SetOwn(e, Atom("addEventListener"), kF, xNoop, 0.0); SetOwn(e, Atom("removeEventListener"), kF, xNoop, 0.0);
      Ret(base, kO, e, 0.0)
    ELSIF id = xNow THEN Ret(base, kI, vnow, 0.0)
    ELSIF id = xAssign THEN s := ArgStr(base, argc, 0); SetOwn(o, aHref, kS, s, 0.0); Ret(base, kU, 0, 0.0)
    ELSE Ret(base, kU, 0, 0.0)
    END;
    SetNoGc(old)
  END NativeDom;

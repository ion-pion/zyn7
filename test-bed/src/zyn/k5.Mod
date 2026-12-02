
  (* ---------- JSON.parse and fetch (ZyN7Dom6) ---------- *)

  PROCEDURE JSpace(s: INTEGER; VAR p: INTEGER);
  BEGIN WHILE (p < SLen(s)) & IsSpace(SCh(s, p)) DO INC(p) END
  END JSpace;

  PROCEDURE JIs(s, p: INTEGER; c: CHAR): BOOLEAN;
  BEGIN RETURN (p < SLen(s)) & (SCh(s, p) = c)
  END JIs;

  PROCEDURE JWord(s: INTEGER; VAR p: INTEGER; w: ARRAY OF CHAR): BOOLEAN;   (* true, false, null at p *)
    VAR k: INTEGER; ok: BOOLEAN;
  BEGIN
    k := 0; ok := TRUE;
    WHILE ok & (k < LEN(w)) & (w[k] # 0X) DO IF ~JIs(s, p + k, w[k]) THEN ok := FALSE END; INC(k) END;
    IF ok THEN p := p + k END
    RETURN ok
  END JWord;

  PROCEDURE JStr(s: INTEGER; VAR p: INTEGER; VAR ok: BOOLEAN): INTEGER;   (* "..." at p: the string *)
    VAR n, v, k: INTEGER; c: CHAR;
  BEGIN
    INC(p); n := 0;
    WHILE (p < SLen(s)) & (SCh(s, p) # 22X) DO
      c := SCh(s, p);
      IF c = "\" THEN
        INC(p); c := SCh(s, p);
        IF c = "n" THEN AddCh(tb, n, 0AX) ELSIF c = "t" THEN AddCh(tb, n, 9X) ELSIF c = "r" THEN AddCh(tb, n, 0DX)
        ELSIF c = "b" THEN AddCh(tb, n, 8X) ELSIF c = "f" THEN AddCh(tb, n, 0CX)
        ELSIF c = "u" THEN
          v := 0; FOR k := 1 TO 4 DO IF p + k < SLen(s) THEN v := v * 16 + HexV(SCh(s, p + k)) END END; p := p + 4;
          IF v > 0 THEN Utf8(tb, n, v) END
        ELSE AddCh(tb, n, c)
        END
      ELSE AddCh(tb, n, c)
      END;
      INC(p)
    END;
    IF p < SLen(s) THEN INC(p) ELSE ok := FALSE END
    RETURN NewStr(tb, n)
  END JStr;

  PROCEDURE JValue(s: INTEGER; VAR p: INTEGER; VAR ok: BOOLEAN; depth: INTEGER);   (* the JSON value at p: pushed *)
    VAR o, k, st, nk, ni: INTEGER; nr: REAL; c: CHAR; more: BOOLEAN;
  BEGIN
    JSpace(s, p);
    IF (p >= SLen(s)) OR (depth > 200) THEN ok := FALSE; PushU
    ELSE
      c := SCh(s, p);
      IF c = "{" THEN
        o := NewObj(oPlain, objectProto); PushO(o); INC(p); JSpace(s, p);
        more := ~JIs(s, p, "}"); IF ~more THEN INC(p) END;
        WHILE more & ok DO
          JSpace(s, p);
          IF JIs(s, p, 22X) THEN k := JStr(s, p, ok); k := StrAtom(k) ELSE ok := FALSE END;
          JSpace(s, p); IF ok & JIs(s, p, ":") THEN INC(p) ELSE ok := FALSE END;
          IF ok THEN JValue(s, p, ok, depth + 1); SetOwn(o, k, sk[sp - 1], si[sp - 1], sr[sp - 1]); Drop(1) END;
          JSpace(s, p);
          IF ok & JIs(s, p, ",") THEN INC(p)
          ELSIF ok & JIs(s, p, "}") THEN INC(p); more := FALSE
          ELSE ok := FALSE
          END
        END
      ELSIF c = "[" THEN
        o := NewArr(); PushO(o); INC(p); JSpace(s, p);
        more := ~JIs(s, p, "]"); IF ~more THEN INC(p) END;
        WHILE more & ok DO
          JValue(s, p, ok, depth + 1); ArrPush(o, sk[sp - 1], si[sp - 1], sr[sp - 1]); Drop(1);
          JSpace(s, p);
          IF ok & JIs(s, p, ",") THEN INC(p)
          ELSIF ok & JIs(s, p, "]") THEN INC(p); more := FALSE
          ELSE ok := FALSE
          END
        END
      ELSIF c = 22X THEN k := JStr(s, p, ok); PushS(k)
      ELSIF JWord(s, p, "true") THEN PushB(TRUE)
      ELSIF JWord(s, p, "false") THEN PushB(FALSE)
      ELSIF JWord(s, p, "null") THEN Push(kNull, 0, 0.0)
      ELSIF (c = "-") OR IsDigit(c) THEN
        st := p; INC(p);
        WHILE (p < SLen(s)) & (IsDigit(SCh(s, p)) OR (SCh(s, p) = ".") OR (SCh(s, p) = "e") OR (SCh(s, p) = "E") OR (SCh(s, p) = "+") OR (SCh(s, p) = "-")) DO INC(p) END;
        k := Sub(s, st, p); ToNum(kS, k, 0.0, nk, ni, nr); Push(nk, ni, nr)
      ELSE ok := FALSE; PushU
      END
    END
  END JValue;

  PROCEDURE JsonParse(s: INTEGER; VAR ok: BOOLEAN);   (* JSON.parse(s): pushed; ok FALSE: not JSON *)
    VAR p: INTEGER;
  BEGIN
    p := 0; ok := TRUE; JValue(s, p, ok, 0); JSpace(s, p); IF p < SLen(s) THEN ok := FALSE END
  END JsonParse;

  PROCEDURE SettleFetch(k, p: INTEGER);   (* the promise p of fetch k: the answer k that came (status 0: it did not) *)
    VAR o, s, x, n: INTEGER;
  BEGIN
    IF fSt[k] = 0 THEN PushS(AtomStr(Atom("TypeError: Failed to fetch"))); Settle(p, 2, sp - 1); Drop(1)
    ELSE
      s := NewStr(fAns[k], fAnsN[k]); PushS(s);
      o := NewObj(oPlain, objectProto); PushO(o);
      SetOwn(o, Atom("#body"), kS, s, 0.0); SetOwn(o, Atom("status"), kI, fSt[k], 0.0);
      SetOwn(o, Atom("ok"), kB, B2I((fSt[k] >= 200) & (fSt[k] < 300)), 0.0); SetOwn(o, Atom("statusText"), kS, AtomStr(0), 0.0);
      n := 0; WHILE (n < 599) & (fUrl[k][n] # 0X) DO tb[n] := fUrl[k][n]; INC(n) END; x := NewStr(tb, n); SetOwn(o, Atom("url"), kS, x, 0.0);
      SetOwn(o, Atom("text"), kF, 721, 0.0); SetOwn(o, Atom("json"), kF, 722, 0.0);
      x := NewObj(oPlain, objectProto); SetOwn(o, Atom("headers"), kO, x, 0.0); SetOwn(x, Atom("get"), kF, xNoop, 0.0);
      Settle(p, 1, sp - 1); Drop(2)
    END
  END SettleFetch;

  PROCEDURE NativeNet(id, base, argc: INTEGER);   (* 720 fetch, 721 response.text, 722 response.json, 723 JSON.parse *)
    VAR s, o, p, q, k, r: INTEGER; ok, old: BOOLEAN;
  BEGIN
    Room; old := noGc; SetNoGc(TRUE);
    IF id = 723 THEN
      s := ArgStr(base, argc, 0); JsonParse(s, ok);
      IF ok THEN Ret(base, sk[sp - 1], si[sp - 1], sr[sp - 1])
      ELSE ThrowErr("SyntaxError", "Unexpected token in JSON", "", ""); Ret(base, kU, 0, 0.0)
      END
    ELSIF id = 720 THEN   (* fetch(url, {method, body}): a promise; Nora fetches it after the page (Fetches, FetchCame) *)
      p := NewPromise();
      IF fN < NFETCH THEN
        s := ArgStr(base, argc, 0);
        IF fN < fCame THEN   (* the page runs again: the same fetch as before? its answer is here *)
          k := 0; WHILE (k < SLen(s)) & (k < 599) & (fUrl[fN][k] = SCh(s, k)) DO INC(k) END;
          IF (k < SLen(s)) & (k < 599) OR (k < 599) & (fUrl[fN][k] # 0X) THEN fCame := fN END
        END;
        k := 0; WHILE (k < SLen(s)) & (k < 599) DO fUrl[fN][k] := SCh(s, k); INC(k) END; fUrl[fN][k] := 0X;
        fPost[fN] := FALSE; fBody[fN][0] := 0X;
        IF (argc > 1) & (sk[base + 3] = kO) THEN
          q := FindOwn(si[base + 3], Atom("method"));
          IF (q >= 0) & (pK[q] = kS) & ValMatchS(pI[q], "post") THEN fPost[fN] := TRUE END;
          q := FindOwn(si[base + 3], Atom("body"));
          IF (q >= 0) & (pK[q] = kS) THEN s := pI[q]; k := 0; WHILE (k < SLen(s)) & (k < 1999) DO fBody[fN][k] := SCh(s, k); INC(k) END; fBody[fN][k] := 0X END
        END;
        q := ObjOf(global, Atom("#fetches")); IF q < 0 THEN q := NewArr(); SetOwn(global, Atom("#fetches"), kO, q, 0.0) END;
        ArrPush(q, kO, p, 0.0); IF fN < fCame THEN SettleFetch(fN, p) END; INC(fN)
      ELSE PushS(AtomStr(Atom("ZyN7: too many fetches"))); Settle(p, 2, sp - 1); Drop(1)
      END;
      Ret(base, kO, p, 0.0)
    ELSIF (id = 721) OR (id = 722) THEN
      q := FindOwn(si[base + 1], Atom("#body")); IF (q >= 0) & (pK[q] = kS) THEN s := pI[q] ELSE s := AtomStr(0) END;
      p := NewPromise();
      IF id = 721 THEN PushS(s); Settle(p, 1, sp - 1); Drop(1)
      ELSE
        JsonParse(s, ok);
        IF ok THEN Settle(p, 1, sp - 1) ELSE Drop(1); PushS(AtomStr(Atom("SyntaxError: the answer is not JSON"))); Settle(p, 2, sp - 1) END;
        Drop(1)
      END;
      Ret(base, kO, p, 0.0)
    ELSE Ret(base, kU, 0, 0.0)
    END;
    SetNoGc(old)
  END NativeNet;

  PROCEDURE Fetches*(): INTEGER;   (* how many fetch(...) the page asked for, so far *)
  BEGIN RETURN fN
  END Fetches;

  PROCEDURE FetchesCame*(): INTEGER;   (* how many of them have their answer here (Nora asks the others) *)
  BEGIN RETURN fCame
  END FetchesCame;

  PROCEDURE FetchUrl*(k: INTEGER; VAR u: ARRAY OF CHAR; VAR post: BOOLEAN; VAR body: ARRAY OF CHAR);   (* what fetch k asks *)
    VAR i: INTEGER;
  BEGIN
    u[0] := 0X; body[0] := 0X; post := FALSE;
    IF (k >= 0) & (k < fN) THEN
      i := 0; WHILE (i < LEN(u) - 1) & (fUrl[k][i] # 0X) DO u[i] := fUrl[k][i]; INC(i) END; u[i] := 0X;
      i := 0; WHILE (i < LEN(body) - 1) & (fBody[k][i] # 0X) DO body[i] := fBody[k][i]; INC(i) END; body[i] := 0X;
      post := fPost[k]
    END
  END FetchUrl;

  PROCEDURE NativeAll(id, base, argc: INTEGER);   (* the natives 600 .. 799 that ZyN7v5 asks of this module *)
  BEGIN IF id >= 720 THEN NativeNet(id, base, argc) ELSIF id >= 700 THEN NativeLib(id, base, argc) ELSE NativeDom(id, base, argc) END
  END NativeAll;


  (* ---------- the built-in functions ---------- *)

  PROCEDURE Ret(base, k, i: INTEGER; r: REAL);   (* the result of a native: in the place of the function *)
  BEGIN sk[base] := k; si[base] := i; sr[base] := r; sp := base + 1
  END Ret;

  PROCEDURE ArgNum(base, argc, j: INTEGER; VAR k, i: INTEGER; VAR r: REAL);
  BEGIN IF j < argc THEN ToNum(sk[base + 2 + j], si[base + 2 + j], sr[base + 2 + j], k, i, r) ELSE k := kNaN; i := 0; r := 0.0 END
  END ArgNum;

  PROCEDURE ArgInt(base, argc, j, def: INTEGER): INTEGER;   (* a whole number, toward zero *)
    VAR k, i: INTEGER; r: REAL;
  BEGIN
    IF (j < argc) & (sk[base + 2 + j] # kU) THEN
      ToNum(sk[base + 2 + j], si[base + 2 + j], sr[base + 2 + j], k, i, r);
      IF k = kI THEN def := i ELSIF k = kR THEN IF r > 2.0E9 THEN def := 2000000000 ELSIF r < -2.0E9 THEN def := -2000000000 ELSIF r >= 0.0 THEN def := FLOOR(r) ELSE def := -FLOOR(-r) END
      ELSIF k = kInf THEN IF i > 0 THEN def := 2000000000 ELSE def := -2000000000 END
      ELSIF k = kNaN THEN def := 0
      END
    END
    RETURN def
  END ArgInt;

  PROCEDURE ArgStr(base, argc, j: INTEGER): INTEGER;
    VAR s: INTEGER;
  BEGIN IF j < argc THEN s := ToStr(base + 2 + j) ELSE s := AtomStr(Atom("undefined")) END
    RETURN s
  END ArgStr;

  PROCEDURE Clamp(v, len: INTEGER): INTEGER;   (* an index that may count from the end *)
  BEGIN IF v < 0 THEN v := v + len; IF v < 0 THEN v := 0 END ELSIF v > len THEN v := len END
    RETURN v
  END Clamp;

  PROCEDURE IndexIn(s, sub, from: INTEGER): INTEGER;
    VAR n, m, k, j, r: INTEGER; ok: BOOLEAN;
  BEGIN
    n := SLen(s); m := SLen(sub); r := -1; IF from < 0 THEN from := 0 END; k := from;
    WHILE (r < 0) & (k + m <= n) DO
      ok := TRUE; j := 0; WHILE ok & (j < m) DO IF SCh(s, k + j) # SCh(sub, j) THEN ok := FALSE END; INC(j) END;
      IF ok THEN r := k END; INC(k)
    END
    RETURN r
  END IndexIn;

  PROCEDURE Sub(s, a, b: INTEGER): INTEGER;   (* s[a .. b) as a new string *)
    VAR n, k: INTEGER;
  BEGIN
    n := 0; IF a < 0 THEN a := 0 END; IF b > SLen(s) THEN b := SLen(s) END;
    AddS(tb, n, s, a, b)
    RETURN NewStr(tb, n)
  END Sub;

  PROCEDURE CallFn(fnAt, thisK0, thisI0: INTEGER; nargs: INTEGER);   (* the args are already on top; result on top *)
  BEGIN callP(nargs)
  END CallFn;

  PROCEDURE Call1(fnAt, thisAt: INTEGER; k, i: INTEGER; r: REAL; idx, arrAt: INTEGER);   (* fn(value, idx, arr) -> on top *)
  BEGIN
    Dup(fnAt); IF thisAt >= 0 THEN Dup(thisAt) ELSE PushU END;
    Push(k, i, r); PushI(idx); Dup(arrAt); callP(3)
  END Call1;

  PROCEDURE JsonStr(VAR b: ARRAY OF CHAR; VAR n: INTEGER; s: INTEGER);
    VAR k: INTEGER; c: CHAR;
  BEGIN
    AddCh(b, n, 22X);
    FOR k := 0 TO SLen(s) - 1 DO
      c := SCh(s, k);
      IF c = 22X THEN AddStr(b, n, "\" + 22X) ELSIF c = "\" THEN AddStr(b, n, "\\") ELSIF c = 0AX THEN AddStr(b, n, "\n")
      ELSIF c = 0DX THEN AddStr(b, n, "\r") ELSIF c = 9X THEN AddStr(b, n, "\t") ELSIF ORD(c) < 32 THEN AddStr(b, n, "\u00"); AddCh(b, n, "0123456789abcdef"[ORD(c) DIV 16]); AddCh(b, n, "0123456789abcdef"[ORD(c) MOD 16])
      ELSE AddCh(b, n, c)
      END
    END;
    AddCh(b, n, 22X)
  END JsonStr;

  PROCEDURE JsonNl(VAR b: ARRAY OF CHAR; VAR n: INTEGER; ind, lvl: INTEGER);
    VAR k: INTEGER;
  BEGIN IF ind > 0 THEN AddCh(b, n, 0AX); FOR k := 1 TO ind * lvl DO AddCh(b, n, " ") END END
  END JsonNl;

  PROCEDURE Json(VAR b: ARRAY OF CHAR; VAR n: INTEGER; k, i: INTEGER; r: REAL; ind, lvl: INTEGER);
    VAR p, m: INTEGER; first: BOOLEAN;
  BEGIN
    IF (k = kU) OR (k = kF) OR (k = kO) & (oK[i] = oFun) THEN AddStr(b, n, "null")
    ELSIF (k = kNaN) OR (k = kInf) THEN AddStr(b, n, "null")
    ELSIF k = kS THEN JsonStr(b, n, i)
    ELSIF (k = kO) & (oK[i] = oArr) THEN
      IF lvl > 30 THEN AddStr(b, n, "null")
      ELSE
        AddCh(b, n, "[");
        FOR m := 0 TO oLen[i] - 1 DO
          IF m > 0 THEN AddCh(b, n, ",") END; JsonNl(b, n, ind, lvl + 1);
          p := ArrGet(i, m); IF p >= 0 THEN Json(b, n, pK[p], pI[p], pR[p], ind, lvl + 1) ELSE AddStr(b, n, "null") END
        END;
        IF oLen[i] > 0 THEN JsonNl(b, n, ind, lvl) END; AddCh(b, n, "]")
      END
    ELSIF k = kO THEN
      IF lvl > 30 THEN AddStr(b, n, "null")
      ELSE
        AddCh(b, n, "{"); first := TRUE; p := oFirst[i];
        WHILE p >= 0 DO
          IF ~((pK[p] = kU) OR (pK[p] = kF) OR (pK[p] = kO) & (oK[pI[p]] = oFun)) THEN
            IF ~first THEN AddCh(b, n, ",") END; first := FALSE; JsonNl(b, n, ind, lvl + 1);
            AddCh(b, n, 22X); AddKey(b, n, pKey[p], FALSE); AddCh(b, n, 22X); AddCh(b, n, ":"); IF ind > 0 THEN AddCh(b, n, " ") END;
            Json(b, n, pK[p], pI[p], pR[p], ind, lvl + 1)
          END;
          p := pNext[p]
        END;
        IF ~first THEN JsonNl(b, n, ind, lvl) END; AddCh(b, n, "}")
      END
    ELSE AddVal(b, n, k, i, r, FALSE, FALSE, 0)
    END
  END Json;

  PROCEDURE NativeObj(id, base, argc: INTEGER);   (* the global functions *)
    VAR k, i, k2, i2, n, s, o, r, j, p, q, rad: INTEGER; x, y: REAL; neg, any: BOOLEAN; c: CHAR;
  BEGIN
    IF id = nLog THEN
      n := 0;
      FOR j := 0 TO argc - 1 DO IF j > 0 THEN AddCh(tb, n, " ") END; AddVal(tb, n, sk[base + 2 + j], si[base + 2 + j], sr[base + 2 + j], TRUE, FALSE, 0) END;
      FOR j := 0 TO n - 1 DO Fisier.Scrie(outH, ORD(tb[j])) END; Fisier.Scrie(outH, 10);
      Ret(base, kU, 0, 0.0)
    ELSIF (id = nFloor) OR (id = nCeil) OR (id = nRound) OR (id = nTrunc) OR (id = nAbs) OR (id = nSign) OR (id = nSqrt) THEN
      ArgNum(base, argc, 0, k, i, x);
      IF (k = kI) & (id # nAbs) & (id # nSign) & (id # nSqrt) THEN Ret(base, kI, i, 0.0)
      ELSIF k = kNaN THEN Ret(base, kNaN, 0, 0.0)
      ELSIF k = kInf THEN IF id = nSign THEN Ret(base, kI, i, 0.0) ELSIF (id = nAbs) OR (id = nSqrt) & (i > 0) THEN Ret(base, kInf, 1, 0.0) ELSIF id = nSqrt THEN Ret(base, kNaN, 0, 0.0) ELSE Ret(base, kInf, i, 0.0) END
      ELSE
        IF k = kI THEN x := FLT(i) END; sp := base;
        IF id = nFloor THEN PushR(FLT(FLOOR(x))) ELSIF id = nCeil THEN IF FLT(FLOOR(x)) = x THEN PushR(x) ELSE PushR(FLT(FLOOR(x) + 1)) END
        ELSIF id = nRound THEN PushR(FLT(FLOOR(x + 0.5))) ELSIF id = nTrunc THEN IF x >= 0.0 THEN PushR(FLT(FLOOR(x))) ELSE PushR(-FLT(FLOOR(-x))) END
        ELSIF id = nAbs THEN PushR(ABS(x)) ELSIF id = nSign THEN IF x > 0.0 THEN PushI(1) ELSIF x < 0.0 THEN PushI(-1) ELSE PushI(0) END
        ELSE IF x < 0.0 THEN Push(kNaN, 0, 0.0) ELSE PushR(Sqrt(x)) END
        END
      END
    ELSIF (id = nMax) OR (id = nMin) THEN
      IF argc = 0 THEN IF id = nMax THEN Ret(base, kInf, -1, 0.0) ELSE Ret(base, kInf, 1, 0.0) END
      ELSE
        ToNum(sk[base + 2], si[base + 2], sr[base + 2], k, i, x); any := k = kNaN;
        FOR j := 1 TO argc - 1 DO
          ToNum(sk[base + 2 + j], si[base + 2 + j], sr[base + 2 + j], k2, i2, y);
          IF k2 = kNaN THEN any := TRUE
          ELSIF (id = nMax) & (NumR(k2, i2, y) > NumR(k, i, x)) OR (id = nMin) & (NumR(k2, i2, y) < NumR(k, i, x)) THEN k := k2; i := i2; x := y
          END
        END;
        IF any THEN Ret(base, kNaN, 0, 0.0) ELSE Ret(base, k, i, x) END
      END
    ELSIF id = nPow THEN
      ArgNum(base, argc, 0, k, i, x); ArgNum(base, argc, 1, k2, i2, y); sp := base; Push(k, i, x); Push(k2, i2, y); Arith(opPow)
    ELSIF id = nRandom THEN
      p := seed DIV 127773; q := seed MOD 127773; seed := 16807 * q - 2836 * p; IF seed <= 0 THEN seed := seed + 2147483647 END;
      Ret(base, kR, 0, FLT(seed) / 2147483647.0)
    ELSIF (id = nParseInt) OR (id = nParseFloat) THEN
      s := ArgStr(base, argc, 0); n := SLen(s); p := 0; WHILE (p < n) & IsSpace(SCh(s, p)) DO INC(p) END;
      neg := FALSE; IF (p < n) & ((SCh(s, p) = "-") OR (SCh(s, p) = "+")) THEN neg := SCh(s, p) = "-"; INC(p) END;
      IF id = nParseInt THEN
        rad := ArgInt(base, argc, 1, 0);
        IF ((rad = 0) OR (rad = 16)) & (p + 1 < n) & (SCh(s, p) = "0") & ((SCh(s, p + 1) = "x") OR (SCh(s, p + 1) = "X")) THEN rad := 16; p := p + 2 END;
        IF rad = 0 THEN rad := 10 END;
        x := 0.0; any := FALSE;
        j := 0;
        WHILE (p < n) & (j >= 0) DO
          j := HexV(SCh(s, p));
          IF (j < 0) & (SCh(s, p) >= "g") & (SCh(s, p) <= "z") THEN j := ORD(SCh(s, p)) - ORD("a") + 10 END;
          IF (j >= 0) & (j < rad) THEN x := x * FLT(rad) + FLT(j); any := TRUE; INC(p) ELSE j := -1 END
        END;
        IF ~any THEN Ret(base, kNaN, 0, 0.0) ELSE IF neg THEN x := -x END; sp := base; PushR(x) END
      ELSE
        q := p; WHILE (q < n) & (IsDigit(SCh(s, q)) OR (SCh(s, q) = ".")) DO INC(q) END;
        IF (q < n) & ((SCh(s, q) = "e") OR (SCh(s, q) = "E")) THEN
          INC(q); IF (q < n) & ((SCh(s, q) = "-") OR (SCh(s, q) = "+")) THEN INC(q) END; WHILE (q < n) & IsDigit(SCh(s, q)) DO INC(q) END
        END;
        n := 0; IF neg THEN AddCh(tb, n, "-") END; AddS(tb, n, s, p, q);
        IF (q - p >= 8) & (SCh(s, p) = "I") THEN Ret(base, kInf, 1, 0.0)
        ELSE r := AtomStr(AtomOf(tb, 0, n)); ParseNum(r, k, i, x); Ret(base, k, i, x)
        END
      END
    ELSIF id = nIsNaN THEN ArgNum(base, argc, 0, k, i, x); sp := base; PushB(k = kNaN)
    ELSIF id = nIsInteger THEN
      IF argc > 0 THEN k := sk[base + 2]; x := sr[base + 2] ELSE k := kU; x := 0.0 END; sp := base; PushB((k = kI) OR (k = kR) & (FLT(FLOOR(x)) = x))
    ELSIF id = nString THEN IF argc = 0 THEN Ret(base, kS, AtomStr(0), 0.0) ELSE s := ToStr(base + 2); Ret(base, kS, s, 0.0) END
    ELSIF id = nNumber THEN IF argc = 0 THEN Ret(base, kI, 0, 0.0) ELSE ArgNum(base, argc, 0, k, i, x); Ret(base, k, i, x) END
    ELSIF id = nBoolean THEN IF argc = 0 THEN Ret(base, kB, 0, 0.0) ELSE sp := base; PushB(Truthy(sk[base + 2], si[base + 2], sr[base + 2])) END
    ELSIF id = nIsArray THEN sp := base; PushB((argc > 0) & (sk[base + 2] = kO) & (oK[si[base + 2]] = oArr))
    ELSIF (id = nKeys) OR (id = nValues) OR (id = nEntries) THEN
      r := NewArr(); PushO(r);
      IF (argc > 0) & (sk[base + 2] = kO) THEN
        o := si[base + 2];
        IF oK[o] = oArr THEN
          FOR j := 0 TO oLen[o] - 1 DO
            p := ArrGet(o, j);
            IF p >= 0 THEN
              IF id = nKeys THEN ArrPush(r, kS, AtomStr(AtomInt(j)), 0.0)
              ELSIF id = nValues THEN ArrPush(r, pK[p], pI[p], pR[p])
              ELSE q := NewArr(); ArrPush(r, kO, q, 0.0); ArrPush(q, kS, AtomStr(AtomInt(j)), 0.0); ArrPush(q, pK[p], pI[p], pR[p])
              END
            END
          END
        ELSE
          p := oFirst[o];
          WHILE p >= 0 DO
            IF pKey[p] >= 0 THEN
              IF id = nKeys THEN ArrPush(r, kS, AtomStr(pKey[p]), 0.0)
              ELSIF id = nValues THEN ArrPush(r, pK[p], pI[p], pR[p])
              ELSE q := NewArr(); ArrPush(r, kO, q, 0.0); ArrPush(q, kS, AtomStr(pKey[p]), 0.0); ArrPush(q, pK[p], pI[p], pR[p])
              END
            END;
            p := pNext[p]
          END
        END
      END;
      Ret(base, kO, r, 0.0)
    ELSIF id = nAssign THEN
      IF (argc > 0) & (sk[base + 2] = kO) THEN
        o := si[base + 2];
        FOR j := 1 TO argc - 1 DO
          IF sk[base + 2 + j] = kO THEN p := oFirst[si[base + 2 + j]]; WHILE p >= 0 DO SetOwn(o, pKey[p], pK[p], pI[p], pR[p]); p := pNext[p] END END
        END;
        Ret(base, kO, o, 0.0)
      ELSE Ret(base, kU, 0, 0.0)
      END
    ELSIF id = nStringify THEN
      IF (argc = 0) OR (sk[base + 2] = kU) THEN Ret(base, kU, 0, 0.0)
      ELSE j := ArgInt(base, argc, 2, 0); n := 0; Json(tb, n, sk[base + 2], si[base + 2], sr[base + 2], j, 0); s := NewStr(tb, n); Ret(base, kS, s, 0.0)
      END
    ELSIF (id = nError) OR (id >= 30) & (id <= 33) THEN
      IF sk[base + 1] = kO THEN o := si[base + 1] ELSE o := NewObj(oErr, errorProto) END; sk[base] := kO; si[base] := o;   (* super(message) in a class: on this *)
      IF (argc > 0) & (sk[base + 2] # kU) THEN s := ToStr(base + 2); SetOwn(o, aMessage, kS, s, 0.0) END;
      IF id = 30 THEN SetOwn(o, aName, kS, AtomStr(Atom("TypeError")), 0.0) ELSIF id = 31 THEN SetOwn(o, aName, kS, AtomStr(Atom("RangeError")), 0.0)
      ELSIF id = 32 THEN SetOwn(o, aName, kS, AtomStr(Atom("SyntaxError")), 0.0) ELSIF id = 33 THEN SetOwn(o, aName, kS, AtomStr(Atom("ReferenceError")), 0.0)
      END;
      sp := base + 1
    ELSIF id = nFromCharCode THEN
      n := 0; FOR j := 0 TO argc - 1 DO k := ArgInt(base, argc, j, 0); Utf8(tb, n, k) END; s := NewStr(tb, n); Ret(base, kS, s, 0.0)
    ELSIF id = nArray THEN
      r := NewArr(); sk[base] := kO; si[base] := r;
      IF (argc = 1) & (sk[base + 2] = kI) THEN oLen[r] := si[base + 2]
      ELSE FOR j := 0 TO argc - 1 DO ArrPush(r, sk[base + 2 + j], si[base + 2 + j], sr[base + 2 + j]) END
      END;
      sp := base + 1
    ELSIF id = nObject THEN
      IF (argc > 0) & (sk[base + 2] = kO) THEN Ret(base, kO, si[base + 2], 0.0) ELSE o := NewObj(oPlain, objectProto); Ret(base, kO, o, 0.0) END
    ELSE c := "?"; ThrowErr("TypeError", "a function not known", "", ""); Ret(base, kU, 0, 0.0)
    END
  END NativeObj;

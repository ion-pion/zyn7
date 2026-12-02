
  (* ---------- numbers ---------- *)

  PROCEDURE Pow10(e: INTEGER): REAL;
    VAR r: REAL;
  BEGIN r := 1.0; WHILE e > 0 DO r := r * 10.0; DEC(e) END; WHILE e < 0 DO r := r / 10.0; INC(e) END
    RETURN r
  END Pow10;

  PROCEDURE AddCh(VAR b: ARRAY OF CHAR; VAR n: INTEGER; c: CHAR);
  BEGIN IF n < LEN(b) - 1 THEN b[n] := c; INC(n) END
  END AddCh;

  PROCEDURE AddStr(VAR b: ARRAY OF CHAR; VAR n: INTEGER; s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) DO AddCh(b, n, s[i]); INC(i) END
  END AddStr;

  PROCEDURE AddS(VAR b: ARRAY OF CHAR; VAR n: INTEGER; s, from, to: INTEGER);   (* s[from .. to); to < 0: to the end *)
    VAR k: INTEGER; c: CHAR;
  BEGIN
    IF to < 0 THEN to := SLen(s) END;
    FOR k := from TO to - 1 DO c := SCh(s, k); AddCh(b, n, c) END
  END AddS;

  PROCEDURE AddInt(VAR b: ARRAY OF CHAR; VAR n: INTEGER; v: INTEGER);
    VAR t: ARRAY 12 OF CHAR; k: INTEGER;
  BEGIN
    IF v < 0 THEN AddCh(b, n, "-");
      IF v = -2147483647 - 1 THEN AddStr(b, n, "2147483648"); v := 0; k := -1 ELSE v := -v END
    END;
    k := 0; REPEAT t[k] := CHR(ORD("0") + v MOD 10); v := v DIV 10; INC(k) UNTIL v = 0;
    WHILE k > 0 DO DEC(k); AddCh(b, n, t[k]) END
  END AddInt;

  PROCEDURE RFloor(x: REAL): REAL;   (* floor, also for numbers beyond INTEGER *)
    VAR r: REAL;
  BEGIN
    IF (x >= 16777216.0) OR (x <= -16777216.0) THEN r := x ELSE r := FLT(FLOOR(x)) END
    RETURN r
  END RFloor;

  PROCEDURE AddReal(VAR b: ARRAY OF CHAR; VAR n: INTEGER; r: REAL; frac: INTEGER);   (* frac >= 0: toFixed(frac) *)
    VAR x: REAL; e, k, nd, i, carry: INTEGER; d: ARRAY 24 OF INTEGER;
  BEGIN
    IF r < 0.0 THEN AddCh(b, n, "-"); r := -r END;
    IF frac >= 0 THEN   (* fixed: whole part, then frac digits, rounded *)
      x := r + 0.5 * Pow10(-frac); e := FLOOR(x);
      IF x >= 2147483000.0 THEN AddReal(b, n, r, -1)
      ELSE
        AddInt(b, n, e); x := x - FLT(e);
        IF frac > 0 THEN AddCh(b, n, "."); FOR i := 1 TO frac DO x := x * 10.0; k := FLOOR(x); IF k > 9 THEN k := 9 END; AddCh(b, n, CHR(ORD("0") + k)); x := x - FLT(k) END END
      END
    ELSIF r = 0.0 THEN AddCh(b, n, "0")
    ELSIF (r < 1.0E21) & (r >= 16777216.0) THEN   (* a whole number: m * 2^e, exactly, in decimal *)
      x := r; e := 0; WHILE x >= 16777216.0 DO x := x / 2.0; INC(e) END;
      k := FLOOR(x); nd := 0; REPEAT d[nd] := k MOD 10; k := k DIV 10; INC(nd) UNTIL k = 0;
      WHILE e > 0 DO
        carry := 0; FOR i := 0 TO nd - 1 DO k := d[i] * 2 + carry; d[i] := k MOD 10; carry := k DIV 10 END;
        IF carry > 0 THEN d[nd] := carry; INC(nd) END; DEC(e)
      END;
      WHILE nd > 0 DO DEC(nd); AddCh(b, n, CHR(ORD("0") + d[nd])) END
    ELSE
      x := r; e := 0;
      WHILE x >= 10.0 DO x := x / 10.0; INC(e) END;
      WHILE x < 1.0 DO x := x * 10.0; DEC(e) END;
      FOR i := 0 TO 8 DO k := FLOOR(x); IF k > 9 THEN k := 9 END; d[i] := k; x := (x - FLT(k)) * 10.0 END;
      nd := 7;   (* REAL has about 7 digits *)
      IF d[nd] >= 5 THEN
        i := nd - 1; carry := 1;
        WHILE (carry = 1) & (i >= 0) DO d[i] := d[i] + 1; IF d[i] = 10 THEN d[i] := 0; DEC(i) ELSE carry := 0 END END;
        IF carry = 1 THEN FOR i := nd - 1 TO 1 BY -1 DO d[i] := d[i - 1] END; d[0] := 1; INC(e) END
      END;
      WHILE (nd > 1) & (d[nd - 1] = 0) DO DEC(nd) END;
      IF (e >= 21) OR (e <= -7) THEN
        AddCh(b, n, CHR(ORD("0") + d[0]));
        IF nd > 1 THEN AddCh(b, n, "."); FOR i := 1 TO nd - 1 DO AddCh(b, n, CHR(ORD("0") + d[i])) END END;
        AddCh(b, n, "e"); IF e > 0 THEN AddCh(b, n, "+") END; AddInt(b, n, e)
      ELSIF e >= 0 THEN
        FOR i := 0 TO e DO IF i < nd THEN AddCh(b, n, CHR(ORD("0") + d[i])) ELSE AddCh(b, n, "0") END END;
        IF nd > e + 1 THEN AddCh(b, n, "."); FOR i := e + 1 TO nd - 1 DO AddCh(b, n, CHR(ORD("0") + d[i])) END END
      ELSE
        AddStr(b, n, "0."); FOR i := 1 TO -e - 1 DO AddCh(b, n, "0") END;
        FOR i := 0 TO nd - 1 DO AddCh(b, n, CHR(ORD("0") + d[i])) END
      END
    END
  END AddReal;

  PROCEDURE ParseNum(s: INTEGER; VAR k, i: INTEGER; VAR r: REAL);   (* Number(string) *)
    VAR p, n, e, es, dg, iv: INTEGER; c: CHAR; neg, ok, any, frac, big, expo: BOOLEAN; x, scale: REAL;
  BEGIN
    n := SLen(s); p := 0; WHILE (p < n) & IsSpace(SCh(s, p)) DO INC(p) END;
    WHILE (n > p) & IsSpace(SCh(s, n - 1)) DO DEC(n) END;
    k := kI; i := 0; r := 0.0;
    IF p < n THEN
      neg := FALSE; ok := TRUE; any := FALSE; frac := FALSE; big := FALSE; expo := FALSE; iv := 0;
      c := SCh(s, p); IF (c = "-") OR (c = "+") THEN neg := c = "-"; INC(p) END;
      IF (p + 1 < n) & (SCh(s, p) = "0") & ((SCh(s, p + 1) = "x") OR (SCh(s, p + 1) = "X")) THEN
        p := p + 2; x := 0.0;
        WHILE ok & (p < n) DO
          c := SCh(s, p);
          IF IsDigit(c) THEN dg := ORD(c) - ORD("0") ELSIF (c >= "a") & (c <= "f") THEN dg := ORD(c) - ORD("a") + 10
          ELSIF (c >= "A") & (c <= "F") THEN dg := ORD(c) - ORD("A") + 10 ELSE dg := -1; ok := FALSE
          END;
          IF ok THEN x := x * 16.0 + FLT(dg); any := TRUE END; INC(p)
        END
      ELSIF (n - p = 8) & (SCh(s, p) = "I") THEN x := 0.0; any := TRUE; k := kInf; IF neg THEN i := -1 ELSE i := 1 END
      ELSE
        x := 0.0; scale := 1.0; iv := 0; big := FALSE;
        WHILE (p < n) & (IsDigit(SCh(s, p)) OR (SCh(s, p) = ".") & ~frac) DO
          c := SCh(s, p); dg := ORD(c) - ORD("0");
          IF c = "." THEN frac := TRUE; IF ~big THEN x := FLT(iv) END
          ELSE
            any := TRUE;
            IF frac THEN scale := scale / 10.0; x := x + scale * FLT(dg)
            ELSIF ~big & ((iv < 214748364) OR (iv = 214748364) & (dg <= 7)) THEN iv := iv * 10 + dg
            ELSE IF ~big THEN big := TRUE; x := FLT(iv) END; x := x * 10.0 + FLT(dg)
            END
          END;
          INC(p)
        END;
        IF ~frac & ~big THEN x := FLT(iv) END;
        IF any & (p < n) & ((SCh(s, p) = "e") OR (SCh(s, p) = "E")) THEN
          INC(p); es := 1; e := 0; expo := TRUE;
          IF (p < n) & ((SCh(s, p) = "-") OR (SCh(s, p) = "+")) THEN IF SCh(s, p) = "-" THEN es := -1 END; INC(p) END;
          IF (p < n) & IsDigit(SCh(s, p)) THEN WHILE (p < n) & IsDigit(SCh(s, p)) DO e := e * 10 + ORD(SCh(s, p)) - ORD("0"); INC(p) END ELSE ok := FALSE END;
          x := x * Pow10(es * e)
        END;
        IF p < n THEN ok := FALSE END
      END;
      IF ~ok OR ~any THEN k := kNaN
      ELSIF k # kInf THEN
        IF ~frac & ~big & ~expo THEN k := kI; IF neg THEN i := -iv ELSE i := iv END
        ELSE
          IF neg THEN x := -x END;
          IF (x < 2147483000.0) & (x > -2147483000.0) & (FLT(FLOOR(x)) = x) THEN k := kI; i := FLOOR(x) ELSE k := kR; r := x END
        END
      END
    END
  END ParseNum;

  PROCEDURE ArrIndex(s: INTEGER): INTEGER;   (* "12" -> 12; else -1 *)
    VAR n, k, v: INTEGER; ok: BOOLEAN;
  BEGIN
    n := SLen(s); ok := (n > 0) & (n < 10); v := 0; k := 0;
    IF ok & (n > 1) & (SCh(s, 0) = "0") THEN ok := FALSE END;
    WHILE ok & (k < n) DO IF IsDigit(SCh(s, k)) THEN v := v * 10 + ORD(SCh(s, k)) - ORD("0") ELSE ok := FALSE END; INC(k) END;
    IF ~ok THEN v := -1 END
    RETURN v
  END ArrIndex;

  (* ---------- values as text ---------- *)

  PROCEDURE IsIdent(a: INTEGER): BOOLEAN;   (* an atom that can be written without quotes *)
    VAR k, n: INTEGER; ok: BOOLEAN; c: CHAR;
  BEGIN
    n := atLen[a]; ok := n > 0; k := 0;
    WHILE ok & (k < n) DO c := atC[atOff[a] + k]; ok := IsAlpha(c) OR (k > 0) & IsDigit(c); INC(k) END
    RETURN ok
  END IsIdent;

  PROCEDURE AddKey(VAR b: ARRAY OF CHAR; VAR n: INTEGER; key: INTEGER; quote: BOOLEAN);
    VAR k: INTEGER;
  BEGIN
    IF key < 0 THEN AddInt(b, n, -key - 1)
    ELSE
      IF quote THEN AddCh(b, n, "'") END;
      FOR k := 0 TO atLen[key] - 1 DO AddCh(b, n, atC[atOff[key] + k]) END;
      IF quote THEN AddCh(b, n, "'") END
    END
  END AddKey;

  PROCEDURE FunName(o: INTEGER; VAR b: ARRAY OF CHAR; VAR n: INTEGER);
    VAR nd: INTEGER;
  BEGIN
    nd := oNode[o];
    IF (nd >= 0) & (nI[nd] >= 0) THEN AddKey(b, n, nI[nd], FALSE) END
  END FunName;

  PROCEDURE AddVal(VAR b: ARRAY OF CHAR; VAR n: INTEGER; k, i: INTEGER; r: REAL; inspect, nested: BOOLEAN; depth: INTEGER);
    VAR p, q, m, cnt, jj, ee: INTEGER; first: BOOLEAN;
  BEGIN
    IF k = kU THEN AddStr(b, n, "undefined")
    ELSIF k = kNull THEN AddStr(b, n, "null")
    ELSIF k = kB THEN IF i # 0 THEN AddStr(b, n, "true") ELSE AddStr(b, n, "false") END
    ELSIF k = kI THEN AddInt(b, n, i)
    ELSIF k = kR THEN AddReal(b, n, r, -1)
    ELSIF k = kNaN THEN AddStr(b, n, "NaN")
    ELSIF k = kInf THEN IF i < 0 THEN AddCh(b, n, "-") END; AddStr(b, n, "Infinity")
    ELSIF k = kS THEN
      IF inspect & nested THEN AddCh(b, n, "'") END;
      AddS(b, n, i, 0, -1);
      IF inspect & nested THEN AddCh(b, n, "'") END
    ELSIF k = kF THEN IF inspect THEN AddStr(b, n, "[Function (native)]") ELSE AddStr(b, n, "function () { [native code] }") END
    ELSIF (k = kO) & (oK[i] = oFun) THEN
      IF inspect THEN
        q := oNode[i];
        IF (q >= 0) & (nI[q] >= 0) THEN AddStr(b, n, "[Function: "); FunName(i, b, n); AddCh(b, n, "]") ELSE AddStr(b, n, "[Function (anonymous)]") END
      ELSE AddStr(b, n, "function")
      END
    ELSIF (k = kO) & (oK[i] = oErr) THEN
      p := Find(i, aName); IF p >= 0 THEN AddVal(b, n, pK[p], pI[p], pR[p], FALSE, FALSE, depth + 1) ELSE AddStr(b, n, "Error") END;
      p := Find(i, aMessage);
      IF (p >= 0) & ~((pK[p] = kS) & (SLen(pI[p]) = 0)) THEN AddStr(b, n, ": "); AddVal(b, n, pK[p], pI[p], pR[p], FALSE, FALSE, depth + 1) END
    ELSIF (k = kO) & (oK[i] = oElem) THEN   (* an element of the page: <tag> *)
      p := FindOwn(i, Atom("#tag"));
      IF inspect THEN AddCh(b, n, "<"); IF (p >= 0) & (pK[p] = kS) THEN AddS(b, n, pI[p], 0, -1) END; AddCh(b, n, ">")
      ELSE AddStr(b, n, "[object HTMLElement]")
      END
    ELSIF (k = kO) & (oK[i] = oArr) THEN
      IF depth > 8 THEN AddStr(b, n, "[Array]")
      ELSIF inspect THEN
        IF oLen[i] = 0 THEN AddStr(b, n, "[]")
        ELSE
          AddStr(b, n, "[ ");
          FOR m := 0 TO oLen[i] - 1 DO
            IF m > 0 THEN AddStr(b, n, ", ") END;
            p := ArrGet(i, m); IF p >= 0 THEN AddVal(b, n, pK[p], pI[p], pR[p], TRUE, TRUE, depth + 1) ELSE AddStr(b, n, "<1 empty item>") END
          END;
          AddStr(b, n, " ]")
        END
      ELSE
        FOR m := 0 TO oLen[i] - 1 DO
          IF m > 0 THEN AddCh(b, n, ",") END;
          p := ArrGet(i, m); IF (p >= 0) & (pK[p] # kU) & (pK[p] # kNull) THEN AddVal(b, n, pK[p], pI[p], pR[p], FALSE, FALSE, depth + 1) END
        END
      END
    ELSIF (k = kO) & (FindOwn(i, aRx) >= 0) THEN   (* a RegExp: /source/flags *)
      AddCh(b, n, "/"); p := FindOwn(i, Atom("source")); IF p >= 0 THEN AddS(b, n, pI[p], 0, -1) END; AddCh(b, n, "/");
      p := FindOwn(i, Atom("flags")); IF p >= 0 THEN AddS(b, n, pI[p], 0, -1) END
    ELSIF (k = kO) & (FindOwn(i, aPState) >= 0) & inspect THEN AddStr(b, n, "Promise { ... }")
    ELSIF (k = kO) & (FindOwn(i, aItems) >= 0) & (depth <= 8) THEN   (* Map(2) { 'a' => 1, 'b' => 2 }, Set(2) { 1, 2 } *)
      p := FindOwn(i, aItems); q := pI[p];
      IF oProto[i] = mapProto THEN AddStr(b, n, "Map(") ELSE AddStr(b, n, "Set(") END;
      AddInt(b, n, oLen[q]); AddStr(b, n, ") {");
      FOR jj := 0 TO oLen[q] - 1 DO
        IF jj > 0 THEN AddCh(b, n, ",") END; AddCh(b, n, " ");
        p := ArrGet(q, jj);
        IF (p >= 0) & (oProto[i] = mapProto) & (pK[p] = kO) THEN
          ee := pI[p]; p := ArrGet(ee, 0); AddVal(b, n, pK[p], pI[p], pR[p], TRUE, TRUE, depth + 1); AddStr(b, n, " => ");
          p := ArrGet(ee, 1); AddVal(b, n, pK[p], pI[p], pR[p], TRUE, TRUE, depth + 1)
        ELSIF p >= 0 THEN AddVal(b, n, pK[p], pI[p], pR[p], TRUE, TRUE, depth + 1)
        END
      END;
      IF oLen[q] > 0 THEN AddStr(b, n, " }") ELSE AddCh(b, n, "}") END
    ELSIF k = kO THEN
      IF ~inspect THEN AddStr(b, n, "[object Object]")
      ELSIF depth > 4 THEN AddStr(b, n, "[Object]")
      ELSE
        p := oFirst[i]; cnt := 0; first := TRUE;
        q := p; WHILE q >= 0 DO INC(cnt); q := pNext[q] END;
        IF cnt = 0 THEN AddStr(b, n, "{}")
        ELSE
          AddStr(b, n, "{ ");
          WHILE p >= 0 DO
            IF ~first THEN AddStr(b, n, ", ") END; first := FALSE;
            AddKey(b, n, pKey[p], (pKey[p] >= 0) & ~IsIdent(pKey[p])); AddStr(b, n, ": ");
            AddVal(b, n, pK[p], pI[p], pR[p], TRUE, TRUE, depth + 1);
            p := pNext[p]
          END;
          AddStr(b, n, " }")
        END
      END
    END
  END AddVal;

  PROCEDURE ToStr(at: INTEGER): INTEGER;   (* the value at stack place at, as a string (it stays there) *)
    VAR s, n: INTEGER;
  BEGIN
    IF sk[at] = kS THEN s := si[at]
    ELSE n := 0; AddVal(tb, n, sk[at], si[at], sr[at], FALSE, FALSE, 0); s := NewStr(tb, n)
    END
    RETURN s
  END ToStr;

  PROCEDURE Truthy(k, i: INTEGER; r: REAL): BOOLEAN;
    VAR t: BOOLEAN;
  BEGIN
    IF (k = kU) OR (k = kNull) OR (k = kNaN) THEN t := FALSE
    ELSIF (k = kB) OR (k = kI) THEN t := i # 0
    ELSIF k = kR THEN t := r # 0.0
    ELSIF k = kS THEN t := SLen(i) > 0
    ELSE t := TRUE
    END
    RETURN t
  END Truthy;

  PROCEDURE ToNum(k, i: INTEGER; r: REAL; VAR nk, ni: INTEGER; VAR nr: REAL);
    VAR p: INTEGER;
  BEGIN
    nk := kI; ni := 0; nr := 0.0;
    IF (k = kI) OR (k = kB) THEN ni := i
    ELSIF k = kR THEN nk := kR; nr := r
    ELSIF k = kNull THEN
    ELSIF k = kInf THEN nk := kInf; ni := i
    ELSIF k = kS THEN ParseNum(i, nk, ni, nr)
    ELSIF (k = kO) & (oK[i] = oArr) & (oLen[i] <= 1) THEN
      IF oLen[i] = 1 THEN p := ArrGet(i, 0); IF (p >= 0) & (pK[p] # kO) THEN ToNum(pK[p], pI[p], pR[p], nk, ni, nr) ELSE nk := kNaN END END
    ELSE nk := kNaN
    END
  END ToNum;

  PROCEDURE NumR(k, i: INTEGER; r: REAL): REAL;   (* a number as REAL *)
    VAR x: REAL;
  BEGIN
    IF k = kI THEN x := FLT(i) ELSIF k = kR THEN x := r ELSIF k = kInf THEN x := FLT(i) * 3.4E38 ELSE x := 0.0 END
    RETURN x
  END NumR;

  PROCEDURE ToInt32(k, i: INTEGER; r: REAL): INTEGER;   (* for the bit operators *)
    VAR nk, ni: INTEGER; nr: REAL; v: INTEGER;
  BEGIN
    ToNum(k, i, r, nk, ni, nr);
    IF nk = kI THEN v := ni ELSIF (nk = kR) & (nr < 2147483000.0) & (nr > -2147483000.0) THEN
      IF nr >= 0.0 THEN v := FLOOR(nr) ELSE v := -FLOOR(-nr) END
    ELSE v := 0
    END
    RETURN v
  END ToInt32;

  PROCEDURE TypeAtom(k, i: INTEGER): INTEGER;   (* typeof, as an atom *)
    VAR a: INTEGER;
  BEGIN
    IF k = kU THEN a := Atom("undefined") ELSIF k = kNull THEN a := Atom("object") ELSIF k = kB THEN a := Atom("boolean")
    ELSIF (k = kI) OR (k = kR) OR (k = kNaN) OR (k = kInf) THEN a := Atom("number") ELSIF k = kS THEN a := Atom("string")
    ELSIF (k = kF) OR (k = kO) & (oK[i] = oFun) THEN a := Atom("function") ELSE a := Atom("object")
    END
    RETURN a
  END TypeAtom;

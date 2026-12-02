
  (* ---------- little things ZyN7 v3 needs everywhere ---------- *)

  PROCEDURE B2I0(b: BOOLEAN): INTEGER;
    VAR i: INTEGER;
  BEGIN IF b THEN i := 1 ELSE i := 0 END
    RETURN i
  END B2I0;

  PROCEDURE Iterable(at: INTEGER);   (* a Map or a Set at the stack place at: its items (an array) instead *)
    VAR p: INTEGER;
  BEGIN
    IF sk[at] = kO THEN p := FindOwn(si[at], aItems); IF (p >= 0) & (pK[p] = kO) THEN si[at] := pI[p] END END
  END Iterable;

  PROCEDURE ObjOf0(o, key: INTEGER): INTEGER;   (* the object in o's own property key; -1 *)
    VAR p, r: INTEGER;
  BEGIN r := -1; IF o >= 0 THEN p := FindOwn(o, key); IF (p >= 0) & (pK[p] = kO) THEN r := pI[p] END END
    RETURN r
  END ObjOf0;

  PROCEDURE IntOf0(o, key: INTEGER): INTEGER;
    VAR p, v: INTEGER;
  BEGIN p := FindOwn(o, key); v := 0; IF (p >= 0) & (pK[p] = kI) THEN v := pI[p] END
    RETURN v
  END IntOf0;

  PROCEDURE ArrRemove*(a, k, i: INTEGER): BOOLEAN;   (* the element (k, i) out of the array a; those after it move down *)
    VAR p, q, nx: INTEGER; found: BOOLEAN;
  BEGIN
    p := oFirst[a]; q := -1; found := FALSE;
    WHILE p >= 0 DO
      nx := pNext[p];
      IF found THEN pKey[p] := pKey[p] + 1; q := p
      ELSIF (pK[p] = k) & (pI[p] = i) THEN
        found := TRUE;
        IF q >= 0 THEN pNext[q] := nx ELSE oFirst[a] := nx END;
        IF oLast[a] = p THEN oLast[a] := q END;
        pNext[p] := pFreeL; pFreeL := p
      ELSE q := p
      END;
      p := nx
    END;
    IF found THEN DEC(oLen[a]) END
    RETURN found
  END ArrRemove;

  PROCEDURE ArrInsert*(a, bk, bi, k, i: INTEGER): BOOLEAN;   (* (k, i) into the array a before the element (bk, bi); FALSE: no such element *)
    VAR p, q, nw: INTEGER; found: BOOLEAN;
  BEGIN
    p := oFirst[a]; q := -1; WHILE (p >= 0) & ~((pK[p] = bk) & (pI[p] = bi)) DO q := p; p := pNext[p] END;
    found := p >= 0;
    IF found THEN
      nw := NewProp(); pKey[nw] := pKey[p]; pK[nw] := k; pI[nw] := i; pR[nw] := 0.0;
      pNext[nw] := p; IF q >= 0 THEN pNext[q] := nw ELSE oFirst[a] := nw END;
      WHILE p >= 0 DO pKey[p] := pKey[p] - 1; p := pNext[p] END;
      INC(oLen[a])
    END
    RETURN found
  END ArrInsert;


  (* ---------- regular expressions (ZyN7 v3): /pattern/flags, a backtracking matcher on a tree of nodes ---------- *)

  PROCEDURE RxNode(k: INTEGER): INTEGER;
    VAR x: INTEGER;
  BEGIN
    IF rxN >= RN - 1 THEN rxBad := TRUE; x := RN - 1
    ELSE x := rxN; INC(rxN)
    END;
    rxK[x] := k; rxA[x] := 0; rxB[x] := 0; rxNext[x] := -1; rxSub[x] := -1; rxAlt[x] := -1; rxMin[x] := 0; rxMax[x] := 0; rxLazy[x] := FALSE
    RETURN x
  END RxNode;

  PROCEDURE RxCh(): CHAR;   (* the letter of the pattern at rxPos; 0X at the end *)
    VAR c: CHAR;
  BEGIN IF rxPos < rxPn THEN c := SCh(rxP, rxPos) ELSE c := 0X END
    RETURN c
  END RxCh;

  PROCEDURE RxRange(lo, hi: INTEGER);
  BEGIN IF clN < RN THEN clLo[clN] := lo; clHi[clN] := hi; INC(clN) ELSE rxBad := TRUE END
  END RxRange;

  PROCEDURE RxHex(n: INTEGER): INTEGER;   (* n hex digits after the escape letter; -1 if they are not there *)
    VAR v, k, d: INTEGER;
  BEGIN
    v := 0; k := 0;
    WHILE (k < n) & (v >= 0) DO d := HexV(RxCh()); IF d < 0 THEN v := -1 ELSE v := v * 16 + d; INC(rxPos) END; INC(k) END
    RETURN v
  END RxHex;

  PROCEDURE RxEsc(VAR cls: INTEGER): INTEGER;   (* after \: a letter's code; or cls < 0: a set (-1 \d, -2 \w, -3 \s, -4 -5 -6 their opposites) *)
    VAR c: CHAR; v: INTEGER;
  BEGIN
    c := RxCh(); INC(rxPos); cls := 0; v := ORD(c);
    IF c = "d" THEN cls := -1 ELSIF c = "w" THEN cls := -2 ELSIF c = "s" THEN cls := -3
    ELSIF c = "D" THEN cls := -4 ELSIF c = "W" THEN cls := -5 ELSIF c = "S" THEN cls := -6
    ELSIF c = "n" THEN v := 10 ELSIF c = "t" THEN v := 9 ELSIF c = "r" THEN v := 13 ELSIF c = "f" THEN v := 12 ELSIF c = "v" THEN v := 11
    ELSIF c = "0" THEN v := 0
    ELSIF c = "x" THEN v := RxHex(2); IF v < 0 THEN v := ORD("x") END
    ELSIF c = "u" THEN
      IF RxCh() = "{" THEN INC(rxPos); v := 0; WHILE (RxCh() # "}") & (RxCh() # 0X) DO v := v * 16 + HexV(RxCh()); INC(rxPos) END; INC(rxPos)
      ELSE v := RxHex(4); IF v < 0 THEN v := ORD("u") END
      END
    END
    RETURN v
  END RxEsc;

  PROCEDURE RxSet(cls: INTEGER);   (* \d \w \s ... as a class of one set *)
  BEGIN RxRange(cls, cls)
  END RxSet;

  PROCEDURE RxClass(): INTEGER;   (* after [: the class, up to ] *)
    VAR x, lo, hi, cls: INTEGER; c: CHAR;
  BEGIN
    x := RxNode(xClass); rxA[x] := clN;
    IF RxCh() = "^" THEN rxLazy[x] := TRUE; INC(rxPos) END;   (* rxLazy of a class: negated *)
    IF RxCh() = "]" THEN RxRange(93, 93); INC(rxPos) END;
    WHILE (RxCh() # "]") & (RxCh() # 0X) DO
      c := RxCh(); INC(rxPos); cls := 0;
      IF c = "\" THEN lo := RxEsc(cls); IF c = "b" THEN lo := 8 END ELSE lo := ORD(c) END;
      IF cls < 0 THEN RxSet(cls)
      ELSIF (RxCh() = "-") & (rxPos + 1 < rxPn) & (SCh(rxP, rxPos + 1) # "]") THEN
        INC(rxPos); c := RxCh(); INC(rxPos);
        IF c = "\" THEN hi := RxEsc(cls) ELSE hi := ORD(c) END;
        RxRange(lo, hi)
      ELSE RxRange(lo, lo)
      END
    END;
    INC(rxPos); rxB[x] := clN - rxA[x]
    RETURN x
  END RxClass;

  PROCEDURE RxChars(v: INTEGER; VAR h, t: INTEGER);   (* the letter v (UTF-8: its bytes, one node each) *)
    VAR b: ARRAY 8 OF CHAR; n, k, x: INTEGER;
  BEGIN
    n := 0; Utf8(b, n, v); h := -1; t := -1;
    FOR k := 0 TO n - 1 DO x := RxNode(xChar); rxA[x] := ORD(b[k]); IF h < 0 THEN h := x ELSE rxNext[t] := x END; t := x END
  END RxChars;

  PROCEDURE RxAlt(VAR h, t: INTEGER);   (* branches with | : h the first node, t the last (where what follows is tied) *)
    VAR bh, bt, a, last, join, x, cls, v, g, lo, hi, n, ah, at, r, l, k: INTEGER; c: CHAR; more, any: BOOLEAN;
  BEGIN
    join := RxNode(xJoin); h := -1; last := -1; more := TRUE;
    WHILE more & ~rxBad DO
      bh := -1; bt := -1;   (* a sequence *)
      WHILE (RxCh() # "|") & (RxCh() # ")") & (RxCh() # 0X) & ~rxBad DO
        c := RxCh(); INC(rxPos); ah := -1; at := -1;
        IF c = "." THEN ah := RxNode(xAny); at := ah
        ELSIF c = "^" THEN ah := RxNode(xBol); at := ah
        ELSIF c = "$" THEN ah := RxNode(xEol); at := ah
        ELSIF c = "[" THEN ah := RxClass(); at := ah
        ELSIF c = "(" THEN
          k := xGroup; g := -1;
          IF RxCh() = "?" THEN
            INC(rxPos); c := RxCh(); INC(rxPos);
            IF c = ":" THEN g := -1
            ELSIF (c = "=") OR (c = "!") THEN k := xLook
            ELSIF (c = "<") & ((RxCh() = "=") OR (RxCh() = "!")) THEN rxBad := TRUE   (* look behind: not known *)
            ELSIF c = "<" THEN WHILE (RxCh() # ">") & (RxCh() # 0X) DO INC(rxPos) END; INC(rxPos); g := rxG; INC(rxG)
            ELSE rxBad := TRUE
            END
          ELSE g := rxG; INC(rxG)
          END;
          IF k = xLook THEN
            ah := RxNode(xLook); IF c = "!" THEN rxA[ah] := 1 END;
            RxAlt(a, n); x := RxNode(xLookEnd); rxNext[n] := x; rxSub[ah] := a; at := ah
          ELSE
            ah := RxNode(xGroup); rxA[ah] := g;
            RxAlt(a, n); at := RxNode(xGEnd); rxA[at] := g; rxNext[n] := at; rxSub[ah] := a
          END;
          IF RxCh() = ")" THEN INC(rxPos) ELSE rxBad := TRUE END
        ELSIF c = "\" THEN
          IF RxCh() = "b" THEN INC(rxPos); ah := RxNode(xWordB); at := ah
          ELSIF RxCh() = "B" THEN INC(rxPos); ah := RxNode(xNWordB); at := ah
          ELSIF (RxCh() >= "1") & (RxCh() <= "9") THEN ah := RxNode(xBack); rxA[ah] := ORD(RxCh()) - ORD("0"); INC(rxPos); at := ah
          ELSE
            v := RxEsc(cls);
            IF cls < 0 THEN ah := RxNode(xClass); rxA[ah] := clN; RxSet(cls); rxB[ah] := 1; at := ah ELSE RxChars(v, ah, at) END
          END
        ELSE
          v := ORD(c);
          IF v >= 192 THEN   (* a letter of several bytes: one node for each *)
            n := 1; WHILE (rxPos < rxPn) & (ORD(RxCh()) >= 128) & (ORD(RxCh()) < 192) & (n < 4) DO INC(rxPos); INC(n) END;
            FOR k := rxPos - n TO rxPos - 1 DO x := RxNode(xChar); rxA[x] := ORD(SCh(rxP, k)); IF ah < 0 THEN ah := x ELSE rxNext[at] := x END; at := x END
          ELSE ah := RxNode(xChar); rxA[ah] := v; at := ah
          END
        END;
        (* a quantifier after it *)
        c := RxCh(); lo := -1; hi := -1;
        IF c = "*" THEN lo := 0; hi := 1000000000; INC(rxPos)
        ELSIF c = "+" THEN lo := 1; hi := 1000000000; INC(rxPos)
        ELSIF c = "?" THEN lo := 0; hi := 1; INC(rxPos)
        ELSIF (c = "{") & (rxPos + 1 < rxPn) & IsDigit(SCh(rxP, rxPos + 1)) THEN
          INC(rxPos); lo := 0; WHILE IsDigit(RxCh()) DO lo := lo * 10 + ORD(RxCh()) - ORD("0"); INC(rxPos) END; hi := lo;
          IF RxCh() = "," THEN INC(rxPos); IF IsDigit(RxCh()) THEN hi := 0; WHILE IsDigit(RxCh()) DO hi := hi * 10 + ORD(RxCh()) - ORD("0"); INC(rxPos) END ELSE hi := 1000000000 END END;
          IF RxCh() = "}" THEN INC(rxPos) ELSE rxBad := TRUE END
        END;
        IF (lo >= 0) & (ah >= 0) THEN
          r := RxNode(xRep); rxSub[r] := ah; rxMin[r] := lo; rxMax[r] := hi;
          IF RxCh() = "?" THEN rxLazy[r] := TRUE; INC(rxPos) END;
          l := RxNode(xRLoop); rxA[l] := r; rxNext[at] := l; ah := r; at := r
        END;
        IF ah >= 0 THEN IF bh < 0 THEN bh := ah ELSE rxNext[bt] := ah END; bt := at END
      END;
      IF bh < 0 THEN bh := join ELSE rxNext[bt] := join END;
      x := RxNode(xAlt); rxSub[x] := bh; IF last < 0 THEN h := x ELSE rxAlt[last] := x END; last := x;
      IF RxCh() = "|" THEN INC(rxPos) ELSE more := FALSE END
    END;
    IF rxAlt[h] < 0 THEN h := rxSub[h] END;   (* one branch: no choice to make *)
    t := join;
    any := FALSE
  END RxAlt;

  PROCEDURE RxCompile(src, flags: INTEGER): BOOLEAN;   (* the pattern src (a string), flags (g i m s u y) *)
    VAR h, t, k: INTEGER; c: CHAR;
  BEGIN
    IF (src # rxSrcS) OR (flags # rxFlagS) OR ~SameStr(src, rxSrcS) OR ~SameStr(flags, rxFlagS) THEN
      rxN := 0; clN := 0; rxG := 1; rxBad := FALSE; rxP := src; rxPn := SLen(src); rxPos := 0;
      rxIc := FALSE; rxMl := FALSE; rxDot := FALSE;
      FOR k := 0 TO SLen(flags) - 1 DO c := SCh(flags, k); IF c = "i" THEN rxIc := TRUE ELSIF c = "m" THEN rxMl := TRUE ELSIF c = "s" THEN rxDot := TRUE END END;
      RxAlt(h, t); IF rxPos < rxPn THEN rxBad := TRUE END;
      rxRoot := h; rxNext[t] := -1;
      rxSrcS := src; rxFlagS := flags; rxOk := ~rxBad
    END
    RETURN rxOk
  END RxCompile;

  PROCEDURE RxLow(c: INTEGER): INTEGER;
  BEGIN IF (c >= ORD("A")) & (c <= ORD("Z")) THEN c := c + 32 END
    RETURN c
  END RxLow;

  PROCEDURE RxIsW(i: INTEGER): BOOLEAN;   (* a letter of a word at i of the subject *)
    VAR c: CHAR;
  BEGIN
    IF (i < 0) OR (i >= rxLen) THEN c := " " ELSE c := SCh(rxS, i) END
    RETURN (c >= "a") & (c <= "z") OR (c >= "A") & (c <= "Z") OR (c >= "0") & (c <= "9") OR (c = "_")
  END RxIsW;

  PROCEDURE RxInSet(set, c: INTEGER): BOOLEAN;
    VAR r: BOOLEAN;
  BEGIN
    IF (set = -1) OR (set = -4) THEN r := (c >= ORD("0")) & (c <= ORD("9"))
    ELSIF (set = -2) OR (set = -5) THEN r := (c >= ORD("a")) & (c <= ORD("z")) OR (c >= ORD("A")) & (c <= ORD("Z")) OR (c >= ORD("0")) & (c <= ORD("9")) OR (c = ORD("_"))
    ELSE r := (c = 32) OR (c >= 9) & (c <= 13) OR (c = 160)
    END;
    IF set <= -4 THEN r := ~r END
    RETURN r
  END RxInSet;

  PROCEDURE RxOne(n, i: INTEGER): BOOLEAN;   (* node n (a letter, ., a class) matches the letter at i *)
    VAR c, k, lo, hi: INTEGER; r: BOOLEAN;
  BEGIN
    r := FALSE;
    IF i < rxLen THEN
      c := ORD(SCh(rxS, i));
      IF rxK[n] = xChar THEN r := (c = rxA[n]) OR rxIc & (RxLow(c) = RxLow(rxA[n]))
      ELSIF rxK[n] = xAny THEN r := rxDot OR (c # 10) & (c # 13)
      ELSE
        k := rxA[n];
        WHILE ~r & (k < rxA[n] + rxB[n]) DO
          lo := clLo[k]; hi := clHi[k];
          IF lo < 0 THEN r := RxInSet(lo, c)
          ELSE r := (c >= lo) & (c <= hi) OR rxIc & ((RxLow(c) >= RxLow(lo)) & (RxLow(c) <= RxLow(hi)) OR (c + 32 >= lo) & (c + 32 <= hi) & (c >= ORD("A")) & (c <= ORD("Z")) OR (c - 32 >= lo) & (c - 32 <= hi) & (c >= ORD("a")) & (c <= ORD("z")))
          END;
          INC(k)
        END;
        IF rxLazy[n] THEN r := ~r END
      END
    END
    RETURN r
  END RxOne;

  PROCEDURE RxRepTry(r, i: INTEGER): BOOLEAN;   (* forward: Match (through rxM) *)
    VAR ok: BOOLEAN; old: INTEGER;
  BEGIN
    ok := FALSE;
    IF rxLazy[r] THEN
      IF rxCnt[r] >= rxMin[r] THEN ok := rxM(rxNext[r], i) END;
      IF ~ok & (rxCnt[r] < rxMax[r]) & ~((rxCnt[r] >= rxMin[r]) & (i = rxLast[r])) THEN old := rxLast[r]; rxLast[r] := i; ok := rxM(rxSub[r], i); rxLast[r] := old END
    ELSE
      IF (rxCnt[r] < rxMax[r]) & ~((rxCnt[r] >= rxMin[r]) & (i = rxLast[r])) THEN old := rxLast[r]; rxLast[r] := i; ok := rxM(rxSub[r], i); rxLast[r] := old END;
      IF ~ok & (rxCnt[r] >= rxMin[r]) THEN ok := rxM(rxNext[r], i) END
    END
    RETURN ok
  END RxRepTry;

  PROCEDURE RxMatch(n, i: INTEGER): BOOLEAN;   (* the pattern from node n matches the subject from i on *)
    VAR ok: BOOLEAN; k, old, old2, c, m, j: INTEGER;
  BEGIN
    INC(rxSteps); ok := FALSE;
    IF rxSteps > 2000000 THEN ok := FALSE
    ELSIF n < 0 THEN rxEnd := i; ok := TRUE
    ELSE
      k := rxK[n];
      IF (k = xChar) OR (k = xAny) OR (k = xClass) THEN ok := RxOne(n, i) & RxMatch(rxNext[n], i + 1)
      ELSIF k = xJoin THEN ok := RxMatch(rxNext[n], i)
      ELSIF k = xAlt THEN
        WHILE ~ok & (n >= 0) DO ok := RxMatch(rxSub[n], i); n := rxAlt[n] END
      ELSIF k = xBol THEN ok := ((i = 0) OR rxMl & (SCh(rxS, i - 1) = 0AX)) & RxMatch(rxNext[n], i)
      ELSIF k = xEol THEN ok := ((i = rxLen) OR rxMl & (SCh(rxS, i) = 0AX)) & RxMatch(rxNext[n], i)
      ELSIF k = xWordB THEN ok := (RxIsW(i - 1) # RxIsW(i)) & RxMatch(rxNext[n], i)
      ELSIF k = xNWordB THEN ok := (RxIsW(i - 1) = RxIsW(i)) & RxMatch(rxNext[n], i)
      ELSIF k = xGroup THEN
        IF rxA[n] >= 0 THEN old := gTmp[rxA[n]]; gTmp[rxA[n]] := i; ok := RxMatch(rxSub[n], i); IF ~ok THEN gTmp[rxA[n]] := old END
        ELSE ok := RxMatch(rxSub[n], i)
        END
      ELSIF k = xGEnd THEN
        IF rxA[n] >= 0 THEN
          m := rxA[n]; old := cS[m]; old2 := cE[m]; cS[m] := gTmp[m]; cE[m] := i;
          ok := RxMatch(rxNext[n], i); IF ~ok THEN cS[m] := old; cE[m] := old2 END
        ELSE ok := RxMatch(rxNext[n], i)
        END
      ELSIF k = xBack THEN
        m := rxA[n]; ok := TRUE; j := 0;
        IF (m < RG) & (cS[m] >= 0) THEN
          WHILE ok & (j < cE[m] - cS[m]) DO
            IF (i + j >= rxLen) OR (SCh(rxS, cS[m] + j) # SCh(rxS, i + j)) THEN ok := FALSE END; INC(j)
          END
        END;
        ok := ok & RxMatch(rxNext[n], i + j)
      ELSIF k = xLook THEN
        old := rxEnd; ok := RxMatch(rxSub[n], i); rxEnd := old;
        IF rxA[n] = 1 THEN ok := ~ok END;
        ok := ok & RxMatch(rxNext[n], i)
      ELSIF k = xLookEnd THEN ok := TRUE
      ELSIF k = xRep THEN
        m := rxSub[n];
        IF ~rxLazy[n] & ((rxK[m] = xChar) OR (rxK[m] = xAny) OR (rxK[m] = xClass)) & (rxK[rxNext[m]] = xRLoop) THEN   (* quick: one letter again and again *)
          c := 0; WHILE (c < rxMax[n]) & RxOne(m, i + c) DO INC(c) END;
          WHILE ~ok & (c >= rxMin[n]) DO ok := RxMatch(rxNext[n], i + c); DEC(c) END
        ELSE
          old := rxCnt[n]; old2 := rxLast[n]; rxCnt[n] := 0; rxLast[n] := -1;
          ok := RxRepTry(n, i); rxCnt[n] := old; rxLast[n] := old2
        END
      ELSIF k = xRLoop THEN
        m := rxA[n]; old := rxCnt[m]; INC(rxCnt[m]); ok := RxRepTry(m, i); rxCnt[m] := old
      END
    END
    RETURN ok
  END RxMatch;

  PROCEDURE RxExec(s, from: INTEGER): INTEGER;   (* the first match in s from from on: where it starts (cS[0], cE[0]); -1 *)
    VAR i, r, k: INTEGER;
  BEGIN
    rxS := s; rxLen := SLen(s); r := -1; i := from; rxSteps := 0;
    WHILE (r < 0) & (i <= rxLen) & (rxSteps <= 2000000) DO
      FOR k := 0 TO RG - 1 DO cS[k] := -1; cE[k] := -1 END;
      IF RxMatch(rxRoot, i) THEN r := i; cS[0] := i; cE[0] := rxEnd ELSE INC(i) END
    END
    RETURN r
  END RxExec;

  PROCEDURE IsRx(at: INTEGER): BOOLEAN;   (* the value at stack place at is a regular expression *)
  BEGIN RETURN (sk[at] = kO) & (FindOwn(si[at], aRx) >= 0)
  END IsRx;

  PROCEDURE NewRx(src, flags: INTEGER): INTEGER;   (* a RegExp object (on the stack) *)
    VAR o, k: INTEGER; g: BOOLEAN;
  BEGIN
    o := NewObj(oPlain, regexpProto); PushO(o);
    SetOwn(o, aRx, kB, 1, 0.0); SetOwn(o, Atom("source"), kS, src, 0.0); SetOwn(o, Atom("flags"), kS, flags, 0.0);
    g := FALSE; FOR k := 0 TO SLen(flags) - 1 DO IF SCh(flags, k) = "g" THEN g := TRUE END END;
    SetOwn(o, Atom("global"), kB, B2I0(g), 0.0); SetOwn(o, aLastIndex, kI, 0, 0.0)
    RETURN o
  END NewRx;

  PROCEDURE RxLiteral(a: INTEGER);   (* the atom "/src/flags" of the source: a RegExp, pushed *)
    VAR s, k, n, src, fl, o: INTEGER;
  BEGIN
    s := AtomStr(a); n := SLen(s); k := n - 1; WHILE (k > 0) & (SCh(s, k) # "/") DO DEC(k) END;
    n := 0; AddS(tb, n, s, 1, k); src := NewStr(tb, n); PushS(src);
    n := 0; AddS(tb, n, s, k + 1, -1); fl := NewStr(tb, n); PushS(fl);
    o := NewRx(src, fl); Collapse(2)
  END RxLiteral;

  PROCEDURE RxOf(o: INTEGER; VAR src, flags: INTEGER; VAR g: BOOLEAN);
    VAR p: INTEGER;
  BEGIN
    p := FindOwn(o, Atom("source")); src := pI[p]; p := FindOwn(o, Atom("flags")); flags := pI[p];
    p := FindOwn(o, Atom("global")); g := (p >= 0) & (pI[p] # 0)
  END RxOf;

  PROCEDURE MatchArr(s: INTEGER): INTEGER;   (* the last match as an array [whole, groups ...], with index and input; on the stack *)
    VAR r, k, x: INTEGER;
  BEGIN
    r := NewArr(); PushO(r);
    FOR k := 0 TO rxG - 1 DO
      IF (k < RG) & (cS[k] >= 0) THEN x := Sub(s, cS[k], cE[k]); ArrPush(r, kS, x, 0.0) ELSE ArrPush(r, kU, 0, 0.0) END
    END;
    SetOwn(r, Atom("index"), kI, cS[0], 0.0); SetOwn(r, Atom("input"), kS, s, 0.0)
    RETURN r
  END MatchArr;

  PROCEDURE RxError(base: INTEGER);
  BEGIN ThrowErr("SyntaxError", "a regular expression she does not know (look behind, or a mistake)", "", ""); Ret(base, kU, 0, 0.0)
  END RxError;

  PROCEDURE RxMethod(id, base, argc: INTEGER);   (* re.test(s), re.exec(s); s.match/matchAll/search/replace/split with a RegExp *)
    VAR o, s, src, fl, k, li, r, n, a, j, p, m, rep, t, cnt: INTEGER; g: BOOLEAN; c: CHAR;
  BEGIN
    IF (id = nRxTest) OR (id = nRxExec) THEN o := si[base + 1]; s := ArgStr(base, argc, 0) ELSE s := si[base + 1]; o := si[base + 2] END;
    PushS(s); RxOf(o, src, fl, g);
    IF ~RxCompile(src, fl) THEN RxError(base)
    ELSIF (id = nRxTest) OR (id = nRxExec) THEN
      li := 0; IF g THEN p := FindOwn(o, aLastIndex); IF (p >= 0) & (pK[p] = kI) THEN li := pI[p] END END;
      k := -1; IF li <= SLen(s) THEN k := RxExec(s, li) END;
      IF g THEN IF k >= 0 THEN li := cE[0]; IF li = k THEN INC(li) END ELSE li := 0 END; SetOwn(o, aLastIndex, kI, li, 0.0) END;
      IF id = nRxTest THEN Ret(base, kB, B2I0(k >= 0), 0.0)
      ELSIF k < 0 THEN Ret(base, kNull, 0, 0.0)
      ELSE r := MatchArr(s); Ret(base, kO, r, 0.0)
      END
    ELSIF id = nsSearch THEN k := RxExec(s, 0); Ret(base, kI, k, 0.0)
    ELSIF (id = nsMatch) & ~g THEN
      k := RxExec(s, 0); IF k < 0 THEN Ret(base, kNull, 0, 0.0) ELSE r := MatchArr(s); Ret(base, kO, r, 0.0) END
    ELSIF (id = nsMatch) OR (id = nsMatchAll) THEN
      r := NewArr(); PushO(r); a := 0; k := RxExec(s, 0);
      WHILE (k >= 0) & ~err DO
        IF id = nsMatch THEN j := Sub(s, cS[0], cE[0]); ArrPush(r, kS, j, 0.0) ELSE j := MatchArr(s); ArrPush(r, kO, j, 0.0); Drop(1) END;
        a := cE[0]; IF a = k THEN INC(a) END; IF a <= SLen(s) THEN k := RxExec(s, a) ELSE k := -1 END
      END;
      IF (id = nsMatch) & (oLen[r] = 0) THEN Ret(base, kNull, 0, 0.0) ELSE Ret(base, kO, r, 0.0) END
    ELSIF id = nsSplit THEN
      r := NewArr(); PushO(r); cnt := ArgInt(base, argc, 1, 1000000000); a := 0; t := 0;
      k := RxExec(s, 0);
      WHILE (k >= 0) & (oLen[r] < cnt) DO
        IF (cE[0] = k) & (k = a) THEN   (* an empty match where the last one ended: one letter further *)
          IF k < SLen(s) THEN k := RxExec(s, k + 1) ELSE k := -1 END
        ELSE
          IF (k < SLen(s)) OR (cE[0] > k) THEN j := Sub(s, a, k); ArrPush(r, kS, j, 0.0);
            FOR m := 1 TO rxG - 1 DO IF (m < RG) & (cS[m] >= 0) THEN j := Sub(s, cS[m], cE[m]); ArrPush(r, kS, j, 0.0) ELSE ArrPush(r, kU, 0, 0.0) END END
          END;
          a := cE[0]; IF a = k THEN INC(a) END;
          IF a <= SLen(s) THEN k := RxExec(s, a) ELSE k := -1 END
        END
      END;
      IF oLen[r] < cnt THEN j := Sub(s, a, SLen(s)); ArrPush(r, kS, j, 0.0) END;
      Ret(base, kO, r, 0.0)
    ELSE   (* replace, replaceAll *)
      r := NewArr(); PushO(r); a := 0; k := RxExec(s, 0); rep := base + 3;
      WHILE (k >= 0) & (ctl = cNone) & ~err DO
        j := Sub(s, a, k); ArrPush(r, kS, j, 0.0);
        IF (argc > 1) & ((sk[rep] = kF) OR (sk[rep] = kO) & (oK[si[rep]] = oFun)) THEN
          Dup(rep); PushU; n := 0;
          FOR m := 0 TO rxG - 1 DO IF (m < RG) & (cS[m] >= 0) THEN j := Sub(s, cS[m], cE[m]); PushS(j) ELSE PushU END; INC(n) END;
          PushI(k); PushS(s); m := cE[0]; callP(n + 2); cE[0] := m;
          j := ToStr(sp - 1); ArrPush(r, kS, j, 0.0); Drop(1)
        ELSE
          t := ArgStr(base, argc, 1); n := 0; m := 0;
          WHILE m < SLen(t) DO
            c := SCh(t, m);
            IF (c = "$") & (m + 1 < SLen(t)) THEN
              c := SCh(t, m + 1);
              IF c = "$" THEN AddCh(tb, n, "$"); m := m + 2
              ELSIF c = "&" THEN AddS(tb, n, s, cS[0], cE[0]); m := m + 2
              ELSIF (c >= "1") & (c <= "9") THEN j := ORD(c) - ORD("0"); IF (j < RG) & (cS[j] >= 0) THEN AddS(tb, n, s, cS[j], cE[j]) END; m := m + 2
              ELSE AddCh(tb, n, "$"); INC(m)
              END
            ELSE AddCh(tb, n, c); INC(m)
            END
          END;
          j := NewStr(tb, n); ArrPush(r, kS, j, 0.0)
        END;
        a := cE[0];
        IF ~g & (id # nsReplaceAll) THEN k := -1
        ELSE IF a = k THEN IF a < SLen(s) THEN j := Sub(s, a, a + 1); ArrPush(r, kS, j, 0.0) END; INC(a) END; IF a <= SLen(s) THEN k := RxExec(s, a) ELSE k := -1 END
        END
      END;
      IF a <= SLen(s) THEN j := Sub(s, a, SLen(s)); ArrPush(r, kS, j, 0.0) END;
      n := 0; FOR k := 0 TO oLen[r] - 1 DO p := ArrGet(r, k); IF pK[p] = kS THEN AddS(tb, n, pI[p], 0, -1) END END;
      j := NewStr(tb, n); Ret(base, kS, j, 0.0)
    END
  END RxMethod;

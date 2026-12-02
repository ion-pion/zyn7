
  PROCEDURE NativeStr(id, base, argc: INTEGER);   (* the methods of strings; this: the string at base + 1 *)
    VAR s, sub, n, m, a, b, k, j, p, r, cnt, ln: INTEGER; c: CHAR; any: BOOLEAN;
  BEGIN
    IF sk[base + 1] = kS THEN s := si[base + 1] ELSE s := ToStr(base + 1); sk[base + 1] := kS; si[base + 1] := s END;
    ln := SLen(s);
    IF id = nsCharAt THEN Ret(base, kS, CharAt(s, ArgInt(base, argc, 0, 0)), 0.0)
    ELSIF id = nsAt THEN k := ArgInt(base, argc, 0, 0); IF k < 0 THEN k := k + ln END; IF (k >= 0) & (k < ln) THEN Ret(base, kS, CharAt(s, k), 0.0) ELSE Ret(base, kU, 0, 0.0) END
    ELSIF id = nsCharCodeAt THEN
      k := ArgInt(base, argc, 0, 0);
      IF (k < 0) OR (k >= ln) THEN Ret(base, kNaN, 0, 0.0)
      ELSE
        j := ORD(SCh(s, k));
        IF (j >= 192) & (j < 224) & (k + 1 < ln) THEN j := (j - 192) * 64 + ORD(SCh(s, k + 1)) - 128
        ELSIF (j >= 224) & (j < 240) & (k + 2 < ln) THEN j := (j - 224) * 4096 + (ORD(SCh(s, k + 1)) - 128) * 64 + ORD(SCh(s, k + 2)) - 128
        END;
        Ret(base, kI, j, 0.0)
      END
    ELSIF (id = nsIndexOf) OR (id = nsIncludes) OR (id = nsLastIndexOf) THEN
      sub := ArgStr(base, argc, 0);
      IF id = nsLastIndexOf THEN
        r := -1; k := IndexIn(s, sub, 0); WHILE k >= 0 DO r := k; k := IndexIn(s, sub, k + 1) END; Ret(base, kI, r, 0.0)
      ELSE
        r := IndexIn(s, sub, ArgInt(base, argc, 1, 0));
        IF id = nsIndexOf THEN Ret(base, kI, r, 0.0) ELSE sp := base; PushB(r >= 0) END
      END
    ELSIF id = nsStartsWith THEN
      sub := ArgStr(base, argc, 0); k := ArgInt(base, argc, 1, 0); m := SLen(sub); any := k + m <= ln;
      j := 0; WHILE any & (j < m) DO IF SCh(s, k + j) # SCh(sub, j) THEN any := FALSE END; INC(j) END; sp := base; PushB(any)
    ELSIF id = nsEndsWith THEN
      sub := ArgStr(base, argc, 0); m := SLen(sub); k := ArgInt(base, argc, 1, ln) - m; any := k >= 0;
      j := 0; WHILE any & (j < m) DO IF SCh(s, k + j) # SCh(sub, j) THEN any := FALSE END; INC(j) END; sp := base; PushB(any)
    ELSIF id = nsSlice THEN
      a := Clamp(ArgInt(base, argc, 0, 0), ln); b := Clamp(ArgInt(base, argc, 1, ln), ln); IF b < a THEN b := a END;
      r := Sub(s, a, b); Ret(base, kS, r, 0.0)
    ELSIF id = nsSubstring THEN
      a := ArgInt(base, argc, 0, 0); b := ArgInt(base, argc, 1, ln);
      IF a < 0 THEN a := 0 END; IF b < 0 THEN b := 0 END; IF a > ln THEN a := ln END; IF b > ln THEN b := ln END;
      IF a > b THEN k := a; a := b; b := k END;
      r := Sub(s, a, b); Ret(base, kS, r, 0.0)
    ELSIF id = nsSubstr THEN
      a := Clamp(ArgInt(base, argc, 0, 0), ln); m := ArgInt(base, argc, 1, ln - a); IF m < 0 THEN m := 0 END;
      r := Sub(s, a, a + m); Ret(base, kS, r, 0.0)
    ELSIF (id = nsUpper) OR (id = nsLower) THEN
      n := 0;
      FOR k := 0 TO ln - 1 DO
        c := SCh(s, k);
        IF (id = nsUpper) & (c >= "a") & (c <= "z") THEN c := CHR(ORD(c) - 32) ELSIF (id = nsLower) & (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END;
        AddCh(tb, n, c)
      END;
      r := NewStr(tb, n); Ret(base, kS, r, 0.0)
    ELSIF (id = nsTrim) OR (id = nsTrimStart) OR (id = nsTrimEnd) THEN
      a := 0; b := ln;
      IF id # nsTrimEnd THEN WHILE (a < b) & IsSpace(SCh(s, a)) DO INC(a) END END;
      IF id # nsTrimStart THEN WHILE (b > a) & IsSpace(SCh(s, b - 1)) DO DEC(b) END END;
      r := Sub(s, a, b); Ret(base, kS, r, 0.0)
    ELSIF id = nsSplit THEN
      r := NewArr(); PushO(r);
      IF (argc = 0) OR (sk[base + 2] = kU) THEN ArrPush(r, kS, s, 0.0)
      ELSE
        sub := ArgStr(base, argc, 0); m := SLen(sub); cnt := ArgInt(base, argc, 1, 1000000000);
        IF m = 0 THEN k := 0; WHILE (k < ln) & (oLen[r] < cnt) DO j := CharAt(s, k); ArrPush(r, kS, j, 0.0); k := k + SLen(j) END
        ELSE
          a := 0; k := IndexIn(s, sub, 0);
          WHILE (k >= 0) & (oLen[r] < cnt) DO j := Sub(s, a, k); ArrPush(r, kS, j, 0.0); a := k + m; k := IndexIn(s, sub, a) END;
          IF oLen[r] < cnt THEN j := Sub(s, a, ln); ArrPush(r, kS, j, 0.0) END
        END
      END;
      Ret(base, kO, r, 0.0)
    ELSIF (id = nsReplace) OR (id = nsReplaceAll) THEN
      sub := ArgStr(base, argc, 0); m := SLen(sub); PushS(sub);   (* kept *)
      r := NewArr(); PushO(r);   (* the pieces *)
      a := 0; k := IndexIn(s, sub, 0); any := FALSE;
      WHILE (k >= 0) & ~((id = nsReplace) & any) & (ctl = cNone) DO
        j := Sub(s, a, k); ArrPush(r, kS, j, 0.0);
        IF (argc > 1) & ((sk[base + 3] = kF) OR (sk[base + 3] = kO) & (oK[si[base + 3]] = oFun)) THEN
          Dup(base + 3); PushU; j := Sub(s, k, k + m); PushS(j); PushI(k); callP(2);
          j := ToStr(sp - 1); ArrPush(r, kS, j, 0.0); Drop(1)
        ELSE j := ArgStr(base, argc, 1); ArrPush(r, kS, j, 0.0)
        END;
        any := TRUE; a := k + m; IF m = 0 THEN INC(a) END;
        IF a <= ln THEN k := IndexIn(s, sub, a) ELSE k := -1 END
      END;
      j := Sub(s, a, ln); ArrPush(r, kS, j, 0.0);
      n := 0; FOR k := 0 TO oLen[r] - 1 DO p := ArrGet(r, k); AddVal(tb, n, pK[p], pI[p], pR[p], FALSE, FALSE, 0) END;
      j := NewStr(tb, n); Ret(base, kS, j, 0.0)
    ELSIF id = nsRepeat THEN
      k := ArgInt(base, argc, 0, 0); n := 0; FOR j := 1 TO k DO AddS(tb, n, s, 0, ln) END;
      r := NewStr(tb, n); Ret(base, kS, r, 0.0)
    ELSIF (id = nsPadStart) OR (id = nsPadEnd) THEN
      k := ArgInt(base, argc, 0, 0); IF argc > 1 THEN sub := ArgStr(base, argc, 1) ELSE sub := AtomStr(Atom(" ")) END; m := SLen(sub);
      n := 0;
      IF id = nsPadEnd THEN AddS(tb, n, s, 0, ln) END;
      j := 0; WHILE (ln + j < k) & (m > 0) DO c := SCh(sub, j MOD m); AddCh(tb, n, c); INC(j) END;
      IF id = nsPadStart THEN AddS(tb, n, s, 0, ln) END;
      r := NewStr(tb, n); Ret(base, kS, r, 0.0)
    ELSIF id = nsConcat THEN
      n := 0; AddVal(tb, n, kS, s, 0.0, FALSE, FALSE, 0);
      FOR j := 0 TO argc - 1 DO AddVal(tb, n, sk[base + 2 + j], si[base + 2 + j], sr[base + 2 + j], FALSE, FALSE, 0) END;
      r := NewStr(tb, n); Ret(base, kS, r, 0.0)
    ELSE Ret(base, kS, s, 0.0)   (* toString *)
    END
  END NativeStr;

  PROCEDURE IsFun(at: INTEGER): BOOLEAN;
  BEGIN RETURN (sk[at] = kF) OR (sk[at] = kO) & (oK[si[at]] = oFun)
  END IsFun;

  PROCEDURE NativeArr(id, base, argc: INTEGER);   (* the methods of arrays; this: the array at base + 1 *)
    VAR o, ln, r, k, j, p, q, a, b, n, del, fnAt, cnt: INTEGER; t: BOOLEAN; pa: ARRAY 4000 OF INTEGER;
  BEGIN
    IF (sk[base + 1] # kO) OR (oK[si[base + 1]] # oArr) THEN ThrowErr("TypeError", "an array method called on something else", "", ""); Ret(base, kU, 0, 0.0)
    ELSE
      o := si[base + 1]; ln := oLen[o]; fnAt := base + 2;
      IF (id >= naForEach) & (id <= naFindIndex) & ~((argc > 0) & IsFun(fnAt)) & (id # naReduce) OR (id = naReduce) & ~((argc > 0) & IsFun(fnAt)) THEN
        ThrowErr("TypeError", "the callback is not a function", "", ""); Ret(base, kU, 0, 0.0)
      ELSIF id = naPush THEN FOR j := 0 TO argc - 1 DO ArrPush(o, sk[base + 2 + j], si[base + 2 + j], sr[base + 2 + j]) END; Ret(base, kI, oLen[o], 0.0)
      ELSIF id = naPop THEN
        IF ln = 0 THEN Ret(base, kU, 0, 0.0)
        ELSE p := ArrGet(o, ln - 1); IF p >= 0 THEN Ret(base, pK[p], pI[p], pR[p]) ELSE Ret(base, kU, 0, 0.0) END; SetLen(o, ln - 1)
        END
      ELSIF id = naShift THEN
        IF ln = 0 THEN Ret(base, kU, 0, 0.0)
        ELSE
          p := ArrGet(o, 0); IF p >= 0 THEN Ret(base, pK[p], pI[p], pR[p]) ELSE Ret(base, kU, 0, 0.0) END;
          DelOwn(o, -1); p := oFirst[o]; WHILE p >= 0 DO IF pKey[p] < 0 THEN pKey[p] := pKey[p] + 1 END; p := pNext[p] END;
          oLen[o] := ln - 1
        END
      ELSIF id = naUnshift THEN
        p := oFirst[o]; WHILE p >= 0 DO IF pKey[p] < 0 THEN pKey[p] := pKey[p] - argc END; p := pNext[p] END;
        oLen[o] := ln + argc;
        FOR j := 0 TO argc - 1 DO SetOwn(o, -j - 1, sk[base + 2 + j], si[base + 2 + j], sr[base + 2 + j]) END;
        Ret(base, kI, oLen[o], 0.0)
      ELSIF (id = naJoin) OR (id = naToString) THEN
        IF (id = naJoin) & (argc > 0) & (sk[base + 2] # kU) THEN q := ToStr(base + 2) ELSE q := AtomStr(Atom(",")) END;
        n := 0;
        FOR j := 0 TO ln - 1 DO
          IF j > 0 THEN AddS(tb, n, q, 0, -1) END;
          p := ArrGet(o, j); IF (p >= 0) & (pK[p] # kU) & (pK[p] # kNull) THEN AddVal(tb, n, pK[p], pI[p], pR[p], FALSE, FALSE, 0) END
        END;
        r := NewStr(tb, n); Ret(base, kS, r, 0.0)
      ELSIF (id = naIndexOf) OR (id = naIncludes) OR (id = naLastIndexOf) THEN
        IF argc = 0 THEN PushU; a := sp - 1 ELSE a := base + 2 END;
        r := -1;
        IF id = naLastIndexOf THEN j := ln - 1; WHILE (r < 0) & (j >= 0) DO p := ArrGet(o, j); IF p >= 0 THEN Push(pK[p], pI[p], pR[p]); IF StrictEq(sp - 1, a) THEN r := j END; Drop(1) END; DEC(j) END
        ELSE
          j := Clamp(ArgInt(base, argc, 1, 0), ln);
          WHILE (r < 0) & (j < ln) DO
            p := ArrGet(o, j);
            IF p >= 0 THEN Push(pK[p], pI[p], pR[p]); IF StrictEq(sp - 1, a) OR (id = naIncludes) & (pK[p] = kNaN) & (sk[a] = kNaN) THEN r := j END; Drop(1)
            ELSIF (id = naIncludes) & (sk[a] = kU) THEN r := j
            END;
            INC(j)
          END
        END;
        IF id = naIncludes THEN sp := base; PushB(r >= 0) ELSE Ret(base, kI, r, 0.0) END
      ELSIF id = naSlice THEN
        a := Clamp(ArgInt(base, argc, 0, 0), ln); b := Clamp(ArgInt(base, argc, 1, ln), ln);
        r := NewArr(); PushO(r);
        FOR j := a TO b - 1 DO p := ArrGet(o, j); IF p >= 0 THEN ArrPush(r, pK[p], pI[p], pR[p]) ELSE INC(oLen[r]) END END;
        Ret(base, kO, r, 0.0)
      ELSIF id = naConcat THEN
        r := NewArr(); PushO(r);
        FOR j := 0 TO ln - 1 DO p := ArrGet(o, j); IF p >= 0 THEN ArrPush(r, pK[p], pI[p], pR[p]) ELSE INC(oLen[r]) END END;
        FOR k := 0 TO argc - 1 DO
          a := base + 2 + k;
          IF (sk[a] = kO) & (oK[si[a]] = oArr) THEN
            q := si[a]; FOR j := 0 TO oLen[q] - 1 DO p := ArrGet(q, j); IF p >= 0 THEN ArrPush(r, pK[p], pI[p], pR[p]) ELSE INC(oLen[r]) END END
          ELSE ArrPush(r, sk[a], si[a], sr[a])
          END
        END;
        Ret(base, kO, r, 0.0)
      ELSIF id = naReverse THEN
        p := oFirst[o]; WHILE p >= 0 DO IF pKey[p] < 0 THEN pKey[p] := -(ln - (-pKey[p] - 1) - 1) - 1 END; p := pNext[p] END;
        oLast[o] := -1; p := oFirst[o]; WHILE p >= 0 DO oLast[o] := p; p := pNext[p] END;
        Ret(base, kO, o, 0.0)
      ELSIF id = naReduce THEN
        j := 0;
        IF argc > 1 THEN Dup(base + 3)
        ELSE WHILE (j < ln) & (ArrGet(o, j) < 0) DO INC(j) END;
          IF j >= ln THEN ThrowErr("TypeError", "Reduce of empty array with no initial value", "", ""); PushU
          ELSE p := ArrGet(o, j); Push(pK[p], pI[p], pR[p]); INC(j)
          END
        END;
        a := sp - 1;   (* the accumulator *)
        WHILE (j < oLen[o]) & (ctl = cNone) & ~err DO
          p := ArrGet(o, j);
          IF p >= 0 THEN Dup(fnAt); PushU; Dup(a); Push(pK[p], pI[p], pR[p]); PushI(j); Dup(base + 1); callP(4);
            sk[a] := sk[sp - 1]; si[a] := si[sp - 1]; sr[a] := sr[sp - 1]; Drop(1)
          END;
          INC(j)
        END;
        Ret(base, sk[a], si[a], sr[a])
      ELSIF (id >= naForEach) & (id <= naFindIndex) THEN
        IF (id = naMap) OR (id = naFilter) THEN r := NewArr(); PushO(r) ELSE r := -1 END;
        IF argc > 1 THEN q := base + 3 ELSE q := -1 END;
        k := -1; j := 0;
        WHILE (j < oLen[o]) & (k < 0) & (ctl = cNone) & ~err DO
          p := ArrGet(o, j);
          IF p >= 0 THEN
            Call1(fnAt, q, pK[p], pI[p], pR[p], j, base + 1);
            IF ctl = cNone THEN
              t := Truthy(sk[sp - 1], si[sp - 1], sr[sp - 1]);
              IF id = naMap THEN SetOwn(r, -j - 1, sk[sp - 1], si[sp - 1], sr[sp - 1])
              ELSIF id = naFilter THEN IF t THEN p := ArrGet(o, j); IF p >= 0 THEN ArrPush(r, pK[p], pI[p], pR[p]) END END
              ELSIF (id = naSome) & t OR (id = naEvery) & ~t OR ((id = naFind) OR (id = naFindIndex)) & t THEN k := j
              END
            END;
            Drop(1)
          ELSIF (id = naFind) OR (id = naFindIndex) THEN
            Call1(fnAt, q, kU, 0, 0.0, j, base + 1); IF (ctl = cNone) & Truthy(sk[sp - 1], si[sp - 1], sr[sp - 1]) THEN k := j END; Drop(1)
          END;
          INC(j)
        END;
        IF id = naMap THEN oLen[r] := ln; Ret(base, kO, r, 0.0)
        ELSIF id = naFilter THEN Ret(base, kO, r, 0.0)
        ELSIF id = naSome THEN sp := base; PushB(k >= 0)
        ELSIF id = naEvery THEN sp := base; PushB(k < 0)
        ELSIF id = naFind THEN IF k >= 0 THEN p := ArrGet(o, k); IF p >= 0 THEN Ret(base, pK[p], pI[p], pR[p]) ELSE Ret(base, kU, 0, 0.0) END ELSE Ret(base, kU, 0, 0.0) END
        ELSIF id = naFindIndex THEN Ret(base, kI, k, 0.0)
        ELSE Ret(base, kU, 0, 0.0)
        END
      ELSIF id = naSort THEN
        cnt := 0; FOR j := 0 TO ln - 1 DO p := ArrGet(o, j); IF (p >= 0) & (cnt < 4000) THEN pa[cnt] := p; INC(cnt) END END;
        FOR j := 1 TO cnt - 1 DO   (* insertion sort, stable *)
          Push(pK[pa[j]], pI[pa[j]], pR[pa[j]]); a := sp - 1; k := j - 1; t := TRUE;
          WHILE t & (k >= 0) & (ctl = cNone) & ~err DO
            IF sk[a] = kU THEN t := pK[pa[k]] # kU
            ELSIF pK[pa[k]] = kU THEN t := TRUE
            ELSIF (argc > 0) & IsFun(fnAt) THEN
              Dup(fnAt); PushU; Push(pK[pa[k]], pI[pa[k]], pR[pa[k]]); Dup(a); callP(2);
              t := (ctl = cNone) & (NumR(sk[sp - 1], si[sp - 1], sr[sp - 1]) > 0.0) & (sk[sp - 1] # kNaN); Drop(1)
            ELSE
              Push(pK[pa[k]], pI[pa[k]], pR[pa[k]]); q := ToStr(sp - 1); PushS(q); b := ToStr(a); t := CmpStr(q, b) > 0; Drop(2)
            END;
            IF t THEN pK[pa[k + 1]] := pK[pa[k]]; pI[pa[k + 1]] := pI[pa[k]]; pR[pa[k + 1]] := pR[pa[k]]; DEC(k) END
          END;
          pK[pa[k + 1]] := sk[a]; pI[pa[k + 1]] := si[a]; pR[pa[k + 1]] := sr[a]; Drop(1)
        END;
        Ret(base, kO, o, 0.0)
      ELSIF id = naSplice THEN
        a := Clamp(ArgInt(base, argc, 0, 0), ln);
        IF argc > 1 THEN del := ArgInt(base, argc, 1, 0) ELSE del := ln - a END; IF del < 0 THEN del := 0 END; IF a + del > ln THEN del := ln - a END;
        r := NewArr(); PushO(r); q := NewArr(); PushO(q);
        FOR j := 0 TO ln - 1 DO p := ArrGet(o, j); IF p >= 0 THEN SetOwn(q, -j - 1, pK[p], pI[p], pR[p]) END END; oLen[q] := ln;
        FOR j := a TO a + del - 1 DO p := ArrGet(q, j); IF p >= 0 THEN SetOwn(r, -(j - a) - 1, pK[p], pI[p], pR[p]) END END; oLen[r] := del;
        SetLen(o, 0); n := 0;
        FOR j := 0 TO a - 1 DO p := ArrGet(q, j); IF p >= 0 THEN SetOwn(o, -n - 1, pK[p], pI[p], pR[p]) END; INC(n) END;
        FOR j := 2 TO argc - 1 DO SetOwn(o, -n - 1, sk[base + 2 + j], si[base + 2 + j], sr[base + 2 + j]); INC(n) END;
        FOR j := a + del TO ln - 1 DO p := ArrGet(q, j); IF p >= 0 THEN SetOwn(o, -n - 1, pK[p], pI[p], pR[p]) END; INC(n) END;
        oLen[o] := n; Ret(base, kO, r, 0.0)
      ELSIF id = naFill THEN
        a := Clamp(ArgInt(base, argc, 1, 0), ln); b := Clamp(ArgInt(base, argc, 2, ln), ln);
        IF argc = 0 THEN PushU; k := sp - 1 ELSE k := base + 2 END;
        FOR j := a TO b - 1 DO SetOwn(o, -j - 1, sk[k], si[k], sr[k]) END; Ret(base, kO, o, 0.0)
      ELSIF id = naAt THEN
        k := ArgInt(base, argc, 0, 0); IF k < 0 THEN k := k + ln END; p := -1; IF (k >= 0) & (k < ln) THEN p := ArrGet(o, k) END;
        IF p >= 0 THEN Ret(base, pK[p], pI[p], pR[p]) ELSE Ret(base, kU, 0, 0.0) END
      ELSIF id = naFlat THEN
        r := NewArr(); PushO(r);
        FOR j := 0 TO ln - 1 DO
          p := ArrGet(o, j);
          IF p >= 0 THEN
            IF (pK[p] = kO) & (oK[pI[p]] = oArr) THEN q := pI[p]; FOR k := 0 TO oLen[q] - 1 DO b := ArrGet(q, k); IF b >= 0 THEN ArrPush(r, pK[b], pI[b], pR[b]) END END
            ELSE ArrPush(r, pK[p], pI[p], pR[p])
            END
          END
        END;
        Ret(base, kO, r, 0.0)
      ELSE Ret(base, kU, 0, 0.0)
      END
    END
  END NativeArr;

  PROCEDURE Native(id, base, argc: INTEGER);
    VAR n, k, i, j, rad, ln, s, o, p: INTEGER; x: REAL; t: ARRAY 40 OF CHAR; neg: BOOLEAN;
  BEGIN
    IF (id >= 100) & (id < 200) THEN
      IF ((id = nsMatch) OR (id = nsSearch) OR (id = nsMatchAll)) & (sk[base + 1] = kS) THEN
        IF argc = 0 THEN PushS(AtomStr(0)); argc := 1 END;
        IF ~IsRx(base + 2) THEN s := ToStr(base + 2); PushS(s); o := NewRx(s, AtomStr(0)); sk[base + 2] := kO; si[base + 2] := o; sp := base + 3 END
      END;
      IF ((id = nsReplace) OR (id = nsReplaceAll) OR (id = nsSplit) OR (id = nsMatch) OR (id = nsSearch) OR (id = nsMatchAll))
          & (argc > 0) & (sk[base + 1] = kS) & IsRx(base + 2) THEN RxMethod(id, base, argc)
      ELSE NativeStr(id, base, argc)
      END
    ELSIF (id = nRxTest) OR (id = nRxExec) THEN
      IF IsRx(base + 1) THEN RxMethod(id, base, argc) ELSE Ret(base, kU, 0, 0.0) END
    ELSIF (id >= 320) & (id <= 327) OR (id = nPromise) THEN PromiseNative(id, base, argc)
    ELSIF (id = nRegExp) OR (id = nRxStr) OR (id >= nSymbol) & (id <= nArrOf) THEN NativeMore(id, base, argc)
    ELSIF (id >= 200) & (id < 300) THEN NativeArr(id, base, argc)
    ELSIF id = nnToFixed THEN
      ToNum(sk[base + 1], si[base + 1], sr[base + 1], k, i, x); j := ArgInt(base, argc, 0, 0); n := 0;
      IF k = kI THEN AddInt(tb, n, i); IF j > 0 THEN AddCh(tb, n, "."); FOR i := 1 TO j DO AddCh(tb, n, "0") END END
      ELSIF k = kR THEN AddReal(tb, n, x, j)
      ELSE AddVal(tb, n, k, i, x, FALSE, FALSE, 0)
      END;
      s := NewStr(tb, n); Ret(base, kS, s, 0.0)
    ELSIF id = nnToString THEN
      rad := ArgInt(base, argc, 0, 10); ToNum(sk[base + 1], si[base + 1], sr[base + 1], k, i, x);
      IF (k = kI) & (rad >= 2) & (rad <= 36) & (rad # 10) THEN
        neg := i < 0; IF neg THEN i := -i END; ln := 0;
        REPEAT j := i MOD rad; IF j < 10 THEN t[ln] := CHR(ORD("0") + j) ELSE t[ln] := CHR(ORD("a") + j - 10) END; INC(ln); i := i DIV rad UNTIL i = 0;
        n := 0; IF neg THEN AddCh(tb, n, "-") END; WHILE ln > 0 DO DEC(ln); AddCh(tb, n, t[ln]) END;
        s := NewStr(tb, n); Ret(base, kS, s, 0.0)
      ELSE s := ToStr(base + 1); Ret(base, kS, s, 0.0)
      END
    ELSIF id = noHasOwn THEN
      IF (argc > 0) & (sk[base + 1] = kO) THEN o := si[base + 1]; k := KeyOf(base + 1, base + 2);
        IF (oK[o] = oArr) & (k < 0) THEN p := ArrGet(o, -k - 1) ELSE p := FindOwn(o, k) END; sp := base; PushB(p >= 0)
      ELSE sp := base; PushB(FALSE)
      END
    ELSIF id = noToString THEN s := ToStr(base + 1); Ret(base, kS, s, 0.0)
    ELSIF id = 500 THEN   (* f.call(this, ...) *)
      FOR j := base TO sp - 2 DO sk[j] := sk[j + 1]; si[j] := si[j + 1]; sr[j] := sr[j + 1] END; DEC(sp);
      IF argc = 0 THEN PushU; callP(0) ELSE callP(argc - 1) END
    ELSIF id = 501 THEN   (* f.apply(this, [ ... ]) *)
      sk[base] := sk[base + 1]; si[base] := si[base + 1]; sr[base] := sr[base + 1];
      IF argc > 0 THEN sk[base + 1] := sk[base + 2]; si[base + 1] := si[base + 2]; sr[base + 1] := sr[base + 2] ELSE sk[base + 1] := kU END;
      IF (argc > 1) & (sk[base + 3] = kO) & (oK[si[base + 3]] = oArr) THEN o := si[base + 3] ELSE o := -1 END;
      sp := base + 2; n := 0;
      IF o >= 0 THEN FOR j := 0 TO oLen[o] - 1 DO p := ArrGet(o, j); IF p >= 0 THEN Push(pK[p], pI[p], pR[p]) ELSE PushU END; INC(n) END END;
      callP(n)
    ELSE NativeObj(id, base, argc)
    END
  END Native;

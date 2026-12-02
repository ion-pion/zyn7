
  (* ---------- Map and Set (ZyN7Dom5): #items holds [key, value] arrays (a Map) or the values (a Set), in order ---------- *)

  PROCEDURE SameKey(ak, ai: INTEGER; ar: REAL; bk, bi: INTEGER; br: REAL): BOOLEAN;   (* SameValueZero *)
    VAR r: BOOLEAN;
  BEGIN
    IF (ak = kI) & (bk = kR) THEN r := FLT(ai) = br
    ELSIF (ak = kR) & (bk = kI) THEN r := ar = FLT(bi)
    ELSIF ak # bk THEN r := FALSE
    ELSIF ak = kS THEN r := SameStr(ai, bi)
    ELSIF ak = kR THEN r := ar = br
    ELSIF (ak = kU) OR (ak = kNull) OR (ak = kNaN) THEN r := TRUE
    ELSE r := ai = bi
    END
    RETURN r
  END SameKey;

  PROCEDURE ItemsOf(o: INTEGER): INTEGER;   (* the array of items; made if there is none *)
    VAR a: INTEGER;
  BEGIN
    a := ObjOf(o, aItems); IF a < 0 THEN a := NewArr(); SetOwn(o, aItems, kO, a, 0.0) END
    RETURN a
  END ItemsOf;

  PROCEDURE FindItem(a: INTEGER; isMap: BOOLEAN; at: INTEGER): INTEGER;   (* the index of the item with the key at the stack place at; -1 *)
    VAR j, p, q, r: INTEGER;
  BEGIN
    r := -1; j := 0;
    WHILE (r < 0) & (j < oLen[a]) DO
      p := ArrGet(a, j);
      IF p >= 0 THEN
        IF isMap & (pK[p] = kO) THEN q := ArrGet(pI[p], 0) ELSE q := p END;
        IF (q >= 0) & SameKey(pK[q], pI[q], pR[q], sk[at], si[at], sr[at]) THEN r := j END
      END;
      INC(j)
    END
    RETURN r
  END FindItem;

  PROCEDURE PutItem(o: INTEGER; isMap: BOOLEAN; kAt, vAt: INTEGER);   (* map.set(k, v) / set.add(k); noGc *)
    VAR a, j, e, p: INTEGER;
  BEGIN
    a := ItemsOf(o); j := FindItem(a, isMap, kAt);
    IF isMap THEN
      IF j >= 0 THEN p := ArrGet(a, j); SetOwn(pI[p], -2, sk[vAt], si[vAt], sr[vAt])
      ELSE e := NewArr(); ArrPush(e, sk[kAt], si[kAt], sr[kAt]); ArrPush(e, sk[vAt], si[vAt], sr[vAt]); ArrPush(a, kO, e, 0.0)
      END
    ELSIF j < 0 THEN ArrPush(a, sk[kAt], si[kAt], sr[kAt])
    END
  END PutItem;

  PROCEDURE FillFrom(o: INTEGER; isMap: BOOLEAN; at: INTEGER);   (* new Map(entries) / new Set(values) *)
    VAR src, j, p, e: INTEGER;
  BEGIN
    Iterable(at);
    IF (sk[at] = kO) & (oK[si[at]] = oArr) THEN
      src := si[at];
      FOR j := 0 TO oLen[src] - 1 DO
        p := ArrGet(src, j);
        IF p >= 0 THEN
          IF isMap THEN
            IF (pK[p] = kO) & (oK[pI[p]] = oArr) THEN
              e := pI[p]; p := ArrGet(e, 0); IF p >= 0 THEN Push(pK[p], pI[p], pR[p]) ELSE PushU END;
              p := ArrGet(e, 1); IF p >= 0 THEN Push(pK[p], pI[p], pR[p]) ELSE PushU END;
              PutItem(o, TRUE, sp - 2, sp - 1); Drop(2)
            END
          ELSE Push(pK[p], pI[p], pR[p]); PutItem(o, FALSE, sp - 1, sp - 1); Drop(1)
          END
        END
      END
    ELSIF sk[at] = kS THEN
      j := 0; WHILE j < SLen(si[at]) DO e := CharAt(si[at], j); PushS(e); PutItem(o, FALSE, sp - 1, sp - 1); Drop(1); j := j + SLen(e) END
    END
  END FillFrom;

  PROCEDURE NativeLib(id, base, argc: INTEGER);   (* 700 .. 717: Map and Set *)
    VAR o, a, j, p, q, r, n: INTEGER; isMap, old: BOOLEAN;
  BEGIN
    Room; old := noGc; SetNoGc(TRUE);
    IF (id = nMap) OR (id = nSet) THEN   (* new Map(...), new Set(...) *)
      IF id = nMap THEN o := NewObj(oPlain, mapProto) ELSE o := NewObj(oPlain, setProto) END;
      a := ItemsOf(o); PushO(o);
      IF (argc > 0) & (sk[base + 2] # kU) & (sk[base + 2] # kNull) THEN FillFrom(o, id = nMap, base + 2) END;
      Ret(base, kO, o, 0.0)
    ELSIF (sk[base + 1] = kO) & (FindOwn(si[base + 1], aItems) >= 0) THEN
      o := si[base + 1]; a := ItemsOf(o); isMap := id < nSet;
      IF argc = 0 THEN PushU; INC(argc) END;
      IF (id = 701) OR (id = 703) OR (id = 712) THEN   (* get, has *)
        j := FindItem(a, isMap, base + 2);
        IF id = 701 THEN
          IF j >= 0 THEN p := ArrGet(a, j); q := ArrGet(pI[p], 1); IF q >= 0 THEN Ret(base, pK[q], pI[q], pR[q]) ELSE Ret(base, kU, 0, 0.0) END
          ELSE Ret(base, kU, 0, 0.0)
          END
        ELSE Ret(base, kB, B2I(j >= 0), 0.0)
        END
      ELSIF id = 702 THEN IF argc < 2 THEN PushU END; PutItem(o, TRUE, base + 2, base + 3); Ret(base, kO, o, 0.0)
      ELSIF id = 711 THEN PutItem(o, FALSE, base + 2, base + 2); Ret(base, kO, o, 0.0)
      ELSIF (id = 704) OR (id = 713) THEN   (* delete *)
        j := FindItem(a, isMap, base + 2);
        IF j >= 0 THEN p := ArrGet(a, j); IF ArrRemove(a, pK[p], pI[p]) THEN END END;
        Ret(base, kB, B2I(j >= 0), 0.0)
      ELSIF (id = 705) OR (id = 714) THEN SetLen(a, 0); Ret(base, kU, 0, 0.0)
      ELSIF (id = 706) OR (id = 715) THEN   (* forEach(f): f(value, key, the map) *)
        SetNoGc(FALSE); n := oLen[a]; j := 0;
        WHILE (j < oLen[a]) & (j < n + 100000) & (ctl = cNone) & ~err DO
          p := ArrGet(a, j);
          IF p >= 0 THEN
            Dup(base + 2); PushU;
            IF isMap & (pK[p] = kO) THEN
              r := pI[p]; q := ArrGet(r, 1); IF q >= 0 THEN Push(pK[q], pI[q], pR[q]) ELSE PushU END;
              q := ArrGet(r, 0); IF q >= 0 THEN Push(pK[q], pI[q], pR[q]) ELSE PushU END
            ELSE Push(pK[p], pI[p], pR[p]); Push(pK[p], pI[p], pR[p])
            END;
            PushO(o); Call(3); Drop(1)
          END;
          INC(j)
        END;
        Ret(base, kU, 0, 0.0)
      ELSE   (* keys, values, entries: as arrays *)
        r := NewArr(); PushO(r);
        FOR j := 0 TO oLen[a] - 1 DO
          p := ArrGet(a, j);
          IF p >= 0 THEN
            IF isMap & (pK[p] = kO) THEN
              IF id = 707 THEN q := ArrGet(pI[p], 0); Push(pK[q], pI[q], pR[q])
              ELSIF id = 708 THEN q := ArrGet(pI[p], 1); Push(pK[q], pI[q], pR[q])
              ELSE q := NewArr(); PushO(q); n := ArrGet(pI[p], 0); ArrPush(q, pK[n], pI[n], pR[n]); n := ArrGet(pI[p], 1); ArrPush(q, pK[n], pI[n], pR[n])
              END
            ELSIF id = 717 THEN q := NewArr(); PushO(q); ArrPush(q, pK[p], pI[p], pR[p]); ArrPush(q, pK[p], pI[p], pR[p])
            ELSE Push(pK[p], pI[p], pR[p])
            END;
            ArrPush(r, sk[sp - 1], si[sp - 1], sr[sp - 1]); Drop(1)
          END
        END;
        Ret(base, kO, r, 0.0)
      END
    ELSE Ret(base, kU, 0, 0.0)
    END;
    SetNoGc(old)
  END NativeLib;


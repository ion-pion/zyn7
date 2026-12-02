
  (* ---------- promises (ZyN7 v3): Promise, then/catch/finally, async/await on a queue of jobs run at the top ---------- *)

  PROCEDURE IsPromise(k, i: INTEGER): BOOLEAN;
  BEGIN RETURN (k = kO) & (i >= 0) & (i < no) & (oK[i] # oFree) & (FindOwn(i, aPState) >= 0)
  END IsPromise;

  PROCEDURE NewPromise(): INTEGER;   (* pending; on the stack *)
    VAR p, a: INTEGER;
  BEGIN
    p := NewObj(oPlain, promiseProto); PushO(p); SetOwn(p, aPState, kI, 0, 0.0);
    a := NewArr(); PushO(a); SetOwn(p, aPCbs, kO, a, 0.0); Drop(1)
    RETURN p
  END NewPromise;

  PROCEDURE Resolver(p, kind: INTEGER): INTEGER;   (* a function that settles p (kind -2 resolve, -3 reject); on the stack *)
    VAR f: INTEGER;
  BEGIN f := NewObj(oFun, functionProto); oNode[f] := kind; oEnv[f] := p; PushO(f)
    RETURN f
  END Resolver;

  PROCEDURE Enqueue(rec, st: INTEGER; vk, vi: INTEGER; vr: REAL);   (* a job: the reaction rec, for a promise settled st with the value *)
    VAR q, j: INTEGER;
  BEGIN
    q := ObjOf0(global, aJobs); IF q < 0 THEN q := NewArr(); PushO(q); SetOwn(global, aJobs, kO, q, 0.0); Drop(1) END;
    j := NewObj(oPlain, -1); PushO(j); SetOwn(j, aJp, kO, rec, 0.0); SetOwn(j, aPState, kI, st, 0.0); SetOwn(j, aPValue, vk, vi, vr);
    ArrPush(q, kO, j, 0.0); Drop(1)
  END Enqueue;

  PROCEDURE Settle(p, st, at: INTEGER);   (* promise p: fulfilled (1) or rejected (2) with the value at the stack place at *)
    VAR a, k, q, rec, x: INTEGER;
  BEGIN
    IF IsPromise(kO, p) & (IntOf0(p, aPState) = 0) THEN
      IF (st = 1) & IsPromise(sk[at], si[at]) & (si[at] # p) THEN   (* it takes the state of the other one *)
        q := si[at]; rec := NewObj(oPlain, -1); PushO(rec); SetOwn(rec, aJp, kO, p, 0.0);
        IF IntOf0(q, aPState) = 0 THEN a := ObjOf0(q, aPCbs); ArrPush(a, kO, rec, 0.0)
        ELSE x := FindOwn(q, aPValue); Enqueue(rec, IntOf0(q, aPState), pK[x], pI[x], pR[x])
        END;
        Drop(1)
      ELSE
        SetOwn(p, aPState, kI, st, 0.0); SetOwn(p, aPValue, sk[at], si[at], sr[at]);
        a := ObjOf0(p, aPCbs);
        IF a >= 0 THEN FOR k := 0 TO oLen[a] - 1 DO x := ArrGet(a, k); IF x >= 0 THEN Enqueue(pI[x], st, sk[at], si[at], sr[at]) END END; SetLen(a, 0) END
      END
    END
  END Settle;

  PROCEDURE Callable(k, i: INTEGER): BOOLEAN;
  BEGIN RETURN (k = kF) OR (k = kO) & (oK[i] = oFun)
  END Callable;

  PROCEDURE Drain*;   (* the jobs waiting: the reactions of promises that settled *)
    VAR q, j, rec, st, p2, h, x, guard: INTEGER; gone: BOOLEAN;
  BEGIN
    guard := 0;
    q := ObjOf0(global, aJobs);
    WHILE (q >= 0) & (oLen[q] > 0) & ~err & (guard < 20000) DO
      x := ArrGet(q, 0); j := pI[x]; PushO(j); gone := ArrRemove(q, kO, j);
      x := FindOwn(j, aJp); rec := pI[x]; st := IntOf0(j, aPState); p2 := ObjOf0(rec, aJp);
      IF st = 1 THEN x := FindOwn(rec, aJf) ELSE x := FindOwn(rec, aJr) END;
      h := FindOwn(j, aPValue);
      IF (x >= 0) & Callable(pK[x], pI[x]) THEN
        Push(pK[x], pI[x], 0.0); PushU; Push(pK[h], pI[h], pR[h]); callP(1);
        IF ctl = cThrow THEN ctl := cNone; Push(rk, ri, rr); rk := kU; Settle(p2, 2, sp - 1); Drop(1)
        ELSE Settle(p2, 1, sp - 1)
        END;
        Drop(1)
      ELSE Push(pK[h], pI[h], pR[h]); Settle(p2, st, sp - 1); Drop(1)
      END;
      Drop(1); INC(guard); q := ObjOf0(global, aJobs)
    END
  END Drain;

  PROCEDURE Then(p, fAt, rAt: INTEGER): INTEGER;   (* p.then(f, r): the new promise, on the stack *)
    VAR p2, rec, a, x: INTEGER;
  BEGIN
    p2 := NewPromise(); rec := NewObj(oPlain, -1); PushO(rec);
    SetOwn(rec, aJp, kO, p2, 0.0);
    IF fAt >= 0 THEN SetOwn(rec, aJf, sk[fAt], si[fAt], sr[fAt]) END;
    IF rAt >= 0 THEN SetOwn(rec, aJr, sk[rAt], si[rAt], sr[rAt]) END;
    IF IntOf0(p, aPState) = 0 THEN a := ObjOf0(p, aPCbs); ArrPush(a, kO, rec, 0.0)
    ELSE x := FindOwn(p, aPValue); Enqueue(rec, IntOf0(p, aPState), pK[x], pI[x], pR[x])
    END;
    Drop(1)
    RETURN p2
  END Then;

  PROCEDURE PromiseNative(id, base, argc: INTEGER);
    VAR p, r1, r2, a, k, x, n, st: INTEGER; bad, pend: BOOLEAN;
  BEGIN
    IF id = nPromise THEN   (* new Promise(executor) *)
      p := NewPromise(); r1 := Resolver(p, -2); r2 := Resolver(p, -3);
      IF (argc > 0) & Callable(sk[base + 2], si[base + 2]) THEN
        Dup(base + 2); PushU; Dup(sp - 4); Dup(sp - 4); callP(2);
        IF ctl = cThrow THEN ctl := cNone; Push(rk, ri, rr); rk := kU; Settle(p, 2, sp - 1); Drop(1) END
      END;
      Ret(base, kO, p, 0.0)
    ELSIF (id = nThen) OR (id = nCatch) OR (id = nFinally) THEN
      IF IsPromise(sk[base + 1], si[base + 1]) THEN
        p := si[base + 1];
        IF id = nThen THEN
          IF argc > 1 THEN r2 := base + 3 ELSE r2 := -1 END; IF argc > 0 THEN r1 := base + 2 ELSE r1 := -1 END
        ELSIF id = nCatch THEN r1 := -1; IF argc > 0 THEN r2 := base + 2 ELSE r2 := -1 END
        ELSE IF argc > 0 THEN r1 := base + 2; r2 := base + 2 ELSE r1 := -1; r2 := -1 END
        END;
        x := Then(p, r1, r2); Ret(base, kO, x, 0.0)
      ELSE Ret(base, kU, 0, 0.0)
      END
    ELSIF (id = nPResolve) OR (id = nPReject) THEN
      IF (id = nPResolve) & (argc > 0) & IsPromise(sk[base + 2], si[base + 2]) THEN Ret(base, kO, si[base + 2], 0.0)
      ELSE
        p := NewPromise(); IF argc > 0 THEN Dup(base + 2) ELSE PushU END;
        IF id = nPResolve THEN Settle(p, 1, sp - 1) ELSE Settle(p, 2, sp - 1) END; Drop(1); Ret(base, kO, p, 0.0)
      END
    ELSIF (id = nPAll) OR (id = nPAllSettled) OR (id = nPRace) THEN   (* now: what is settled now *)
      Drain;
      p := NewPromise(); a := NewArr(); PushO(a); bad := FALSE; pend := FALSE;
      IF (argc > 0) & (sk[base + 2] = kO) & (oK[si[base + 2]] = oArr) THEN
        n := oLen[si[base + 2]];
        FOR k := 0 TO n - 1 DO
          x := ArrGet(si[base + 2], k);
          IF (x >= 0) & IsPromise(pK[x], pI[x]) THEN
            st := IntOf0(pI[x], aPState); r1 := FindOwn(pI[x], aPValue);
            IF st = 0 THEN pend := TRUE; ArrPush(a, kU, 0, 0.0)
            ELSIF id = nPAllSettled THEN
              r2 := NewObj(oPlain, objectProto); ArrPush(a, kO, r2, 0.0);
              IF st = 1 THEN SetOwn(r2, Atom("status"), kS, AtomStr(Atom("fulfilled")), 0.0); SetOwn(r2, Atom("value"), pK[r1], pI[r1], pR[r1])
              ELSE SetOwn(r2, Atom("status"), kS, AtomStr(Atom("rejected")), 0.0); SetOwn(r2, Atom("reason"), pK[r1], pI[r1], pR[r1])
              END
            ELSIF st = 2 THEN IF ~bad THEN bad := TRUE; Push(pK[r1], pI[r1], pR[r1]); Settle(p, 2, sp - 1); Drop(1) END
            ELSE ArrPush(a, pK[r1], pI[r1], pR[r1])
            END
          ELSIF (x >= 0) & (id = nPAllSettled) THEN
            r2 := NewObj(oPlain, objectProto); ArrPush(a, kO, r2, 0.0);
            SetOwn(r2, Atom("status"), kS, AtomStr(Atom("fulfilled")), 0.0); SetOwn(r2, Atom("value"), pK[x], pI[x], pR[x])
          ELSIF x >= 0 THEN ArrPush(a, pK[x], pI[x], pR[x])
          ELSE ArrPush(a, kU, 0, 0.0)
          END
        END
      END;
      IF id = nPRace THEN IF oLen[a] > 0 THEN x := ArrGet(a, 0); IF x >= 0 THEN Push(pK[x], pI[x], pR[x]); Settle(p, 1, sp - 1); Drop(1) END END
      ELSIF ~bad & ~pend THEN Dup(sp - 1); Settle(p, 1, sp - 1); Drop(1)
      END;
      Ret(base, kO, p, 0.0)
    ELSE Ret(base, kU, 0, 0.0)
    END
  END PromiseNative;

  PROCEDURE AwaitTop;   (* await: the value on top, a promise: its value now (or it throws) *)
    VAR p, x, st: INTEGER;
  BEGIN
    IF IsPromise(sk[sp - 1], si[sp - 1]) THEN
      p := si[sp - 1]; IF IntOf0(p, aPState) = 0 THEN Drain END;   (* still waiting: the jobs before it may settle it *)
      st := IntOf0(p, aPState); x := FindOwn(p, aPValue);
      IF st = 1 THEN sk[sp - 1] := pK[x]; si[sp - 1] := pI[x]; sr[sp - 1] := pR[x]
      ELSIF st = 2 THEN rk := pK[x]; ri := pI[x]; rr := pR[x]; ctl := cThrow; sk[sp - 1] := kU
      ELSE sk[sp - 1] := kU; awaitMiss := TRUE
      END
    END
  END AwaitTop;

  PROCEDURE AsyncResult;   (* the end of an async function: its result on top becomes a promise (or the error it threw) *)
    VAR p: INTEGER;
  BEGIN
    IF ctl = cThrow THEN
      ctl := cNone; p := NewPromise(); Push(rk, ri, rr); rk := kU; Settle(p, 2, sp - 1); Drop(1); Collapse(1); si[sp - 1] := p
    ELSIF ~IsPromise(sk[sp - 1], si[sp - 1]) THEN p := NewPromise(); Settle(p, 1, sp - 2); Collapse(1)
    END
  END AsyncResult;

  PROCEDURE SetterKey(key: INTEGER): INTEGER;   (* "#s name": where the setter of name is kept *)
    VAR b: ARRAY 64 OF CHAR; n, k: INTEGER;
  BEGIN
    b[0] := "#"; b[1] := "s"; b[2] := " "; n := 3; k := 0;
    IF key >= 0 THEN WHILE (k < atLen[key]) & (n < 63) DO b[n] := atC[atOff[key] + k]; INC(n); INC(k) END END
    RETURN AtomOf(b, 0, n)
  END SetterKey;

  PROCEDURE FindVal(o, key: INTEGER): INTEGER;   (* the object in o.key along the prototypes (-1 when it is not an object) *)
    VAR p, r: INTEGER;
  BEGIN r := -1; p := Find(o, key); IF (p >= 0) & (pK[p] = kO) THEN r := pI[p] END
    RETURN r
  END FindVal;

  PROCEDURE AccKind(k, i: INTEGER): INTEGER;   (* 2 a getter, 3 a setter, else 0 *)
    VAR r: INTEGER;
  BEGIN
    r := 0; IF (k = kO) & (i >= 0) & (oK[i] = oFun) & (oNode[i] >= 0) & (nD[oNode[i]] >= 2) THEN r := nD[oNode[i]] END
    RETURN r
  END AccKind;

  PROCEDURE PutVal(o, key, at: INTEGER);   (* o.key := the value at at; a getter or a setter goes where they are looked for *)
    VAR kind, p: INTEGER;
  BEGIN
    kind := AccKind(sk[at], si[at]);
    IF kind = 3 THEN
      accessors := TRUE; SetOwn(o, SetterKey(key), kO, si[at], 0.0);
      p := FindOwn(o, key); IF ~((p >= 0) & (AccKind(pK[p], pI[p]) = 2)) THEN SetOwn(o, key, kO, si[at], 0.0) END
    ELSE IF kind = 2 THEN accessors := TRUE END; SetOwn(o, key, sk[at], si[at], sr[at])
    END
  END PutVal;

  PROCEDURE NativeMore(id, base, argc: INTEGER);   (* RegExp, Symbol, Object.create ..., Array.from, Array.of *)
    VAR o, s, f, k, r, p, n, j, d, ln: INTEGER; g: BOOLEAN;
  BEGIN
    IF id = nRegExp THEN
      f := AtomStr(0);
      IF (argc > 0) & IsRx(base + 2) THEN RxOf(si[base + 2], s, f, g) ELSIF (argc > 0) & (sk[base + 2] # kU) THEN s := ToStr(base + 2) ELSE s := AtomStr(0) END;
      IF (argc > 1) & (sk[base + 3] # kU) THEN f := ToStr(base + 3) END;
      PushS(s); PushS(f); o := NewRx(s, f); Ret(base, kO, o, 0.0)
    ELSIF id = nRxStr THEN s := ToStr(base + 1); Ret(base, kS, s, 0.0)
    ELSIF id = nSymbol THEN
      n := 0; AddStr(tb, n, "@@"); INC(seed); AddInt(tb, n, seed MOD 100000);
      IF argc > 0 THEN AddCh(tb, n, ":"); s := ToStr(base + 2); AddS(tb, n, s, 0, -1) END;
      s := NewStr(tb, n); Ret(base, kS, s, 0.0)
    ELSIF id = nCreate THEN
      IF (argc > 0) & (sk[base + 2] = kO) THEN p := si[base + 2] ELSE p := -1 END; o := NewObj(oPlain, p); Ret(base, kO, o, 0.0)
    ELSIF id = nDefProp THEN
      IF (argc > 2) & (sk[base + 2] = kO) & (sk[base + 4] = kO) THEN
        o := si[base + 2]; k := KeyOf(base + 2, base + 3); d := si[base + 4];
        p := FindOwn(d, Atom("value")); IF p >= 0 THEN SetOwn(o, k, pK[p], pI[p], pR[p]) END;
        p := FindOwn(d, Atom("get"));
        IF (p >= 0) & (pK[p] = kO) & (oK[pI[p]] = oFun) & (oNode[pI[p]] >= 0) THEN nD[oNode[pI[p]]] := 2; Push(pK[p], pI[p], 0.0); PutVal(o, k, sp - 1); Drop(1) END;
        p := FindOwn(d, Atom("set"));
        IF (p >= 0) & (pK[p] = kO) & (oK[pI[p]] = oFun) & (oNode[pI[p]] >= 0) THEN nD[oNode[pI[p]]] := 3; Push(pK[p], pI[p], 0.0); PutVal(o, k, sp - 1); Drop(1) END
      END;
      IF argc > 0 THEN Ret(base, sk[base + 2], si[base + 2], sr[base + 2]) ELSE Ret(base, kU, 0, 0.0) END
    ELSIF id = nFreeze THEN IF argc > 0 THEN Ret(base, sk[base + 2], si[base + 2], sr[base + 2]) ELSE Ret(base, kU, 0, 0.0) END
    ELSIF id = nGetProto THEN
      IF (argc > 0) & (sk[base + 2] = kO) & (oProto[si[base + 2]] >= 0) THEN Ret(base, kO, oProto[si[base + 2]], 0.0) ELSE Ret(base, kNull, 0, 0.0) END
    ELSIF id = nArrOf THEN
      r := NewArr(); PushO(r); FOR j := 0 TO argc - 1 DO ArrPush(r, sk[base + 2 + j], si[base + 2 + j], sr[base + 2 + j]) END; Ret(base, kO, r, 0.0)
    ELSIF id = nFrom THEN
      r := NewArr(); PushO(r);
      IF argc > 0 THEN
        Iterable(base + 2);
        IF (sk[base + 2] = kO) & (oK[si[base + 2]] = oArr) THEN
          o := si[base + 2]; FOR j := 0 TO oLen[o] - 1 DO p := ArrGet(o, j); IF p >= 0 THEN ArrPush(r, pK[p], pI[p], pR[p]) ELSE ArrPush(r, kU, 0, 0.0) END END
        ELSIF sk[base + 2] = kS THEN
          s := si[base + 2]; j := 0; WHILE j < SLen(s) DO k := CharAt(s, j); ArrPush(r, kS, k, 0.0); j := j + SLen(k) END
        ELSIF sk[base + 2] = kO THEN
          GetMember(base + 2, aLength); ln := 0; IF sk[sp - 1] = kI THEN ln := si[sp - 1] END; Drop(1);
          FOR j := 0 TO ln - 1 DO PushI(j); k := KeyOf(base + 2, sp - 1); Drop(1); GetMember(base + 2, k); ArrPush(r, sk[sp - 1], si[sp - 1], sr[sp - 1]); Drop(1) END
        END;
        IF (argc > 1) & Callable(sk[base + 3], si[base + 3]) THEN
          FOR j := 0 TO oLen[r] - 1 DO
            p := ArrGet(r, j); Dup(base + 3); PushU; IF p >= 0 THEN Push(pK[p], pI[p], pR[p]) ELSE PushU END; PushI(j); callP(2);
            SetOwn(r, -j - 1, sk[sp - 1], si[sp - 1], sr[sp - 1]); Drop(1)
          END
        END
      END;
      Ret(base, kO, r, 0.0)
    ELSE Ret(base, kU, 0, 0.0)
    END
  END NativeMore;

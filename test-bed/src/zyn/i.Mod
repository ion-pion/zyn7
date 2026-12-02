
  (* ---------- taking values apart (patterns) ---------- *)


  PROCEDURE RunFields(f: INTEGER);   (* the fields of the class f (written x = ...), on this *)
    VAR p, m, key, x: INTEGER;
  BEGIN
    p := FindOwn(f, aFields);
    IF (p >= 0) & (pK[p] = kI) THEN
      x := pI[p]; m := nB[x];
      WHILE (m >= 0) & (ctl = cNone) & ~err DO
        IF nD[m] = 2 THEN
          Push(thisK, thisI, 0.0);
          IF nC[m] = 1 THEN evalP(nB[m]); key := KeyOf(sp - 1, sp - 1); Drop(1) ELSE key := nI[m] END;
          IF nA[m] >= 0 THEN evalP(nA[m]) ELSE PushU END;
          SetMember(sp - 2, key, sp - 1); Drop(2)
        END;
        m := nNext[m]
      END
    END
  END RunFields;

  PROCEDURE ClassEval(x: INTEGER);   (* class: its constructor, pushed *)
    VAR e, old, f, pr, pk, pi, m, key, o, base, pp, ok, oi, any: INTEGER;
  BEGIN
    base := sp; old := env;
    e := NewObj(oScope, env); PushO(e); env := e;
    pk := kU; pi := 0; pp := objectProto;
    IF nA[x] >= 0 THEN
      evalP(nA[x]); pk := sk[sp - 1]; pi := si[sp - 1];
      SetOwn(e, aSuperV, pk, pi, 0.0);
      IF (pk = kO) & (oK[pi] = oFun) THEN GetMember(sp - 1, aPrototype); IF sk[sp - 1] = kO THEN pp := si[sp - 1] END; Drop(1)
      ELSIF (pk = kF) & ((pi = nError) OR (pi >= 30) & (pi <= 33)) THEN pp := errorProto
      ELSIF pk = kNull THEN pp := -1
      END
    END;
    IF nC[x] >= 0 THEN f := NewFun(nC[x])
    ELSIF (pk = kO) & (oK[pi] = oFun) THEN f := NewObj(oFun, functionProto); oNode[f] := oNode[pi]; oEnv[f] := oEnv[pi]   (* the parent's constructor *)
    ELSE f := NewFun(nD[x])
    END;
    PushO(f);
    pr := NewObj(oPlain, pp); PushO(pr); SetOwn(f, aPrototype, kO, pr, 0.0); SetOwn(pr, aConstructor, kO, f, 0.0);
    IF (pk = kO) & (oK[pi] = oFun) THEN oProto[f] := pi END;   (* the static ones are inherited *)
    SetOwn(e, aClassV, kO, f, 0.0); IF nI[x] >= 0 THEN SetOwn(e, nI[x], kO, f, 0.0) END;
    any := 0; m := nB[x]; WHILE m >= 0 DO IF nD[m] = 2 THEN any := 1 END; m := nNext[m] END;
    IF any = 1 THEN IF nA[x] >= 0 THEN SetOwn(f, aFields, kI, x, 1.0) ELSE SetOwn(f, aFields, kI, x, 0.0) END END;
    m := nB[x]; ok := thisK; oi := thisI;
    WHILE (m >= 0) & (ctl # cThrow) & ~err DO
      IF nC[m] = 1 THEN evalP(nB[m]); key := KeyOf(sp - 1, sp - 1); Drop(1) ELSE key := nI[m] END;
      IF nD[m] <= 1 THEN
        o := NewFun(nA[m]); PushO(o);
        IF nD[m] = 1 THEN PutVal(f, key, sp - 1) ELSE PutVal(pr, key, sp - 1) END; Drop(1)
      ELSIF nD[m] = 3 THEN   (* a static field: this is the class *)
        thisK := kO; thisI := f; IF nA[m] >= 0 THEN evalP(nA[m]) ELSE PushU END; thisK := ok; thisI := oi;
        SetOwn(f, key, sk[sp - 1], si[sp - 1], sr[sp - 1]); Drop(1)
      END;
      m := nNext[m]
    END;
    env := old; sp := base; PushO(f)
  END ClassEval;

  PROCEDURE Bind(x, at: INTEGER; decl: BOOLEAN);   (* the pattern x gets the value at the stack place at *)
    VAR e, k, p, o, r, j: INTEGER;
  BEGIN
    IF (x < 0) OR err OR (ctl = cThrow) THEN
    ELSIF nK[x] = eName THEN IF decl THEN SetOwn(env, nI[x], sk[at], si[at], sr[at]) ELSE AssignVar(nI[x], at) END
    ELSIF nK[x] = eMem THEN evalP(nA[x]); SetMember(sp - 1, nI[x], at); Drop(1)
    ELSIF nK[x] = eIdx THEN evalP(nA[x]); evalP(nB[x]); k := KeyOf(sp - 2, sp - 1); SetMember(sp - 2, k, at); Drop(2)
    ELSIF nK[x] = eObj THEN
      e := nA[x];
      WHILE (e >= 0) & (ctl # cThrow) & ~err DO
        IF nD[e] = 2 THEN   (* ...rest: the keys not named *)
          o := NewObj(oPlain, objectProto); PushO(o);
          IF sk[at] = kO THEN
            p := oFirst[si[at]];
            WHILE p >= 0 DO
              r := nA[x]; k := 0; WHILE (r >= 0) & (r # e) DO IF nI[r] = pKey[p] THEN k := 1 END; r := nNext[r] END;
              IF k = 0 THEN SetOwn(o, pKey[p], pK[p], pI[p], pR[p]) END; p := pNext[p]
            END
          END;
          Bind(nA[e], sp - 1, decl); Drop(1)
        ELSE
          GetMember(at, nI[e]);
          IF (sk[sp - 1] = kU) & (nB[e] >= 0) THEN Drop(1); evalP(nB[e]) END;
          Bind(nA[e], sp - 1, decl); Drop(1)
        END;
        e := nNext[e]
      END
    ELSIF nK[x] = eArr THEN
      e := nA[x]; j := 0;
      WHILE (e >= 0) & (ctl # cThrow) & ~err DO
        IF nK[e] = eSpread THEN
          o := NewArr(); PushO(o);
          IF (sk[at] = kO) & (oK[si[at]] = oArr) THEN
            WHILE j < oLen[si[at]] DO p := ArrGet(si[at], j); IF p >= 0 THEN ArrPush(o, pK[p], pI[p], pR[p]) ELSE INC(oLen[o]) END; INC(j) END
          END;
          Bind(nA[e], sp - 1, decl); Drop(1)
        ELSIF nK[e] # eHole THEN
          IF (sk[at] = kO) & (oK[si[at]] = oArr) THEN p := ArrGet(si[at], j); IF p >= 0 THEN Push(pK[p], pI[p], pR[p]) ELSE PushU END
          ELSIF sk[at] = kS THEN IF j < SLen(si[at]) THEN PushS(CharAt(si[at], j)) ELSE PushU END
          ELSE PushU
          END;
          IF (sk[sp - 1] = kU) & (nB[e] >= 0) THEN Drop(1); evalP(nB[e]) END;
          Bind(nA[e], sp - 1, decl); Drop(1)
        END;
        INC(j); e := nNext[e]
      END
    END
  END Bind;

  (* ---------- calling a function ---------- *)

  PROCEDURE CallNow(argc: INTEGER);   (* [fn][this][args] on top -> the result in the place of fn *)
    VAR base, f, nd, e, p, k, j, r, s: INTEGER; b: ARRAY 80 OF CHAR;
  BEGIN
    base := sp - argc - 2;
    IF err THEN sp := base; PushU
    ELSIF sk[base] = kF THEN Native(si[base], base, argc)
    ELSIF (sk[base] = kO) & (oK[si[base]] = oFun) & (oNode[si[base]] < 0) THEN   (* resolve / reject of a promise *)
      f := si[base]; IF argc > 0 THEN Dup(base + 2) ELSE PushU END;
      IF oNode[f] = -2 THEN Settle(oEnv[f], 1, sp - 1) ELSE Settle(oEnv[f], 2, sp - 1) END;
      sp := base; PushU
    ELSIF (sk[base] = kO) & (oK[si[base]] = oFun) THEN
      f := si[base]; nd := oNode[f];
      IF fp >= MF - 1 THEN ThrowErr("RangeError", "Maximum call stack size exceeded", "", ""); sp := base; PushU
      ELSE
        fEnv[fp] := env; fThisK[fp] := thisK; fThisI[fp] := thisI; INC(fp);
        e := NewObj(oScope, oEnv[f]); env := e;
        IF nC[nd] = 1 THEN thisK := oTK[f]; thisI := oTI[f] ELSE thisK := sk[base + 1]; thisI := si[base + 1] END;
        p := nA[nd]; k := 0;
        WHILE (p >= 0) & (ctl # cThrow) & ~err DO
          IF nD[p] = 1 THEN   (* ...rest *)
            r := NewArr(); PushO(r); FOR j := k TO argc - 1 DO ArrPush(r, sk[base + 2 + j], si[base + 2 + j], sr[base + 2 + j]) END
          ELSIF (k < argc) & (sk[base + 2 + k] # kU) THEN Dup(base + 2 + k)
          ELSIF nA[p] >= 0 THEN evalP(nA[p])
          ELSE PushU
          END;
          Bind(nB[p], sp - 1, TRUE); Drop(1);
          INC(k); p := nNext[p]
        END;
        IF ctl # cThrow THEN
          r := NewArr(); PushO(r); FOR j := 0 TO argc - 1 DO ArrPush(r, sk[base + 2 + j], si[base + 2 + j], sr[base + 2 + j]) END;
          IF FindOwn(env, Atom("arguments")) < 0 THEN SetOwn(env, Atom("arguments"), kO, r, 0.0) END; Drop(1);
          Hoist(nB[nd], TRUE);
          p := FindOwn(f, aFields); r := 0;
          IF p >= 0 THEN IF pR[p] = 0.0 THEN r := 1 ELSIF nC[pI[p]] < 0 THEN r := 2 END END;
          IF r = 1 THEN RunFields(f) END;   (* a class: its fields first *)
          s := nB[nd]; WHILE (s >= 0) & (ctl = cNone) & ~err DO evalP(s); s := nNext[s] END;
          IF (r = 2) & (ctl # cThrow) THEN RunFields(f) END   (* derived, no constructor of its own: after the parent's *)
        END;
        DEC(fp); env := fEnv[fp]; thisK := fThisK[fp]; thisI := fThisI[fp];
        sp := base;
        IF ctl = cRet THEN Push(rk, ri, rr); ctl := cNone; rk := kU
        ELSE IF ctl # cThrow THEN ctl := cNone END; PushU
        END;
        IF nD[nd] = 1 THEN AsyncResult END   (* async: a promise *)
      END
    ELSE
      b := "is not a function"; ThrowErr("TypeError", "this value ", b, ""); sp := base; PushU
    END
  END CallNow;

  (* ---------- the evaluator ---------- *)

  PROCEDURE LoopCtl(VAR stop: BOOLEAN);   (* after a body of a loop *)
  BEGIN
    INC(steps); IF steps > maxSteps THEN ThrowErr("RangeError", "the script runs too long", "", "") END;
    IF ctl = cBreak THEN ctl := cNone; stop := TRUE ELSIF ctl = cCont THEN ctl := cNone ELSIF (ctl # cNone) OR err THEN stop := TRUE END
  END LoopCtl;

  PROCEDURE Eval(x: INTEGER);   (* an expression: its value pushed; a statement: nothing *)
    VAR k, o, e, a, b, op, key, cnt, base, old, j, p, n, s, t, tk, ti: INTEGER; stop, tr, skip: BOOLEAN; nm: ARRAY 80 OF CHAR; rt: REAL;
  BEGIN
    k := nK[x];
    IF err THEN IF k < sVar THEN PushU END
    ELSIF k = eNum THEN IF nD[x] = 1 THEN PushR(nR[x]) ELSE PushI(nI[x]) END
    ELSIF k = eStr THEN
      IF nD[x] = 2 THEN RxLiteral(nI[x]) ELSE PushS(AtomStr(nI[x])) END
    ELSIF k = eClass THEN ClassEval(x)
    ELSIF k = eSuper THEN   (* super.x: on the parent's prototype *)
      p := LookupVar(aSuperV); IF p >= 0 THEN Push(pK[p], pI[p], pR[p]); GetMember(sp - 1, aPrototype); Collapse(1) ELSE PushU END
    ELSIF k = eTrue THEN PushB(TRUE) ELSIF k = eFalse THEN PushB(FALSE) ELSIF k = eNull THEN Push(kNull, 0, 0.0) ELSIF k = eUndef THEN PushU
    ELSIF k = eThis THEN Push(thisK, thisI, 0.0)
    ELSIF k = eName THEN
      p := LookupVar(nI[x]);
      IF p >= 0 THEN Push(pK[p], pI[p], pR[p]) ELSE KeyName(nI[x], nm); ThrowErr("ReferenceError", nm, " is not defined", ""); PushU END
    ELSIF k = eArr THEN
      o := NewArr(); PushO(o); e := nA[x];
      WHILE (e >= 0) & (ctl # cThrow) DO
        IF nK[e] = eHole THEN INC(oLen[o])
        ELSIF nK[e] = eSpread THEN
          evalP(nA[e]); Iterable(sp - 1);
          IF (sk[sp - 1] = kO) & (oK[si[sp - 1]] = oArr) THEN
            b := si[sp - 1]; FOR j := 0 TO oLen[b] - 1 DO p := ArrGet(b, j); IF p >= 0 THEN ArrPush(o, pK[p], pI[p], pR[p]) ELSE INC(oLen[o]) END END
          ELSIF sk[sp - 1] = kS THEN
            b := si[sp - 1]; j := 0; WHILE j < SLen(b) DO s := CharAt(b, j); ArrPush(o, kS, s, 0.0); j := j + SLen(s) END
          END;
          Drop(1)
        ELSE evalP(e); ArrPush(o, sk[sp - 1], si[sp - 1], sr[sp - 1]); Drop(1)
        END;
        e := nNext[e]
      END
    ELSIF k = eObj THEN
      o := NewObj(oPlain, objectProto); PushO(o); e := nA[x];
      WHILE (e >= 0) & (ctl # cThrow) DO
        IF nD[e] = 2 THEN
          evalP(nA[e]);
          IF sk[sp - 1] = kO THEN p := oFirst[si[sp - 1]]; WHILE p >= 0 DO SetOwn(o, pKey[p], pK[p], pI[p], pR[p]); p := pNext[p] END END;
          Drop(1)
        ELSIF nD[e] = 1 THEN evalP(nB[e]); key := KeyOf(sp - 2, sp - 1); evalP(nA[e]); PutVal(o, key, sp - 1); Drop(2)
        ELSE evalP(nA[e]); PutVal(o, nI[e], sp - 1); Drop(1)
        END;
        e := nNext[e]
      END
    ELSIF k = eFunc THEN o := NewFun(x); PushO(o)
    ELSIF k = eTmpl THEN
      e := nA[x]; cnt := 0; base := sp;
      WHILE (e >= 0) & (ctl # cThrow) DO evalP(e); INC(cnt); e := nNext[e] END;
      n := 0; FOR j := base TO sp - 1 DO AddVal(tb, n, sk[j], si[j], sr[j], FALSE, FALSE, 0) END;
      s := NewStr(tb, n); sp := base; PushS(s)
    ELSIF k = eSeq THEN evalP(nA[x]); Drop(1); evalP(nB[x])
    ELSIF k = eCond THEN
      evalP(nA[x]); tr := Truthy(sk[sp - 1], si[sp - 1], sr[sp - 1]); Drop(1);
      IF tr THEN evalP(nB[x]) ELSE evalP(nC[x]) END
    ELSIF k = eLog THEN
      evalP(nA[x]); op := nI[x];
      tr := Truthy(sk[sp - 1], si[sp - 1], sr[sp - 1]);
      IF (op = opAnd) & tr OR (op = opOr) & ~tr OR (op = opNullish) & ((sk[sp - 1] = kU) OR (sk[sp - 1] = kNull)) THEN Drop(1); evalP(nB[x]) END
    ELSIF k = eBin THEN
      evalP(nA[x]); evalP(nB[x]); op := nI[x];
      IF op = opIn THEN
        IF sk[sp - 1] # kO THEN ThrowErr("TypeError", "Cannot use 'in' operator here", "", ""); Drop(2); PushU
        ELSE key := KeyOf(sp - 1, sp - 2); o := si[sp - 1];
          IF (oK[o] = oArr) & (key < 0) THEN p := ArrGet(o, -key - 1) ELSIF (oK[o] = oArr) & (key = aLength) THEN p := 0 ELSE p := Find(o, key) END;
          Drop(2); PushB(p >= 0)
        END
      ELSIF op = opInst THEN
        tr := FALSE;
        IF (sk[sp - 1] = kF) & (si[sp - 1] = nArray) THEN tr := (sk[sp - 2] = kO) & (oK[si[sp - 2]] = oArr)
        ELSIF (sk[sp - 1] = kF) & ((si[sp - 1] = nError) OR (si[sp - 1] >= 30) & (si[sp - 1] <= 33)) THEN
          tr := (sk[sp - 2] = kO) & (oK[si[sp - 2]] = oErr);
          IF ~tr & (sk[sp - 2] = kO) THEN o := oProto[si[sp - 2]]; j := 0; WHILE (o >= 0) & ~tr & (j < 100) DO IF o = errorProto THEN tr := TRUE END; o := oProto[o]; INC(j) END END
        ELSIF (sk[sp - 1] = kF) & (si[sp - 1] = nObject) THEN tr := sk[sp - 2] = kO
        ELSIF (sk[sp - 1] = kF) & (si[sp - 1] = nPromise) THEN tr := IsPromise(sk[sp - 2], si[sp - 2])
        ELSIF (sk[sp - 1] = kF) & ((si[sp - 1] = nMap) OR (si[sp - 1] = nSet)) THEN
          tr := (sk[sp - 2] = kO) & ((si[sp - 1] = nMap) & (oProto[si[sp - 2]] = mapProto) OR (si[sp - 1] = nSet) & (oProto[si[sp - 2]] = setProto))
        ELSIF (sk[sp - 1] = kF) & (si[sp - 1] = nRegExp) THEN tr := IsRx(sp - 2)
        ELSIF (sk[sp - 1] = kO) & (oK[si[sp - 1]] = oFun) & (sk[sp - 2] = kO) THEN
          GetMember(sp - 1, aPrototype); b := si[sp - 1]; Drop(1);
          o := oProto[si[sp - 2]]; j := 0; WHILE (o >= 0) & ~tr & (j < 100) DO IF o = b THEN tr := TRUE END; o := oProto[o]; INC(j) END
        END;
        Drop(2); PushB(tr)
      ELSE Arith(op)
      END
    ELSIF k = eUn THEN
      op := nI[x]; a := nA[x];
      IF (op = opTypeof) & (nK[a] = eName) & (LookupVar(nI[a]) < 0) THEN PushS(AtomStr(Atom("undefined")))
      ELSIF op = opDelete THEN
        IF (nK[a] = eMem) OR (nK[a] = eIdx) THEN
          evalP(nA[a]); IF nK[a] = eMem THEN key := nI[a] ELSE evalP(nB[a]); key := KeyOf(sp - 2, sp - 1); Drop(1) END;
          IF sk[sp - 1] = kO THEN DelOwn(si[sp - 1], key) END; Drop(1)
        END;
        PushB(TRUE)
      ELSE
        evalP(a); j := sp - 1;
        IF op = opNot THEN tr := Truthy(sk[j], si[j], sr[j]); Drop(1); PushB(~tr)
        ELSIF op = opTypeof THEN s := AtomStr(TypeAtom(sk[j], si[j])); Drop(1); PushS(s)
        ELSIF op = opVoid THEN Drop(1); PushU
        ELSIF op = opAwait THEN AwaitTop
        ELSIF op = opBnot THEN o := ToInt32(sk[j], si[j], sr[j]); Drop(1); PushI(-o - 1)
        ELSE
          ToNum(sk[j], si[j], sr[j], o, b, rt); Drop(1);   
          IF op = opPlus THEN Push(o, b, rt)
          ELSIF o = kI THEN IF b = -2147483647 - 1 THEN PushR(-FLT(b)) ELSE PushI(-b) END
          ELSIF o = kR THEN PushR(-rt) ELSIF o = kInf THEN Push(kInf, -b, 0.0) ELSE Push(o, b, rt)
          END
        END
      END
    ELSIF (k = eAsg) OR (k = eUpd) THEN
      a := nA[x]; op := nI[x];
      IF (k = eAsg) & (op = 0) & (nD[a] = 1) THEN evalP(nB[x]); Bind(a, sp - 1, FALSE)
      ELSIF (nK[a] # eName) & (nK[a] # eMem) & (nK[a] # eIdx) THEN SynErr("an assignment to something that cannot be assigned"); PushU
      ELSE
        base := sp; key := 0;
        IF nK[a] = eMem THEN evalP(nA[a]); key := nI[a]
        ELSIF nK[a] = eIdx THEN evalP(nA[a]); evalP(nB[a]); key := KeyOf(sp - 2, sp - 1); Drop(1)
        END;
        IF (k = eAsg) & (op = 0) THEN evalP(nB[x])
        ELSE
          IF nK[a] = eName THEN
            p := LookupVar(nI[a]); IF p >= 0 THEN Push(pK[p], pI[p], pR[p]) ELSE KeyName(nI[a], nm); ThrowErr("ReferenceError", nm, " is not defined", ""); PushU END
          ELSE GetMember(base, key)
          END;
          IF k = eUpd THEN
            ToNum(sk[sp - 1], si[sp - 1], sr[sp - 1], o, b, rt); Drop(1); Push(o, b, rt); Dup(sp - 1);
            PushI(op); Arith(opAdd)
          ELSIF (op = opAnd) OR (op = opOr) OR (op = opNullish) THEN
            tr := Truthy(sk[sp - 1], si[sp - 1], sr[sp - 1]);
            IF (op = opAnd) & tr OR (op = opOr) & ~tr OR (op = opNullish) & ((sk[sp - 1] = kU) OR (sk[sp - 1] = kNull)) THEN Drop(1); evalP(nB[x]) END
          ELSE evalP(nB[x]); Arith(op)
          END
        END;
        IF ctl # cThrow THEN
          IF nK[a] = eName THEN AssignVar(nI[a], sp - 1) ELSE SetMember(base, key, sp - 1) END
        END;
        IF (k = eUpd) & (nC[x] # 1) THEN   (* x++: the old value *)
          sk[sp - 1] := sk[sp - 2]; si[sp - 1] := si[sp - 2]; sr[sp - 1] := sr[sp - 2]
        END;
        IF k = eUpd THEN Collapse(1) END;
        Collapse(sp - 1 - base)
      END
    ELSIF k = eMem THEN
      evalP(nA[x]);
      IF (nD[x] = 1) & ((sk[sp - 1] = kU) OR (sk[sp - 1] = kNull)) THEN sk[sp - 1] := kU
      ELSIF (nK[nA[x]] = eSuper) & (sk[sp - 1] = kO) & (AccKind(kO, FindVal(si[sp - 1], nI[x])) = 2) THEN   (* super.getter: on this *)
        o := FindVal(si[sp - 1], nI[x]); Drop(1); PushO(o); Push(thisK, thisI, 0.0); callP(0)
      ELSE GetMember(sp - 1, nI[x]); Collapse(1)
      END
    ELSIF k = eIdx THEN
      evalP(nA[x]);
      IF (nD[x] = 1) & ((sk[sp - 1] = kU) OR (sk[sp - 1] = kNull)) THEN sk[sp - 1] := kU
      ELSE evalP(nB[x]); key := KeyOf(sp - 2, sp - 1); GetMember(sp - 2, key); Collapse(2)
      END
    ELSIF (k = eCall) OR (k = eNew) THEN
      a := nA[x]; base := sp; o := -1; skip := FALSE;
      IF (k = eCall) & (nK[a] = eSuper) THEN   (* super(...): the parent's constructor, on this *)
        p := LookupVar(aSuperV); IF p >= 0 THEN Push(pK[p], pI[p], pR[p]) ELSE PushU END; Push(thisK, thisI, 0.0)
      ELSIF (k = eCall) & ((nK[a] = eMem) OR (nK[a] = eIdx)) THEN
        evalP(nA[a]);
        IF (nD[a] = 1) & ((sk[sp - 1] = kU) OR (sk[sp - 1] = kNull)) THEN PushU; skip := TRUE
        ELSE
          IF nK[a] = eMem THEN key := nI[a] ELSE evalP(nB[a]); key := KeyOf(sp - 2, sp - 1); Drop(1) END;
          GetMember(base, key)
        END;
        tk := sk[base]; ti := si[base]; rt := sr[base];   (* [obj][fn] -> [fn][obj] *)
        sk[base] := sk[base + 1]; si[base] := si[base + 1]; sr[base] := sr[base + 1];
        sk[base + 1] := tk; si[base + 1] := ti; sr[base + 1] := rt;
        IF nK[nA[a]] = eSuper THEN sk[base + 1] := thisK; si[base + 1] := thisI END   (* super.m(): this stays *)
      ELSE
        evalP(a);
        IF k = eNew THEN
          IF (sk[sp - 1] = kO) & (oK[si[sp - 1]] = oFun) THEN
            GetMember(sp - 1, aPrototype); b := sk[sp - 1]; j := si[sp - 1]; Drop(1);
            IF b = kO THEN o := NewObj(oPlain, j) ELSE o := NewObj(oPlain, objectProto) END; PushO(o)
          ELSE PushU
          END
        ELSE PushU
        END
      END;
      IF (ctl = cThrow) OR err OR skip THEN sp := base; PushU
      ELSIF (nD[x] = 1) & ((sk[base] = kU) OR (sk[base] = kNull)) THEN sp := base; PushU   (* f?.() *)
      ELSIF (sk[base] # kF) & ~((sk[base] = kO) & (oK[si[base]] = oFun)) THEN
        NodeName(a, nm); ThrowErr("TypeError", nm, " is not a function", ""); sp := base; PushU
      ELSE
        cnt := 0; e := nB[x];
        WHILE (e >= 0) & (ctl # cThrow) & ~err DO
          IF nK[e] = eSpread THEN
            evalP(nA[e]); Iterable(sp - 1);
            IF (sk[sp - 1] = kO) & (oK[si[sp - 1]] = oArr) THEN
              b := si[sp - 1]; Drop(1); FOR j := 0 TO oLen[b] - 1 DO p := ArrGet(b, j); IF p >= 0 THEN Push(pK[p], pI[p], pR[p]) ELSE PushU END; INC(cnt) END
            ELSE INC(cnt)
            END
          ELSE evalP(e); INC(cnt)
          END;
          e := nNext[e]
        END;
        IF ctl = cThrow THEN sp := base; PushU
        ELSE
          callP(cnt);
          IF (k = eNew) & (o >= 0) & (sk[sp - 1] # kO) THEN sk[sp - 1] := kO; si[sp - 1] := o END;
          IF (k = eCall) & (nK[a] = eSuper) & (ctl = cNone) THEN   (* after super(): the fields of this class *)
            sk[sp - 1] := kU; p := LookupVar(aClassV); IF (p >= 0) & (pK[p] = kO) THEN RunFields(pI[p]) END
          END
        END
      END
    (* ---- statements ---- *)
    ELSIF k = sExpr THEN evalP(nA[x]); Drop(1)
    ELSIF k = sVar THEN
      e := nA[x];
      WHILE (e >= 0) & (ctl # cThrow) & ~err DO
        IF nA[e] >= 0 THEN evalP(nA[e]); Bind(nB[e], sp - 1, nI[x] > 0); Drop(1)
        ELSIF nI[x] > 0 THEN PushU; Bind(nB[e], sp - 1, TRUE); Drop(1)
        END;
        e := nNext[e]
      END
    ELSIF k = sBlock THEN
      old := env; IF nC[x] = 1 THEN env := NewObj(oScope, old) END;
      e := nA[x]; WHILE (e >= 0) & (ctl = cNone) & ~err DO evalP(e); e := nNext[e] END;
      env := old
    ELSIF k = sIf THEN
      evalP(nA[x]); tr := Truthy(sk[sp - 1], si[sp - 1], sr[sp - 1]); Drop(1);
      IF tr THEN evalP(nB[x]) ELSIF nC[x] >= 0 THEN evalP(nC[x]) END
    ELSIF k = sWhile THEN
      stop := FALSE;
      WHILE ~stop DO
        evalP(nA[x]); tr := Truthy(sk[sp - 1], si[sp - 1], sr[sp - 1]); Drop(1);
        IF ~tr OR (ctl # cNone) THEN stop := TRUE ELSE evalP(nB[x]); LoopCtl(stop) END
      END
    ELSIF k = sDo THEN
      stop := FALSE;
      WHILE ~stop DO
        evalP(nB[x]); LoopCtl(stop);
        IF ~stop THEN evalP(nA[x]); tr := Truthy(sk[sp - 1], si[sp - 1], sr[sp - 1]); Drop(1); IF ~tr OR (ctl # cNone) THEN stop := TRUE END END
      END
    ELSIF k = sFor THEN
      old := env; IF nI[x] = 1 THEN env := NewObj(oScope, old) END;
      IF nA[x] >= 0 THEN evalP(nA[x]) END;
      stop := ctl # cNone;
      WHILE ~stop DO
        IF nB[x] >= 0 THEN evalP(nB[x]); tr := Truthy(sk[sp - 1], si[sp - 1], sr[sp - 1]); Drop(1) ELSE tr := TRUE END;
        IF ~tr OR (ctl # cNone) THEN stop := TRUE
        ELSE
          evalP(nD[x]); LoopCtl(stop);
          IF ~stop THEN
            IF nI[x] = 1 THEN   (* let: a new set of the variables for the next turn *)
              e := NewObj(oScope, old); p := oFirst[env]; WHILE p >= 0 DO SetOwn(e, pKey[p], pK[p], pI[p], pR[p]); p := pNext[p] END; env := e
            END;
            IF nC[x] >= 0 THEN evalP(nC[x]); Drop(1) END;
            IF ctl # cNone THEN stop := TRUE END
          END
        END
      END;
      env := old
    ELSIF (k = sForIn) OR (k = sForOf) THEN
      old := env; t := sp; evalP(nB[x]); base := sp - 1; IF k = sForOf THEN Iterable(base) END;
      IF k = sForIn THEN   (* the keys, as an array *)
        o := NewArr(); PushO(o);
        IF sk[base] = kO THEN
          b := si[base];
          IF oK[b] = oArr THEN FOR j := 0 TO oLen[b] - 1 DO IF ArrGet(b, j) >= 0 THEN ArrPush(o, kS, AtomStr(AtomInt(j)), 0.0) END END
          ELSE p := oFirst[b]; WHILE p >= 0 DO IF pKey[p] >= 0 THEN ArrPush(o, kS, AtomStr(pKey[p]), 0.0) END; p := pNext[p] END
          END
        ELSIF sk[base] = kS THEN FOR j := 0 TO SLen(si[base]) - 1 DO ArrPush(o, kS, AtomStr(AtomInt(j)), 0.0) END
        END;
        base := sp - 1
      END;
      j := 0; stop := FALSE;
      WHILE ~stop DO
        IF (sk[base] = kO) & (oK[si[base]] = oArr) THEN
          IF j >= oLen[si[base]] THEN stop := TRUE ELSE p := ArrGet(si[base], j); IF p >= 0 THEN Push(pK[p], pI[p], pR[p]) ELSE PushU END; INC(j) END
        ELSIF sk[base] = kS THEN
          IF j >= SLen(si[base]) THEN stop := TRUE ELSE s := CharAt(si[base], j); PushS(s); j := j + SLen(s) END
        ELSE
          IF sk[base] # kO THEN IF (sk[base] = kU) OR (sk[base] = kNull) OR (k = sForOf) THEN IF k = sForOf THEN ThrowErr("TypeError", "the value is not iterable", "", "") END END END;
          stop := TRUE
        END;
        IF ~stop THEN
          IF nK[nA[x]] = sVar THEN
            IF nI[nA[x]] > 0 THEN env := NewObj(oScope, old) END;
            Bind(nB[nA[nA[x]]], sp - 1, nI[nA[x]] > 0)
          ELSE Bind(nA[x], sp - 1, FALSE)
          END;
          Drop(1);
          IF ctl = cNone THEN evalP(nC[x]) END; LoopCtl(stop);
          env := old
        END
      END;
      sp := t; env := old
    ELSIF k = sRet THEN
      IF nA[x] >= 0 THEN evalP(nA[x]) ELSE PushU END;
      IF ctl # cThrow THEN rk := sk[sp - 1]; ri := si[sp - 1]; rr := sr[sp - 1]; ctl := cRet END; Drop(1)
    ELSIF k = sBreak THEN ctl := cBreak
    ELSIF k = sCont THEN ctl := cCont
    ELSIF k = sThrow THEN
      evalP(nA[x]); IF ctl # cThrow THEN rk := sk[sp - 1]; ri := si[sp - 1]; rr := sr[sp - 1]; ctl := cThrow END; Drop(1)
    ELSIF k = sTry THEN
      base := sp; old := env; t := fp;
      e := nA[x]; WHILE (e >= 0) & (ctl = cNone) & ~err DO evalP(e); e := nNext[e] END;
      IF (ctl = cThrow) & (nB[x] = 1) & ~err THEN
        ctl := cNone; sp := base; env := old; fp := t;
        env := NewObj(oScope, old); IF nI[x] >= 0 THEN SetOwn(env, nI[x], rk, ri, rr) END; rk := kU;
        e := nC[x]; WHILE (e >= 0) & (ctl = cNone) & ~err DO evalP(e); e := nNext[e] END;
        env := old
      END;
      IF (nD[x] >= 0) & ~err THEN
        IF ctl = cThrow THEN sp := base; env := old END;
        Push(rk, ri, rr); j := ctl; ctl := cNone;
        e := nD[x]; WHILE (e >= 0) & (ctl = cNone) & ~err DO evalP(e); e := nNext[e] END;
        IF ctl = cNone THEN ctl := j; rk := sk[sp - 1]; ri := si[sp - 1]; rr := sr[sp - 1] END;
        Drop(1)
      END
    ELSIF k = sSwitch THEN
      evalP(nA[x]); base := sp - 1; e := nB[x]; a := -1; b := -1;
      WHILE (e >= 0) & (a < 0) & (ctl = cNone) DO
        IF nA[e] < 0 THEN b := e ELSE evalP(nA[e]); IF StrictEq(base, sp - 1) THEN a := e END; Drop(1) END;
        e := nNext[e]
      END;
      IF a < 0 THEN a := b END;
      WHILE (a >= 0) & (ctl = cNone) & ~err DO
        e := nB[a]; WHILE (e >= 0) & (ctl = cNone) & ~err DO evalP(e); e := nNext[e] END;
        a := nNext[a]
      END;
      IF ctl = cBreak THEN ctl := cNone END;
      sp := base
    ELSIF (k = sFunc) OR (k = sEmpty) OR (k = sDecl) THEN
    ELSE IF k < sVar THEN PushU END
    END
  END Eval;

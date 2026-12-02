
  (* ---------- throwing ---------- *)

  PROCEDURE ThrowErr(name: ARRAY OF CHAR; m1, m2, m3: ARRAY OF CHAR);   (* throw new NAME(m1 + m2 + m3) *)
    VAR o, s, n: INTEGER; b: ARRAY 400 OF CHAR;
  BEGIN
    IF ctl # cThrow THEN
      o := NewObj(oErr, errorProto); PushO(o);
      n := 0; AddStr(b, n, m1); AddStr(b, n, m2); AddStr(b, n, m3); s := NewStr(b, n);
      SetOwn(o, aMessage, kS, s, 0.0); SetOwn(o, aName, kS, AtomStr(Atom(name)), 0.0);
      Drop(1); rk := kO; ri := o; rr := 0.0; ctl := cThrow
    END
  END ThrowErr;

  PROCEDURE NodeName(x: INTEGER; VAR b: ARRAY OF CHAR);   (* a short name of an expression, for the messages *)
    VAR n: INTEGER;
  BEGIN
    n := 0;
    IF (x >= 0) & ((nK[x] = eName) OR (nK[x] = eMem)) THEN
      IF nK[x] = eMem THEN
        IF nK[nA[x]] = eName THEN AddKey(b, n, nI[nA[x]], FALSE); AddCh(b, n, ".") ELSIF nK[nA[x]] = eThis THEN AddStr(b, n, "this.") END
      END;
      AddKey(b, n, nI[x], FALSE)
    ELSE AddStr(b, n, "the expression")
    END;
    b[n] := 0X
  END NodeName;

  PROCEDURE KeyName(key: INTEGER; VAR b: ARRAY OF CHAR);
    VAR n: INTEGER;
  BEGIN n := 0; AddKey(b, n, key, FALSE); b[n] := 0X
  END KeyName;

  (* ---------- variables ---------- *)

  PROCEDURE LookupVar(a: INTEGER): INTEGER;   (* the property that holds the variable a, -1 *)
    VAR e, p: INTEGER;
  BEGIN
    e := env; p := -1;
    WHILE (p < 0) & (e >= 0) DO p := FindOwn(e, a); e := oProto[e] END
    RETURN p
  END LookupVar;

  PROCEDURE AssignVar(a, at: INTEGER);   (* a := the value at the stack place at *)
    VAR p: INTEGER;
  BEGIN
    p := LookupVar(a);
    IF p >= 0 THEN pK[p] := sk[at]; pI[p] := si[at]; pR[p] := sr[at] ELSE SetOwn(global, a, sk[at], si[at], sr[at]) END
  END AssignVar;

  PROCEDURE NewFun(n: INTEGER): INTEGER;   (* a closure of the function node n, here *)
    VAR f: INTEGER;
  BEGIN
    f := NewObj(oFun, functionProto); oNode[f] := n; oEnv[f] := env;
    IF nC[n] = 1 THEN oTK[f] := thisK; oTI[f] := thisI END
    RETURN f
  END NewFun;

  PROCEDURE PatNames(x: INTEGER);   (* var: every name of a pattern, declared (undefined) in env *)
    VAR e: INTEGER;
  BEGIN
    IF x >= 0 THEN
      IF nK[x] = eName THEN IF FindOwn(env, nI[x]) < 0 THEN SetOwn(env, nI[x], kU, 0, 0.0) END
      ELSIF (nK[x] = eObj) OR (nK[x] = eArr) THEN e := nA[x]; WHILE e >= 0 DO PatNames(nA[e]); e := nNext[e] END
      END
    END
  END PatNames;

  PROCEDURE Hoist(s: INTEGER; list: BOOLEAN);   (* var and function declarations, at the start of a function *)
    VAR d, f: INTEGER;
  BEGIN
    WHILE s >= 0 DO
      IF (nK[s] = sVar) & (nI[s] = 0) THEN d := nA[s]; WHILE d >= 0 DO PatNames(nB[d]); d := nNext[d] END
      ELSIF nK[s] = sFunc THEN f := NewFun(nA[s]); PushO(f); SetOwn(env, nI[s], kO, f, 0.0); Drop(1)
      ELSIF nK[s] = sBlock THEN Hoist(nA[s], TRUE)
      ELSIF nK[s] = sIf THEN Hoist(nB[s], FALSE); Hoist(nC[s], FALSE)
      ELSIF (nK[s] = sWhile) OR (nK[s] = sDo) THEN Hoist(nB[s], FALSE)
      ELSIF nK[s] = sFor THEN Hoist(nA[s], FALSE); Hoist(nD[s], FALSE)
      ELSIF (nK[s] = sForIn) OR (nK[s] = sForOf) THEN Hoist(nA[s], FALSE); Hoist(nC[s], FALSE)
      ELSIF nK[s] = sTry THEN Hoist(nA[s], TRUE); Hoist(nC[s], TRUE); Hoist(nD[s], TRUE)
      ELSIF nK[s] = sSwitch THEN d := nB[s]; WHILE d >= 0 DO Hoist(nB[d], TRUE); d := nNext[d] END
      END;
      IF list THEN s := nNext[s] ELSE s := -1 END
    END
  END Hoist;

  (* ---------- members ---------- *)

  PROCEDURE StrMethod(a: INTEGER): INTEGER;
    VAR m: INTEGER;
  BEGIN
    m := 0;
    IF a = Atom("charAt") THEN m := nsCharAt ELSIF a = Atom("charCodeAt") THEN m := nsCharCodeAt ELSIF a = Atom("indexOf") THEN m := nsIndexOf
    ELSIF a = Atom("lastIndexOf") THEN m := nsLastIndexOf ELSIF a = Atom("includes") THEN m := nsIncludes ELSIF a = Atom("startsWith") THEN m := nsStartsWith
    ELSIF a = Atom("endsWith") THEN m := nsEndsWith ELSIF a = Atom("slice") THEN m := nsSlice ELSIF a = Atom("substring") THEN m := nsSubstring
    ELSIF a = Atom("substr") THEN m := nsSubstr ELSIF a = Atom("toUpperCase") THEN m := nsUpper ELSIF a = Atom("toLowerCase") THEN m := nsLower
    ELSIF a = Atom("trim") THEN m := nsTrim ELSIF a = Atom("split") THEN m := nsSplit ELSIF a = Atom("replace") THEN m := nsReplace
    ELSIF a = Atom("replaceAll") THEN m := nsReplaceAll ELSIF a = Atom("repeat") THEN m := nsRepeat ELSIF a = Atom("padStart") THEN m := nsPadStart
    ELSIF a = Atom("padEnd") THEN m := nsPadEnd ELSIF a = Atom("concat") THEN m := nsConcat ELSIF a = Atom("at") THEN m := nsAt
    ELSIF a = Atom("trimStart") THEN m := nsTrimStart ELSIF a = Atom("trimEnd") THEN m := nsTrimEnd ELSIF a = Atom("toString") THEN m := nsToString
    ELSIF a = Atom("match") THEN m := nsMatch ELSIF a = Atom("search") THEN m := nsSearch ELSIF a = Atom("matchAll") THEN m := nsMatchAll
    END
    RETURN m
  END StrMethod;

  PROCEDURE ArrMethod(a: INTEGER): INTEGER;
    VAR m: INTEGER;
  BEGIN
    m := 0;
    IF a = Atom("push") THEN m := naPush ELSIF a = Atom("pop") THEN m := naPop ELSIF a = Atom("shift") THEN m := naShift
    ELSIF a = Atom("unshift") THEN m := naUnshift ELSIF a = Atom("join") THEN m := naJoin ELSIF a = Atom("indexOf") THEN m := naIndexOf
    ELSIF a = Atom("includes") THEN m := naIncludes ELSIF a = Atom("slice") THEN m := naSlice ELSIF a = Atom("concat") THEN m := naConcat
    ELSIF a = Atom("reverse") THEN m := naReverse ELSIF a = Atom("forEach") THEN m := naForEach ELSIF a = Atom("map") THEN m := naMap
    ELSIF a = Atom("filter") THEN m := naFilter ELSIF a = Atom("reduce") THEN m := naReduce ELSIF a = Atom("some") THEN m := naSome
    ELSIF a = Atom("every") THEN m := naEvery ELSIF a = Atom("find") THEN m := naFind ELSIF a = Atom("findIndex") THEN m := naFindIndex
    ELSIF a = Atom("sort") THEN m := naSort ELSIF a = Atom("splice") THEN m := naSplice ELSIF a = Atom("fill") THEN m := naFill
    ELSIF a = Atom("lastIndexOf") THEN m := naLastIndexOf ELSIF a = Atom("at") THEN m := naAt ELSIF a = Atom("toString") THEN m := naToString
    ELSIF a = Atom("flat") THEN m := naFlat
    END
    RETURN m
  END ArrMethod;

  PROCEDURE StaticOf(fid, a: INTEGER): INTEGER;   (* Object.keys, Array.isArray, String.fromCharCode, Number.isInteger ... *)
    VAR m: INTEGER;
  BEGIN
    m := 0;
    IF fid = nObject THEN
      IF a = Atom("keys") THEN m := nKeys ELSIF a = Atom("values") THEN m := nValues ELSIF a = Atom("entries") THEN m := nEntries
      ELSIF a = Atom("assign") THEN m := nAssign ELSIF a = Atom("create") THEN m := nCreate ELSIF a = Atom("defineProperty") THEN m := nDefProp
      ELSIF (a = Atom("freeze")) OR (a = Atom("seal")) OR (a = Atom("preventExtensions")) THEN m := nFreeze ELSIF a = Atom("getPrototypeOf") THEN m := nGetProto
      END
    ELSIF fid = nArray THEN IF a = Atom("isArray") THEN m := nIsArray ELSIF a = Atom("from") THEN m := nFrom ELSIF a = Atom("of") THEN m := nArrOf END
    ELSIF fid = nString THEN IF a = Atom("fromCharCode") THEN m := nFromCharCode END
    ELSIF fid = nPromise THEN
      IF a = Atom("resolve") THEN m := nPResolve ELSIF a = Atom("reject") THEN m := nPReject ELSIF a = Atom("all") THEN m := nPAll
      ELSIF a = Atom("allSettled") THEN m := nPAllSettled ELSIF a = Atom("race") THEN m := nPRace
      END
    ELSIF fid = nNumber THEN
      IF a = Atom("isInteger") THEN m := nIsInteger ELSIF a = Atom("parseFloat") THEN m := nParseFloat ELSIF a = Atom("parseInt") THEN m := nParseInt
      ELSIF a = Atom("isNaN") THEN m := nIsNaN
      END
    END
    RETURN m
  END StaticOf;

  PROCEDURE KeyOf(objAt, keyAt: INTEGER): INTEGER;   (* the key for obj[key]: -1 - index for arrays and strings, else an atom *)
    VAR k, key, s, v: INTEGER;
  BEGIN
    k := sk[keyAt];
    IF ((sk[objAt] = kO) & (oK[si[objAt]] = oArr) OR (sk[objAt] = kS)) & (k = kI) & (si[keyAt] >= 0) THEN key := -si[keyAt] - 1
    ELSIF k = kS THEN
      key := StrAtom(si[keyAt]);
      IF (sk[objAt] = kO) & (oK[si[objAt]] = oArr) OR (sk[objAt] = kS) THEN v := ArrIndex(si[keyAt]); IF v >= 0 THEN key := -v - 1 END END
    ELSIF k = kI THEN key := AtomInt(si[keyAt])
    ELSE s := ToStr(keyAt); key := StrAtom(s)
    END
    RETURN key
  END KeyOf;

  PROCEDURE CharAt(s, idx: INTEGER): INTEGER;   (* the letter idx of s as a string (bytes: UTF-8 letters kept whole when they start there) *)
    VAR b: ARRAY 8 OF CHAR; n, c, k: INTEGER;
  BEGIN
    n := 0;
    IF (idx >= 0) & (idx < SLen(s)) THEN
      c := ORD(SCh(s, idx)); b[0] := SCh(s, idx); n := 1;
      IF c >= 192 THEN k := idx + 1; WHILE (k < SLen(s)) & (ORD(SCh(s, k)) >= 128) & (ORD(SCh(s, k)) < 192) & (n < 4) DO b[n] := SCh(s, k); INC(n); INC(k) END END
    END
    RETURN NewStr(b, n)
  END CharAt;

  PROCEDURE AddKeyAtom(key: INTEGER);   (* "@@" and the name: a symbol, as a string *)
    VAR b: ARRAY 64 OF CHAR; n, k: INTEGER;
  BEGIN
    b[0] := "@"; b[1] := "@"; n := 2; k := 0; WHILE (k < atLen[key]) & (n < 63) DO b[n] := atC[atOff[key] + k]; INC(n); INC(k) END;
    PushS(AtomStr(AtomOf(b, 0, n)))
  END AddKeyAtom;

  PROCEDURE SetterOf(o, key: INTEGER): INTEGER;   (* the setter of key, along the prototypes; -1 *)
    VAR p, s, n: INTEGER; b: ARRAY 64 OF CHAR;
  BEGIN
    s := -1; p := Find(o, key);
    IF (p >= 0) & (pK[p] = kO) & (oK[pI[p]] = oFun) & (oNode[pI[p]] >= 0) & (nD[oNode[pI[p]]] >= 2) THEN
      b[0] := "#"; b[1] := "s"; b[2] := " "; n := 3; s := 0; WHILE (s < atLen[key]) & (n < 63) DO b[n] := atC[atOff[key] + s]; INC(n); INC(s) END;
      p := Find(o, AtomOf(b, 0, n)); s := -2; IF (p >= 0) & (pK[p] = kO) THEN s := pI[p] END
    END
    RETURN s
  END SetterOf;

  PROCEDURE GetMember(at, key: INTEGER);   (* push (the value at at)[key] *)
    VAR k, o, p, m, f: INTEGER; b: ARRAY 64 OF CHAR;
  BEGIN
    k := sk[at]; o := si[at];
    IF (k = kU) OR (k = kNull) THEN
      KeyName(key, b);
      IF k = kU THEN ThrowErr("TypeError", "Cannot read properties of undefined (reading '", b, "')")
      ELSE ThrowErr("TypeError", "Cannot read properties of null (reading '", b, "')")
      END;
      PushU
    ELSIF k = kS THEN
      IF key = aLength THEN PushI(SLen(o))
      ELSIF key < 0 THEN IF -key - 1 < SLen(o) THEN PushS(CharAt(o, -key - 1)) ELSE PushU END
      ELSE m := StrMethod(key); IF m # 0 THEN Push(kF, m, 0.0) ELSE PushU END
      END
    ELSIF (k = kI) OR (k = kR) OR (k = kNaN) OR (k = kInf) THEN
      IF key = Atom("toFixed") THEN Push(kF, nnToFixed, 0.0) ELSIF key = Atom("toString") THEN Push(kF, nnToString, 0.0) ELSE PushU END
    ELSIF k = kF THEN
      m := StaticOf(o, key);
      IF m # 0 THEN Push(kF, m, 0.0)
      ELSIF (o = nSymbol) & (key >= 0) THEN AddKeyAtom(key)   (* Symbol.iterator: "@@iterator" *)
      ELSIF (o = nRegExp) & (key = aPrototype) THEN PushO(regexpProto)
      ELSIF (o = nPromise) & (key = aPrototype) THEN PushO(promiseProto)
      ELSE PushU
      END
    ELSIF k = kO THEN
      IF (oK[o] = oArr) & (key = aLength) THEN PushI(oLen[o])
      ELSIF (oK[o] = oArr) & (key < 0) THEN p := ArrGet(o, -key - 1); IF p >= 0 THEN Push(pK[p], pI[p], pR[p]) ELSE PushU END
      ELSIF (key = aSize) & (FindOwn(o, aItems) >= 0) THEN p := FindOwn(o, aItems); PushI(oLen[pI[p]])   (* a Map, a Set *)
      ELSE
        p := Find(o, key);
        IF (p >= 0) & accessors & (pK[p] = kO) & (oK[pI[p]] = oFun) & (oNode[pI[p]] >= 0) & (nD[oNode[pI[p]]] >= 2) THEN   (* a getter *)
          IF nD[oNode[pI[p]]] = 2 THEN Push(kO, pI[p], 0.0); Push(k, o, 0.0); callP(0) ELSE PushU END
        ELSIF p >= 0 THEN Push(pK[p], pI[p], pR[p])
        ELSIF (oK[o] = oFun) & (key = aPrototype) THEN
          f := NewObj(oPlain, objectProto); PushO(f); SetOwn(o, aPrototype, kO, f, 0.0); SetOwn(f, aConstructor, kO, o, 0.0)
        ELSIF (oK[o] = oFun) & (key = aName) THEN m := oNode[o]; IF (m >= 0) & (nI[m] >= 0) THEN PushS(AtomStr(nI[m])) ELSE PushS(AtomStr(0)) END
        ELSIF (oK[o] = oFun) & (key = Atom("call")) THEN Push(kF, 500, 0.0)
        ELSIF (oK[o] = oFun) & (key = Atom("apply")) THEN Push(kF, 501, 0.0)
        ELSIF oK[o] = oArr THEN m := ArrMethod(key); IF m # 0 THEN Push(kF, m, 0.0) ELSE PushU END
        ELSIF key = Atom("hasOwnProperty") THEN Push(kF, noHasOwn, 0.0)
        ELSIF key = Atom("toString") THEN Push(kF, noToString, 0.0)
        ELSE PushU
        END
      END
    ELSE PushU
    END
  END GetMember;

  PROCEDURE SetMember(at, key, vat: INTEGER);   (* (the value at at)[key] := the value at vat *)
    VAR k, o, n: INTEGER; nk, ni: INTEGER; nr: REAL; b: ARRAY 64 OF CHAR;
  BEGIN
    k := sk[at]; o := si[at];
    IF (k = kU) OR (k = kNull) THEN
      KeyName(key, b);
      IF k = kU THEN ThrowErr("TypeError", "Cannot set properties of undefined (setting '", b, "')")
      ELSE ThrowErr("TypeError", "Cannot set properties of null (setting '", b, "')")
      END
    ELSIF k = kO THEN
      IF (oK[o] = oArr) & (key = aLength) THEN
        ToNum(sk[vat], si[vat], sr[vat], nk, ni, nr); IF (nk = kI) & (ni >= 0) THEN n := ni; SetLen(o, n) END
      ELSIF accessors & (key >= 0) & (SetterOf(o, key) # -1) THEN   (* a setter (-2: a getter alone: nothing) *)
        n := SetterOf(o, key); IF n >= 0 THEN PushO(n); Dup(at); Dup(vat); callP(1); Drop(1) END
      ELSE SetOwn(o, key, sk[vat], si[vat], sr[vat])
      END
    END
  END SetMember;

  (* ---------- operators ---------- *)

  PROCEDURE Sqrt(x: REAL): REAL;
    VAR g: REAL; k: INTEGER;
  BEGIN
    IF x <= 0.0 THEN g := 0.0
    ELSE g := x; IF g < 1.0 THEN g := 1.0 END; FOR k := 1 TO 60 DO g := (g + x / g) / 2.0 END
    END
    RETURN g
  END Sqrt;

  PROCEDURE Ln(x: REAL): REAL;   (* x > 0 *)
    VAR k, i: INTEGER; y, y2, t, s: REAL;
  BEGIN
    k := 0; WHILE x >= 2.0 DO x := x / 2.0; INC(k) END; WHILE x < 1.0 DO x := x * 2.0; DEC(k) END;
    y := (x - 1.0) / (x + 1.0); y2 := y * y; t := y; s := 0.0;
    FOR i := 0 TO 20 DO s := s + t / FLT(2 * i + 1); t := t * y2 END
    RETURN 2.0 * s + FLT(k) * 0.6931472
  END Ln;

  PROCEDURE Exp(x: REAL): REAL;
    VAR k, i: INTEGER; s, t: REAL;
  BEGIN
    k := FLOOR(x / 0.6931472); x := x - FLT(k) * 0.6931472;
    s := 1.0; t := 1.0; FOR i := 1 TO 20 DO t := t * x / FLT(i); s := s + t END;
    WHILE k > 0 DO s := s * 2.0; DEC(k) END; WHILE k < 0 DO s := s / 2.0; INC(k) END
    RETURN s
  END Exp;

  PROCEDURE Half(v: INTEGER; VAR hi, lo: INTEGER);   (* 32 bits as two halves of 16 *)
  BEGIN lo := v MOD 65536; hi := (v DIV 65536) MOD 65536
  END Half;

  PROCEDURE Whole(hi, lo: INTEGER): INTEGER;
    VAR v: INTEGER;
  BEGIN IF hi >= 32768 THEN v := (hi - 65536) * 65536 + lo ELSE v := hi * 65536 + lo END
    RETURN v
  END Whole;

  PROCEDURE Bits16(a, b, op: INTEGER): INTEGER;
    VAR r, k, p, x, y, z: INTEGER;
  BEGIN
    r := 0; p := 1;
    FOR k := 0 TO 15 DO
      x := a DIV p MOD 2; y := b DIV p MOD 2;
      IF op = opBand THEN z := x * y ELSIF op = opBor THEN z := x + y - x * y ELSE z := (x + y) MOD 2 END;
      r := r + z * p; p := p * 2
    END
    RETURN r
  END Bits16;

  PROCEDURE BitOp(a, b, op: INTEGER): INTEGER;
    VAR ah, al, bh, bl, h, l, k, r: INTEGER; x: REAL;
  BEGIN
    IF (op = opBand) OR (op = opBor) OR (op = opBxor) THEN
      Half(a, ah, al); Half(b, bh, bl); r := Whole(Bits16(ah, bh, op), Bits16(al, bl, op))
    ELSIF op = opShl THEN
      Half(a, h, l); b := b MOD 32;
      FOR k := 1 TO b DO l := l * 2; h := (h * 2 + l DIV 65536) MOD 65536; l := l MOD 65536 END;
      r := Whole(h, l)
    ELSIF op = opShr THEN b := b MOD 32; r := a; FOR k := 1 TO b DO r := r DIV 2 END
    ELSE   (* >>> : as unsigned; may be above 2^31: then REAL, see Arith *)
      b := b MOD 32; IF a < 0 THEN x := FLT(a) + 4294967296.0 ELSE x := FLT(a) END;
      FOR k := 1 TO b DO x := FLT(FLOOR(x / 2.0)) END;
      IF x < 2147483000.0 THEN r := FLOOR(x) ELSE r := -1 END
    END
    RETURN r
  END BitOp;

  PROCEDURE StrictEq(a, b: INTEGER): BOOLEAN;   (* === of the values at a and b *)
    VAR ka, kb: INTEGER; e: BOOLEAN;
  BEGIN
    ka := sk[a]; kb := sk[b];
    IF (ka = kI) & (kb = kI) THEN e := si[a] = si[b]
    ELSIF ((ka = kI) OR (ka = kR)) & ((kb = kI) OR (kb = kR)) THEN e := NumR(ka, si[a], sr[a]) = NumR(kb, si[b], sr[b])
    ELSIF ka # kb THEN e := FALSE
    ELSIF ka = kNaN THEN e := FALSE
    ELSIF (ka = kU) OR (ka = kNull) THEN e := TRUE
    ELSIF ka = kS THEN e := SameStr(si[a], si[b])
    ELSE e := si[a] = si[b]
    END
    RETURN e
  END StrictEq;

  PROCEDURE LooseEq(a, b: INTEGER): BOOLEAN;
    VAR ka, kb, nk, ni, mk, mi: INTEGER; nr, mr: REAL; e: BOOLEAN;
  BEGIN
    ka := sk[a]; kb := sk[b];
    IF ((ka = kU) OR (ka = kNull)) & ((kb = kU) OR (kb = kNull)) THEN e := TRUE
    ELSIF (ka = kU) OR (ka = kNull) OR (kb = kU) OR (kb = kNull) THEN e := FALSE
    ELSIF (ka = kb) OR (ka = kO) & (kb = kO) THEN e := StrictEq(a, b)
    ELSIF (ka = kO) OR (kb = kO) THEN   (* an object and a primitive: as text *)
      PushS(ToStr(a)); PushS(ToStr(b)); e := SameStr(si[sp - 2], si[sp - 1]); Drop(2)
    ELSE
      ToNum(ka, si[a], sr[a], nk, ni, nr); ToNum(kb, si[b], sr[b], mk, mi, mr);
      IF (nk = kNaN) OR (mk = kNaN) THEN e := FALSE
      ELSIF (nk = kI) & (mk = kI) THEN e := ni = mi
      ELSE e := NumR(nk, ni, nr) = NumR(mk, mi, mr)
      END
    END
    RETURN e
  END LooseEq;

  PROCEDURE Arith(op: INTEGER);   (* the two values on top -> their result *)
    VAR ak, ai, bk, bi, a, b, n, r, k: INTEGER; ar, br, x, y: REAL; isNum: BOOLEAN;
  BEGIN
    a := sp - 2; b := sp - 1;
    IF (op = opAdd) & ((sk[a] = kS) OR (sk[b] = kS) OR (sk[a] = kO) OR (sk[b] = kO)) THEN
      n := 0; AddVal(tb, n, sk[a], si[a], sr[a], FALSE, FALSE, 0); AddVal(tb, n, sk[b], si[b], sr[b], FALSE, FALSE, 0);
      r := NewStr(tb, n); Drop(2); PushS(r)
    ELSIF (op = opLt) OR (op = opGt) OR (op = opLe) OR (op = opGe) THEN
      IF (sk[a] = kS) & (sk[b] = kS) THEN
        r := CmpStr(si[a], si[b]); Drop(2);
        IF op = opLt THEN PushB(r < 0) ELSIF op = opGt THEN PushB(r > 0) ELSIF op = opLe THEN PushB(r <= 0) ELSE PushB(r >= 0) END
      ELSE
        ToNum(sk[a], si[a], sr[a], ak, ai, ar); ToNum(sk[b], si[b], sr[b], bk, bi, br); Drop(2);
        IF (ak = kNaN) OR (bk = kNaN) THEN PushB(FALSE)
        ELSIF (ak = kI) & (bk = kI) THEN
          IF op = opLt THEN PushB(ai < bi) ELSIF op = opGt THEN PushB(ai > bi) ELSIF op = opLe THEN PushB(ai <= bi) ELSE PushB(ai >= bi) END
        ELSE
          x := NumR(ak, ai, ar); y := NumR(bk, bi, br);
          IF op = opLt THEN PushB(x < y) ELSIF op = opGt THEN PushB(x > y) ELSIF op = opLe THEN PushB(x <= y) ELSE PushB(x >= y) END
        END
      END
    ELSIF (op = opEq) OR (op = opNe) THEN isNum := LooseEq(a, b); Drop(2); PushB(isNum = (op = opEq))
    ELSIF (op = opSeq) OR (op = opSne) THEN isNum := StrictEq(a, b); Drop(2); PushB(isNum = (op = opSeq))
    ELSIF (op = opBand) OR (op = opBor) OR (op = opBxor) OR (op = opShl) OR (op = opShr) OR (op = opUshr) THEN
      ai := ToInt32(sk[a], si[a], sr[a]); bi := ToInt32(sk[b], si[b], sr[b]); Drop(2);
      r := BitOp(ai, bi, op);
      IF (op = opUshr) & (r = -1) & (ai < 0) THEN x := FLT(ai) + 4294967296.0; FOR k := 1 TO bi MOD 32 DO x := FLT(FLOOR(x / 2.0)) END; PushR(x)
      ELSE PushI(r)
      END
    ELSE   (* + - * / % ** on numbers *)
      ToNum(sk[a], si[a], sr[a], ak, ai, ar); ToNum(sk[b], si[b], sr[b], bk, bi, br); Drop(2);
      IF (ak = kNaN) OR (bk = kNaN) THEN Push(kNaN, 0, 0.0)
      ELSIF (ak = kI) & (bk = kI) & (op = opAdd) & ~((bi > 0) & (ai > 2147483647 - bi) OR (bi < 0) & (ai < -2147483647 - bi)) THEN PushI(ai + bi)
      ELSIF (ak = kI) & (bk = kI) & (op = opSub) & ~((bi < 0) & (ai > 2147483647 + bi) OR (bi > 0) & (ai < -2147483647 + bi)) THEN PushI(ai - bi)
      ELSIF (ak = kI) & (bk = kI) & (op = opMul) & (ABS(ai) < 46340) & (ABS(bi) < 46340) THEN PushI(ai * bi)
      ELSIF (ak = kI) & (bk = kI) & (op = opMod) & (bi # 0) THEN r := ABS(ai) MOD ABS(bi); IF ai < 0 THEN r := -r END; PushI(r)
      ELSIF (ak = kI) & (bk = kI) & (op = opDiv) & (bi # 0) & (ai MOD bi = 0) THEN PushI(ai DIV bi)
      ELSE
        x := NumR(ak, ai, ar); y := NumR(bk, bi, br);
        IF (op = opAdd) & (ak = kI) & (bk = kI) THEN PushR(FLT(ai DIV 2 + bi DIV 2) * 2.0 + FLT(ai MOD 2 + bi MOD 2))
        ELSIF (op = opSub) & (ak = kI) & (bk = kI) THEN PushR(FLT(ai DIV 2 - bi DIV 2) * 2.0 + FLT(ai MOD 2 - bi MOD 2))
        ELSIF op = opAdd THEN
          IF (ak = kInf) & (bk = kInf) & (ai # bi) THEN Push(kNaN, 0, 0.0) ELSIF ak = kInf THEN Push(kInf, ai, 0.0) ELSIF bk = kInf THEN Push(kInf, bi, 0.0) ELSE PushR(x + y) END
        ELSIF op = opSub THEN
          IF (ak = kInf) & (bk = kInf) & (ai = bi) THEN Push(kNaN, 0, 0.0) ELSIF ak = kInf THEN Push(kInf, ai, 0.0) ELSIF bk = kInf THEN Push(kInf, -bi, 0.0) ELSE PushR(x - y) END
        ELSIF op = opMul THEN PushR(x * y)
        ELSIF op = opDiv THEN
          IF y = 0.0 THEN IF x = 0.0 THEN Push(kNaN, 0, 0.0) ELSIF x > 0.0 THEN Push(kInf, 1, 0.0) ELSE Push(kInf, -1, 0.0) END
          ELSIF bk = kInf THEN PushI(0)
          ELSE PushR(x / y)
          END
        ELSIF op = opMod THEN
          IF (y = 0.0) OR (ak = kInf) THEN Push(kNaN, 0, 0.0) ELSIF bk = kInf THEN PushR(x)
          ELSE r := FLOOR(ABS(x) / ABS(y)); x := ABS(x) - FLT(r) * ABS(y); IF NumR(ak, ai, ar) < 0.0 THEN x := -x END; PushR(x)
          END
        ELSE   (* ** *)
          IF (bk = kI) & (bi >= 0) THEN r := bi; x := NumR(ak, ai, ar); y := 1.0; WHILE r > 0 DO y := y * x; DEC(r) END; PushR(y)
          ELSIF (bk = kI) & (bi < 0) THEN r := -bi; x := NumR(ak, ai, ar); y := 1.0; WHILE r > 0 DO y := y * x; DEC(r) END; IF y = 0.0 THEN Push(kInf, 1, 0.0) ELSE PushR(1.0 / y) END
          ELSIF x > 0.0 THEN PushR(Exp(y * Ln(x)))
          ELSIF x = 0.0 THEN PushI(0)
          ELSE Push(kNaN, 0, 0.0)
          END
        END
      END
    END
  END Arith;


  (* ---------- the value stack ---------- *)

  PROCEDURE Push(k, i: INTEGER; r: REAL);
  BEGIN
    IF sp >= VS THEN Fail("RangeError: the value stack is full")
    ELSE sk[sp] := k; si[sp] := i; sr[sp] := r; INC(sp)
    END
  END Push;

  PROCEDURE PushU; BEGIN Push(kU, 0, 0.0) END PushU;
  PROCEDURE PushI(i: INTEGER); BEGIN Push(kI, i, 0.0) END PushI;
  PROCEDURE PushS(s: INTEGER); BEGIN Push(kS, s, 0.0) END PushS;
  PROCEDURE PushO(o: INTEGER); BEGIN Push(kO, o, 0.0) END PushO;

  PROCEDURE PushB(b: BOOLEAN);
  BEGIN IF b THEN Push(kB, 1, 0.0) ELSE Push(kB, 0, 0.0) END
  END PushB;

  PROCEDURE PushR(r: REAL);   (* a number: whole ones as INTEGER *)
    VAR f: INTEGER;
  BEGIN
    IF r > 3.0E38 THEN Push(kInf, 1, 0.0)
    ELSIF r < -3.0E38 THEN Push(kInf, -1, 0.0)
    ELSIF (r < 2147483000.0) & (r > -2147483000.0) THEN
      f := FLOOR(r); IF FLT(f) = r THEN Push(kI, f, 0.0) ELSE Push(kR, 0, r) END
    ELSE Push(kR, 0, r)
    END
  END PushR;

  PROCEDURE Drop(n: INTEGER);
  BEGIN sp := sp - n; IF sp < 0 THEN sp := 0 END
  END Drop;

  PROCEDURE Collapse(n: INTEGER);   (* the top value stays, the n under it go *)
  BEGIN
    IF sp > n THEN sk[sp - 1 - n] := sk[sp - 1]; si[sp - 1 - n] := si[sp - 1]; sr[sp - 1 - n] := sr[sp - 1]; sp := sp - n END
  END Collapse;

  PROCEDURE Dup(at: INTEGER);   (* push again the value at the place at *)
  BEGIN Push(sk[at], si[at], sr[at])
  END Dup;

  (* ---------- memory: the garbage collector ---------- *)

  PROCEDURE MarkV(k, i: INTEGER; VAR g: INTEGER);
  BEGIN
    IF k = kO THEN IF (i >= 0) & (i < no) & ~oMark[i] THEN oMark[i] := TRUE; gray[g] := i; INC(g) END
    ELSIF (k = kS) & (i >= 0) & (i < ns) THEN sMark[i] := TRUE
    END
  END MarkV;

  PROCEDURE Gc;
    VAR g, o, p, i, top, q, nx: INTEGER;
  BEGIN
    FOR i := 0 TO no - 1 DO oMark[i] := FALSE END; FOR i := 0 TO ns - 1 DO sMark[i] := FALSE END;
    g := 0;
    MarkV(kO, global, g); MarkV(kO, env, g); IF root >= 0 THEN MarkV(kO, root, g) END; MarkV(thisK, thisI, g); MarkV(rk, ri, g);
    MarkV(kO, objectProto, g); MarkV(kO, regexpProto, g); MarkV(kO, promiseProto, g); MarkV(kO, mapProto, g); MarkV(kO, setProto, g); MarkV(kO, arrayProto, g); MarkV(kO, functionProto, g); MarkV(kO, errorProto, g);
    FOR i := 0 TO sp - 1 DO MarkV(sk[i], si[i], g) END;
    FOR i := 0 TO fp - 1 DO MarkV(kO, fEnv[i], g); MarkV(fThisK[i], fThisI[i], g) END;
    WHILE g > 0 DO
      DEC(g); o := gray[g];
      IF oProto[o] >= 0 THEN MarkV(kO, oProto[o], g) END;
      IF oEnv[o] >= 0 THEN MarkV(kO, oEnv[o], g) END;
      MarkV(oTK[o], oTI[o], g);
      p := oFirst[o]; WHILE p >= 0 DO MarkV(pK[p], pI[p], g); p := pNext[p] END
    END;
    FOR o := 0 TO no - 1 DO   (* sweep *)
      IF (oK[o] # oFree) & ~oMark[o] THEN
        p := oFirst[o]; WHILE p >= 0 DO nx := pNext[p]; pNext[p] := pFreeL; pFreeL := p; p := nx END;
        oK[o] := oFree; oFirst[o] := oFreeL; oFreeL := o
      END
    END;
    top := 0;   (* the strings: the live ones copied together *)
    FOR q := 0 TO ns - 1 DO
      IF sLen[q] >= 0 THEN
        IF sMark[q] THEN FOR i := 0 TO sLen[q] - 1 DO sc2[top + i] := sc[sOff[q] + i] END; sOff[q] := top; top := top + sLen[q]
        ELSE sLen[q] := -1; sOff[q] := sFree; sFree := q
        END
      END
    END;
    FOR i := 0 TO top - 1 DO sc[i] := sc2[i] END; scTop := top
  END Gc;

  PROCEDURE NewObj(kind, proto: INTEGER): INTEGER;
    VAR o: INTEGER;
  BEGIN
    IF (oFreeL < 0) & (no >= MO) & ~noGc THEN Gc END;
    IF oFreeL >= 0 THEN o := oFreeL; oFreeL := oFirst[o]
    ELSIF no < MO THEN o := no; INC(no)
    ELSE Fail("RangeError: out of memory (objects)"); o := global
    END;
    oK[o] := kind; oFirst[o] := -1; oLast[o] := -1; oProto[o] := proto; oLen[o] := 0; oNode[o] := -1; oEnv[o] := -1;
    oTK[o] := kU; oTI[o] := 0; oMark[o] := FALSE
    RETURN o
  END NewObj;

  PROCEDURE NewProp(): INTEGER;
    VAR p: INTEGER;
  BEGIN
    IF (pFreeL < 0) & (np >= MP) & ~noGc THEN Gc END;
    IF pFreeL >= 0 THEN p := pFreeL; pFreeL := pNext[p]
    ELSIF np < MP THEN p := np; INC(np)
    ELSE Fail("RangeError: out of memory (properties)"); p := 0
    END;
    pNext[p] := -1
    RETURN p
  END NewProp;

  PROCEDURE NewStr(VAR b: ARRAY OF CHAR; n: INTEGER): INTEGER;   (* a string of b[0 .. n - 1] *)
    VAR s, i: INTEGER;
  BEGIN
    IF n = 0 THEN s := AtomStr(0)   (* atom 0 is "" *)
    ELSE
      IF (((sFree < 0) & (ns >= MS)) OR (scTop + n > SA)) & ~noGc THEN Gc END;
      IF scTop + n > SA THEN Fail("RangeError: out of memory (strings)"); s := AtomStr(0)
      ELSE
        IF sFree >= 0 THEN s := sFree; sFree := sOff[s]
        ELSIF ns < MS THEN s := ns; INC(ns)
        ELSE s := -1
        END;
        IF s < 0 THEN Fail("RangeError: out of memory (strings)"); s := AtomStr(0)
        ELSE sOff[s] := scTop; sLen[s] := n; FOR i := 0 TO n - 1 DO sc[scTop + i] := b[i] END; scTop := scTop + n
        END
      END
    END
    RETURN s
  END NewStr;

  (* ---------- properties ---------- *)

  PROCEDURE FindOwn(o, key: INTEGER): INTEGER;   (* the property of o with this key, -1 *)
    VAR p: INTEGER;
  BEGIN p := oFirst[o]; WHILE (p >= 0) & (pKey[p] # key) DO p := pNext[p] END
    RETURN p
  END FindOwn;

  PROCEDURE Find(o, key: INTEGER): INTEGER;   (* along the prototypes *)
    VAR p, n: INTEGER;
  BEGIN
    p := -1; n := 0;
    WHILE (p < 0) & (o >= 0) & (n < 100) DO p := FindOwn(o, key); o := oProto[o]; INC(n) END
    RETURN p
  END Find;

  PROCEDURE SetOwn(o, key, k, i: INTEGER; r: REAL);   (* o.key := the value (o and the value are kept by the caller) *)
    VAR p: INTEGER;
  BEGIN
    p := FindOwn(o, key);
    IF p < 0 THEN
      p := NewProp(); pKey[p] := key;
      IF oLast[o] >= 0 THEN pNext[oLast[o]] := p ELSE oFirst[o] := p END; oLast[o] := p;
      IF (oK[o] = oArr) & (key < 0) & (-key > oLen[o]) THEN oLen[o] := -key END
    END;
    pK[p] := k; pI[p] := i; pR[p] := r
  END SetOwn;

  PROCEDURE DelOwn(o, key: INTEGER);
    VAR p, q: INTEGER;
  BEGIN
    p := oFirst[o]; q := -1;
    WHILE (p >= 0) & (pKey[p] # key) DO q := p; p := pNext[p] END;
    IF p >= 0 THEN
      IF q >= 0 THEN pNext[q] := pNext[p] ELSE oFirst[o] := pNext[p] END;
      IF oLast[o] = p THEN oLast[o] := q END;
      pNext[p] := pFreeL; pFreeL := p
    END
  END DelOwn;

  PROCEDURE ArrGet(o, idx: INTEGER): INTEGER;   (* the property of element idx, -1 *)
    VAR p: INTEGER;
  BEGIN
    p := oLast[o];
    IF (p < 0) OR (pKey[p] # -idx - 1) THEN p := FindOwn(o, -idx - 1) END
    RETURN p
  END ArrGet;

  PROCEDURE ArrPush(o: INTEGER; k, i: INTEGER; r: REAL);
  BEGIN SetOwn(o, -oLen[o] - 1, k, i, r)
  END ArrPush;

  PROCEDURE NewArr(): INTEGER;
  BEGIN RETURN NewObj(oArr, arrayProto)
  END NewArr;

  PROCEDURE SetLen(o, n: INTEGER);   (* arr.length := n: the elements from n on go *)
    VAR p, q, nx: INTEGER;
  BEGIN
    p := oFirst[o]; q := -1;
    WHILE p >= 0 DO
      nx := pNext[p];
      IF (pKey[p] < 0) & (-pKey[p] - 1 >= n) THEN
        IF q >= 0 THEN pNext[q] := nx ELSE oFirst[o] := nx END;
        pNext[p] := pFreeL; pFreeL := p
      ELSE q := p
      END;
      p := nx
    END;
    oLast[o] := q; oLen[o] := n
  END SetLen;

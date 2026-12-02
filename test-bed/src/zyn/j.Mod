
  (* ---------- the program ---------- *)

  PROCEDURE Program(): INTEGER;   (* the statements of the whole program, chained *)
    VAR first, last, x: INTEGER;
  BEGIN
    first := -1; last := -1;
    WHILE (tkK[tp] # tEnd) & ~err DO x := Stmt(); IF x >= 0 THEN Chain(first, last, x) END END
    RETURN first
  END Program;

  PROCEDURE G(name: ARRAY OF CHAR; k, i: INTEGER);   (* a global *)
  BEGIN SetOwn(global, Atom(name), k, i, 0.0)
  END G;

  PROCEDURE M(o: INTEGER; name: ARRAY OF CHAR; id: INTEGER);   (* a native function as a property *)
  BEGIN SetOwn(o, Atom(name), kF, id, 0.0)
  END M;

  PROCEDURE Init;
    VAR o, i: INTEGER;
  BEGIN
    err := FALSE; errMsg[0] := 0X; ctl := cNone; rk := kU; ri := 0; rr := 0.0; steps := 0; maxSteps := MAXSTEPS;
    root := -1; noGc := FALSE; srcN := 0; awaitMiss := FALSE;
    nat := 0; atTop := 0; FOR i := 0 TO AH - 1 DO atH[i] := 0 END;
    i := Atom("");   (* atom 0: the empty string *)
    ns := 0; sFree := -1; scTop := 0; no := 0; oFreeL := -1; np := 0; pFreeL := -1; sp := 0; fp := 0; nn := 0; ntk := 0; tp := 0;
    aLength := Atom("length"); aPrototype := Atom("prototype"); aConstructor := Atom("constructor");
    aMessage := Atom("message"); aName := Atom("name"); aThen := Atom("then");
    global := -1; env := -1; objectProto := -1; regexpProto := -1; promiseProto := -1; mapProto := -1; setProto := -1; arrayProto := -1; functionProto := -1; errorProto := -1; thisK := kU; thisI := 0;
    objectProto := NewObj(oPlain, -1); arrayProto := NewObj(oPlain, objectProto); functionProto := NewObj(oPlain, objectProto);
    errorProto := NewObj(oPlain, objectProto); SetOwn(errorProto, aName, kS, AtomStr(Atom("Error")), 0.0); SetOwn(errorProto, aMessage, kS, AtomStr(0), 0.0);
    global := NewObj(oPlain, -1); env := global;
    G("undefined", kU, 0); G("NaN", kNaN, 0); G("Infinity", kInf, 1);
    o := NewObj(oPlain, objectProto); G("console", kO, o); M(o, "log", nLog); M(o, "warn", nLog); M(o, "error", nLog); M(o, "info", nLog); M(o, "debug", nLog);
    o := NewObj(oPlain, objectProto); G("Math", kO, o);
    M(o, "floor", nFloor); M(o, "ceil", nCeil); M(o, "round", nRound); M(o, "abs", nAbs); M(o, "max", nMax); M(o, "min", nMin);
    M(o, "sqrt", nSqrt); M(o, "pow", nPow); M(o, "random", nRandom); M(o, "trunc", nTrunc); M(o, "sign", nSign);
    SetOwn(o, Atom("PI"), kR, 0, 3.1415927); SetOwn(o, Atom("E"), kR, 0, 2.7182817);
    o := NewObj(oPlain, objectProto); G("JSON", kO, o); M(o, "stringify", nStringify); M(o, "parse", 723);
    G("parseInt", kF, nParseInt); G("parseFloat", kF, nParseFloat); G("isNaN", kF, nIsNaN);
    G("String", kF, nString); G("Number", kF, nNumber); G("Boolean", kF, nBoolean); G("Array", kF, nArray); G("Object", kF, nObject);
    G("Error", kF, nError); G("TypeError", kF, 30); G("RangeError", kF, 31); G("SyntaxError", kF, 32); G("ReferenceError", kF, 33);
    G("globalThis", kO, global);
    aRx := Atom("#rx"); aLastIndex := Atom("lastIndex"); aSuperV := Atom("#super"); aClassV := Atom("#class"); aFields := Atom("#fields");
    aPState := Atom("#pstate"); aPValue := Atom("#pvalue"); aPCbs := Atom("#pcbs"); aJf := Atom("#jf"); aJr := Atom("#jr"); aJp := Atom("#jp");
    aJobs := Atom("#jobs"); accessors := FALSE; rxSrcS := 1000000000; rxFlagS := 1000000000; rxOk := FALSE;
    regexpProto := NewObj(oPlain, objectProto); M(regexpProto, "test", nRxTest); M(regexpProto, "exec", nRxExec); M(regexpProto, "toString", nRxStr);
    promiseProto := NewObj(oPlain, objectProto); M(promiseProto, "then", nThen); M(promiseProto, "catch", nCatch); M(promiseProto, "finally", nFinally);
    G("RegExp", kF, nRegExp); G("Promise", kF, nPromise); G("Symbol", kF, nSymbol);
    aItems := Atom("#items"); aSize := Atom("size");
    mapProto := NewObj(oPlain, objectProto); M(mapProto, "get", 701); M(mapProto, "set", 702); M(mapProto, "has", 703);
    M(mapProto, "delete", 704); M(mapProto, "clear", 705); M(mapProto, "forEach", 706); M(mapProto, "keys", 707);
    M(mapProto, "values", 708); M(mapProto, "entries", 709);
    setProto := NewObj(oPlain, objectProto); M(setProto, "add", 711); M(setProto, "has", 712); M(setProto, "delete", 713);
    M(setProto, "clear", 714); M(setProto, "forEach", 715); M(setProto, "values", 716); M(setProto, "keys", 716); M(setProto, "entries", 717);
    G("Map", kF, nMap); G("WeakMap", kF, nMap); G("Set", kF, nSet); G("WeakSet", kF, nSet); G("fetch", kF, 720)
  END Init;

  PROCEDURE Load(name: ARRAY OF CHAR): BOOLEAN;
    VAR h, c: INTEGER;
  BEGIN
    srcN := 0; h := Fisier.Deschide(name);
    IF h >= 0 THEN
      c := Fisier.Citeste(h); WHILE (c >= 0) & (srcN < SRC - 2) DO src[srcN] := CHR(c); INC(srcN); c := Fisier.Citeste(h) END;
      Fisier.Gata(h)
    END;
    src[srcN] := 0X; src[srcN + 1] := 0X
    RETURN h >= 0
  END Load;

  PROCEDURE Run*(srcFile, outFile: ARRAY OF CHAR): BOOLEAN;   (* TRUE: it ran to the end without an error *)
    VAR prog, s, n: INTEGER; ok: BOOLEAN;
  BEGIN
    outH := Fisier.Creeaza(outFile); ok := FALSE;
    IF outH >= 0 THEN
      Init;
      IF ~Load(srcFile) THEN Fail("the program file is not there")
      ELSE
        Lex(0); tp := 0;
        IF ~err THEN prog := Program() END;
        IF ~err THEN
          Hoist(prog, TRUE);
          s := prog; WHILE (s >= 0) & (ctl = cNone) & ~err DO Eval(s); s := nNext[s] END;
          IF ctl = cNone THEN Drain END;
          IF ctl = cThrow THEN
            n := 0; AddStr(tb, n, "Uncaught "); AddVal(tb, n, rk, ri, rr, (rk # kO) OR (oK[ri] # oErr), FALSE, 0); WriteOut(tb, n)
          ELSE ok := ~err
          END
        END
      END;
      IF err THEN n := 0; AddStr(tb, n, errMsg); WriteOut(tb, n) END;
      Fisier.Gata(outH)
    END
    RETURN ok
  END Run;

  PROCEDURE Steps*(): INTEGER;
  BEGIN RETURN steps
  END Steps;

BEGIN
  rxM := RxMatch; pAssign := Assign; pStmt := Stmt; pFunc := ParseFunction; evalP := Eval; callP := CallNow; seed := 12345;
  root := -1; outH := -1; hGet := NoGet; hSet := NoSet; hMethod := NoMethod; hNative := NoNative
END ZyN7v7.

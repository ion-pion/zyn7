
  (* ---------- for the page (ZyN7Dom1): its hooks, and what it asks of the language ---------- *)

  PROCEDURE NoGet(o, key: INTEGER): BOOLEAN;
  BEGIN RETURN FALSE
  END NoGet;

  PROCEDURE NoSet(o, key, vat: INTEGER): BOOLEAN;
  BEGIN RETURN FALSE
  END NoSet;

  PROCEDURE NoMethod(key: INTEGER): INTEGER;
  BEGIN RETURN 0
  END NoMethod;

  PROCEDURE NoNative(id, base, argc: INTEGER);
  BEGIN Ret(base, kU, 0, 0.0)
  END NoNative;

  PROCEDURE Hooks*(g: PG; s: PS; m: PM; n: PN);   (* the page: its properties, its methods, its natives (600 .. 699) *)
  BEGIN hGet := g; hSet := s; hMethod := m; hNative := n
  END Hooks;

  PROCEDURE Start*(out: INTEGER);   (* all new (as Run does), the console into the file out *)
  BEGIN Init; outH := out
  END Start;

  PROCEDURE SetRoot*(o: INTEGER);
  BEGIN root := o
  END SetRoot;

  PROCEDURE SetOut*(h: INTEGER);
  BEGIN outH := h
  END SetOut;

  PROCEDURE OpenOut*(name: ARRAY OF CHAR): INTEGER;   (* the console into the file name, opened here: on the phone the
    handle of a file works only in the module that opened it (the console of ZyN7Dom stayed empty) *)
  BEGIN outH := Fisier.Creeaza(name)
    RETURN outH
  END OpenOut;

  PROCEDURE OutByte*(b: INTEGER);   (* one byte into the console *)
  BEGIN IF outH >= 0 THEN Fisier.Scrie(outH, b) END
  END OutByte;

  PROCEDURE CloseOut*;
  BEGIN IF outH >= 0 THEN Fisier.Gata(outH); outH := -1 END
  END CloseOut;

  PROCEDURE SetLimit*(n: INTEGER);   (* how many turns of loops, from now *)
  BEGIN maxSteps := n; steps := 0
  END SetLimit;

  PROCEDURE SetSp*(n: INTEGER);
  BEGIN sp := n
  END SetSp;

  PROCEDURE SetNoGc*(b: BOOLEAN);
  BEGIN noGc := b
  END SetNoGc;

  PROCEDURE SetFn*(o, key, k, i: INTEGER);   (* a property, without a REAL *)
  BEGIN SetOwn(o, key, k, i, 0.0)
  END SetFn;

  PROCEDURE Call*(argc: INTEGER);   (* [fn][this][args] on top -> the result in the place of fn *)
  BEGIN callP(argc)
  END Call;

  PROCEDURE WriteOut(VAR b: ARRAY OF CHAR; n: INTEGER);   (* a line of the console *)
    VAR j: INTEGER;
  BEGIN IF outH >= 0 THEN FOR j := 0 TO n - 1 DO Fisier.Scrie(outH, ORD(b[j])) END; Fisier.Scrie(outH, 10) END
  END WriteOut;

  PROCEDURE Uncaught;   (* what was thrown and not caught, into the console; the error goes on (err) *)
    VAR n: INTEGER;
  BEGIN
    IF ctl = cThrow THEN
      n := 0; AddStr(tb, n, "Uncaught "); AddVal(tb, n, rk, ri, rr, (rk # kO) OR (oK[ri] # oErr), FALSE, 0); WriteOut(tb, n); rk := kU
    END;
    ctl := cNone
  END Uncaught;

  PROCEDURE TopReset;   (* at the top (a script, a listener, a timer is over): report, the jobs of promises, then all as at the start *)
    VAR n: INTEGER;
  BEGIN
    Uncaught; IF ~err THEN sp := 0; fp := 0; env := global; thisK := kU; Drain; Uncaught END;
    IF err THEN n := 0; AddStr(tb, n, errMsg); WriteOut(tb, n); err := FALSE; errMsg[0] := 0X END;
    sp := 0; fp := 0; env := global; thisK := kU; thisI := 0; ctl := cNone; rk := kU; noGc := FALSE
  END TopReset;

  PROCEDURE SrcAdd(s: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (i < LEN(s)) & (s[i] # 0X) & (srcN < SRC - 2) DO src[srcN] := s[i]; INC(srcN); INC(i) END
  END SrcAdd;

  PROCEDURE RunCode*(VAR b: ARRAY OF CHAR; from, n: INTEGER): BOOLEAN;   (* b[from .. from + n): a script, run in the global scope *)
    VAR s, t, prog, k: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := srcN + n + 2 < SRC;
    IF ok THEN
      s := srcN; FOR k := 0 TO n - 1 DO src[srcN] := b[from + k]; INC(srcN) END; src[srcN] := 0X; src[srcN + 1] := 0X;
      t := ntk; Lex(s);
      IF ~err THEN tp := t; prog := Program() END;
      IF ~err THEN
        env := global; Hoist(prog, TRUE);
        k := prog; WHILE (k >= 0) & (ctl = cNone) & ~err DO Eval(k); k := nNext[k] END
      END
    END
    RETURN ok
  END RunCode;

  PROCEDURE CompileFn*(VAR b: ARRAY OF CHAR; n: INTEGER): BOOLEAN;   (* the code b[0 .. n) as function (event) { ... }: pushed *)
    VAR start, t0, x, k, e: INTEGER; ok: BOOLEAN;
  BEGIN
    ok := FALSE;
    IF srcN + n + 40 < SRC THEN
      start := srcN; SrcAdd("(function (event) {"); FOR k := 0 TO n - 1 DO src[srcN] := b[k]; INC(srcN) END; SrcAdd(" ");
      src[srcN] := 0AX; INC(srcN); SrcAdd("})"); src[srcN] := 0X; src[srcN + 1] := 0X;
      t0 := ntk; Lex(start);
      IF ~err THEN
        tp := t0; x := Expr();
        IF ~err THEN e := env; env := global; Eval(x); env := e; ok := ~err & (ctl = cNone) END
      END
    END;
    IF ~ok & ~err THEN PushU END
    RETURN ok
  END CompileFn;


  (* ---------- the lexer: source -> tokens ---------- *)

  PROCEDURE Utf8(VAR b: ARRAY OF CHAR; VAR n: INTEGER; u: INTEGER);
  BEGIN
    IF u < 128 THEN AddCh(b, n, CHR(u))
    ELSIF u < 2048 THEN AddCh(b, n, CHR(192 + u DIV 64)); AddCh(b, n, CHR(128 + u MOD 64))
    ELSIF u < 65536 THEN AddCh(b, n, CHR(224 + u DIV 4096)); AddCh(b, n, CHR(128 + u DIV 64 MOD 64)); AddCh(b, n, CHR(128 + u MOD 64))
    ELSE AddCh(b, n, CHR(240 + u DIV 262144)); AddCh(b, n, CHR(128 + u DIV 4096 MOD 64)); AddCh(b, n, CHR(128 + u DIV 64 MOD 64)); AddCh(b, n, CHR(128 + u MOD 64))
    END
  END Utf8;

  PROCEDURE HexV(c: CHAR): INTEGER;
    VAR v: INTEGER;
  BEGIN
    IF IsDigit(c) THEN v := ORD(c) - ORD("0") ELSIF (c >= "a") & (c <= "f") THEN v := ORD(c) - ORD("a") + 10
    ELSIF (c >= "A") & (c <= "F") THEN v := ORD(c) - ORD("A") + 10 ELSE v := -1
    END
    RETURN v
  END HexV;

  PROCEDURE Escape(VAR p: INTEGER; VAR b: ARRAY OF CHAR; VAR n: INTEGER);   (* after a backslash at src[p] *)
    VAR c: CHAR; u, k: INTEGER;
  BEGIN
    c := src[p]; INC(p);
    IF c = "n" THEN AddCh(b, n, 0AX) ELSIF c = "t" THEN AddCh(b, n, 9X) ELSIF c = "r" THEN AddCh(b, n, 0DX)
    ELSIF c = "b" THEN AddCh(b, n, 8X) ELSIF c = "f" THEN AddCh(b, n, 0CX) ELSIF c = "v" THEN AddCh(b, n, 0BX)
    ELSIF c = "0" THEN AddCh(b, n, 0X)
    ELSIF c = "x" THEN u := HexV(src[p]) * 16 + HexV(src[p + 1]); p := p + 2; Utf8(b, n, u)
    ELSIF c = "u" THEN
      IF src[p] = "{" THEN INC(p); u := 0; WHILE (p < srcN) & (src[p] # "}") DO u := u * 16 + HexV(src[p]); INC(p) END; INC(p)
      ELSE u := 0; FOR k := 0 TO 3 DO u := u * 16 + HexV(src[p]); INC(p) END;
        IF (u >= 0D800H) & (u < 0DC00H) & (src[p] = "\") & (src[p + 1] = "u") THEN   (* a pair: one letter *)
          k := 0; p := p + 2; FOR k := 0 TO 3 DO k := k END;
          u := 65536 + (u - 0D800H) * 1024 + (HexV(src[p]) * 4096 + HexV(src[p + 1]) * 256 + HexV(src[p + 2]) * 16 + HexV(src[p + 3]) - 0DC00H);
          p := p + 4
        END
      END;
      Utf8(b, n, u)
    ELSIF c = 0AX THEN   (* a line continued *)
    ELSE AddCh(b, n, c)
    END
  END Escape;

  PROCEDURE Emit(k, a: INTEGER; nl: BOOLEAN; line: INTEGER);
  BEGIN
    IF ntk < NT - 1 THEN tkK[ntk] := k; tkA[ntk] := a; tkNl[ntk] := nl; tkLine[ntk] := line; tkI[ntk] := 0; tkR[ntk] := 0.0; tkReal[ntk] := FALSE; INC(ntk)
    ELSE Fail("SyntaxError: the program is too long")
    END
  END Emit;

  PROCEDURE RegexOk(): BOOLEAN;   (* may a "/" here start a regular expression? *)
    VAR ok: BOOLEAN; a: INTEGER;
  BEGIN
    IF (ntk = 0) OR (tkK[ntk - 1] = tEnd) THEN ok := TRUE
    ELSE
      a := tkA[ntk - 1];
      IF tkK[ntk - 1] = tPunct THEN ok := ~((a = Atom(")")) OR (a = Atom("]")) OR (a = Atom("}")))
      ELSIF tkK[ntk - 1] = tName THEN
        ok := (a = Atom("return")) OR (a = Atom("typeof")) OR (a = Atom("case")) OR (a = Atom("in")) OR (a = Atom("of"))
          OR (a = Atom("new")) OR (a = Atom("delete")) OR (a = Atom("void")) OR (a = Atom("throw"))
      ELSE ok := FALSE
      END
    END
    RETURN ok
  END RegexOk;

  PROCEDURE Lex(start: INTEGER);   (* src[start .. srcN) -> tokens, after those there are *)
    VAR p, line, n, depth, tsp, k, st, a: INTEGER; nl, isReal, inCls, more: BOOLEAN; c, q: CHAR; x: REAL;
      b: ARRAY 20000 OF CHAR; tstk: ARRAY 64 OF INTEGER; v: INTEGER;
      puncts: ARRAY 40 OF ARRAY 5 OF CHAR; np2: INTEGER;
  BEGIN
    puncts[0] := ">>>="; puncts[1] := "==="; puncts[2] := "!=="; puncts[3] := "**="; puncts[4] := "<<="; puncts[5] := ">>=";
    puncts[6] := ">>>"; puncts[7] := "..."; puncts[8] := "&&="; puncts[9] := "||="; puncts[10] := "??="; puncts[11] := "=>";
    puncts[12] := "=="; puncts[13] := "!="; puncts[14] := "<="; puncts[15] := ">="; puncts[16] := "&&"; puncts[17] := "||";
    puncts[18] := "??"; puncts[19] := "?."; puncts[20] := "++"; puncts[21] := "--"; puncts[22] := "+="; puncts[23] := "-=";
    puncts[24] := "*="; puncts[25] := "/="; puncts[26] := "%="; puncts[27] := "&="; puncts[28] := "|="; puncts[29] := "^=";
    puncts[30] := "**"; puncts[31] := "<<"; puncts[32] := ">>"; np2 := 33;
    p := start; line := 1; depth := 0; tsp := 0;
    WHILE (p <= srcN) & ~err DO
      nl := FALSE; more := TRUE;
      WHILE more DO   (* spaces and comments *)
        more := FALSE;
        WHILE (p < srcN) & IsSpace(src[p]) DO IF src[p] = 0AX THEN nl := TRUE; INC(line) END; INC(p) END;
        IF (p + 1 < srcN) & (src[p] = "/") & (src[p + 1] = "/") THEN
          WHILE (p < srcN) & (src[p] # 0AX) DO INC(p) END; more := TRUE
        ELSIF (p + 1 < srcN) & (src[p] = "/") & (src[p + 1] = "*") THEN
          p := p + 2; WHILE (p + 1 < srcN) & ~((src[p] = "*") & (src[p + 1] = "/")) DO IF src[p] = 0AX THEN nl := TRUE; INC(line) END; INC(p) END;
          p := p + 2; more := TRUE
        END
      END;
      IF p >= srcN THEN Emit(tEnd, 0, TRUE, line); p := srcN + 1
      ELSE
        c := src[p];
        IF IsAlpha(c) OR (c = "\") OR (c = "#") & (p + 1 < srcN) & IsAlpha(src[p + 1]) & (ntk > 0) THEN
          st := p; IF c = "#" THEN INC(p) END; WHILE (p < srcN) & (IsAlpha(src[p]) OR IsDigit(src[p])) DO INC(p) END;
          Emit(tName, AtomOf(src, st, p - st), nl, line)
        ELSIF IsDigit(c) OR (c = ".") & (p + 1 < srcN) & IsDigit(src[p + 1]) THEN
          isReal := FALSE; x := 0.0; v := 0;
          IF (c = "0") & (p + 1 < srcN) & ((src[p + 1] = "x") OR (src[p + 1] = "X") OR (src[p + 1] = "b") OR (src[p + 1] = "B") OR (src[p + 1] = "o") OR (src[p + 1] = "O")) THEN
            q := src[p + 1]; p := p + 2; IF (q = "x") OR (q = "X") THEN k := 16 ELSIF (q = "b") OR (q = "B") THEN k := 2 ELSE k := 8 END;
            WHILE (p < srcN) & ((HexV(src[p]) >= 0) & (HexV(src[p]) < k) OR (src[p] = "_")) DO
              IF src[p] # "_" THEN x := x * FLT(k) + FLT(HexV(src[p])) END; INC(p)
            END
          ELSE
            n := 0;
            WHILE (p < srcN) & (IsDigit(src[p]) OR (src[p] = ".") OR (src[p] = "_") OR
                  ((src[p] = "e") OR (src[p] = "E")) OR ((src[p] = "+") OR (src[p] = "-")) & (n > 0) & ((b[n - 1] = "e") OR (b[n - 1] = "E"))) DO
              IF src[p] # "_" THEN AddCh(b, n, src[p]) END; INC(p)
            END;
            a := NewStrTmp(b, n); ParseNum(a, k, v, x); isReal := k = kR;
            IF k = kI THEN x := FLT(v) END
          END;
          Emit(tNum, 0, nl, line);
          IF ~isReal & (x < 2147483000.0) THEN tkI[ntk - 1] := FLOOR(x) ELSE tkReal[ntk - 1] := TRUE; tkR[ntk - 1] := x END
        ELSIF (c = 22X) OR (c = "'") THEN
          q := c; INC(p); n := 0;
          WHILE (p < srcN) & (src[p] # q) & (src[p] # 0AX) DO
            IF src[p] = "\" THEN INC(p); Escape(p, b, n) ELSE AddCh(b, n, src[p]); INC(p) END
          END;
          INC(p); Emit(tStr, AtomOf(b, 0, n), nl, line)
        ELSIF (c = "`") OR (c = "}") & (tsp > 0) & (depth = tstk[tsp - 1]) THEN
          IF c = "}" THEN DEC(tsp) END;
          INC(p); n := 0;
          WHILE (p < srcN) & (src[p] # "`") & ~((src[p] = "$") & (src[p + 1] = "{")) DO
            IF src[p] = "\" THEN INC(p); Escape(p, b, n) ELSE IF src[p] = 0AX THEN INC(line) END; AddCh(b, n, src[p]); INC(p) END
          END;
          a := AtomOf(b, 0, n);
          IF src[p] = "`" THEN INC(p); IF c = "`" THEN Emit(tStr, a, nl, line) ELSE Emit(tTTail, a, nl, line) END
          ELSE p := p + 2; IF c = "`" THEN Emit(tTHead, a, nl, line) ELSE Emit(tTMid, a, nl, line) END;
            IF tsp < 64 THEN tstk[tsp] := depth; INC(tsp) END
          END
        ELSIF (c = "/") & RegexOk() THEN
          st := p; INC(p); inCls := FALSE;
          WHILE (p < srcN) & ((src[p] # "/") OR inCls) & (src[p] # 0AX) DO
            IF src[p] = "\" THEN INC(p) ELSIF src[p] = "[" THEN inCls := TRUE ELSIF src[p] = "]" THEN inCls := FALSE END; INC(p)
          END;
          INC(p); WHILE (p < srcN) & IsAlpha(src[p]) DO INC(p) END;
          Emit(tPunct, Atom("/regex/"), nl, line); tkI[ntk - 1] := AtomOf(src, st, p - st)
        ELSE
          k := 0; a := -1;
          WHILE (a < 0) & (k < np2) DO
            n := 0; WHILE (puncts[k][n] # 0X) & (p + n < srcN) & (src[p + n] = puncts[k][n]) DO INC(n) END;
            IF puncts[k][n] = 0X THEN a := AtomOf(src, p, n); p := p + n END;
            INC(k)
          END;
          IF a < 0 THEN
            IF c = "{" THEN INC(depth) ELSIF c = "}" THEN DEC(depth) END;
            a := AtomOf(src, p, 1); INC(p)
          END;
          Emit(tPunct, a, nl, line)
        END
      END
    END
  END Lex;


  (* ---------- the parser: tokens -> a tree of nodes ---------- *)

  PROCEDURE Node(k: INTEGER): INTEGER;
    VAR x: INTEGER;
  BEGIN
    IF nn >= NN - 1 THEN Fail("SyntaxError: the program is too big"); x := 0
    ELSE x := nn; INC(nn); nK[x] := k; nA[x] := -1; nB[x] := -1; nC[x] := -1; nD[x] := 0; nI[x] := -1; nR[x] := 0.0; nNext[x] := -1
    END
    RETURN x
  END Node;

  PROCEDURE Is(s: ARRAY OF CHAR): BOOLEAN;
  BEGIN RETURN ((tkK[tp] = tPunct) OR (tkK[tp] = tName)) & (tkA[tp] = Atom(s))
  END Is;

  PROCEDURE IsAt(t: INTEGER; s: ARRAY OF CHAR): BOOLEAN;
  BEGIN RETURN (t < ntk) & ((tkK[t] = tPunct) OR (tkK[t] = tName)) & (tkA[t] = Atom(s))
  END IsAt;

  PROCEDURE SynErr(m: ARRAY OF CHAR);
    VAR b: ARRAY 300 OF CHAR; n, k: INTEGER;
  BEGIN
    IF ~err THEN
      n := 0; AddStr(b, n, "SyntaxError: "); AddStr(b, n, m); AddStr(b, n, " (line "); AddInt(b, n, tkLine[tp]); AddStr(b, n, ", near '");
      IF tkK[tp] # tEnd THEN FOR k := 0 TO atLen[tkA[tp]] - 1 DO IF k < 30 THEN AddCh(b, n, atC[atOff[tkA[tp]] + k]) END END ELSE AddStr(b, n, "the end") END;
      AddStr(b, n, "')"); b[n] := 0X; Fail(b)
    END
  END SynErr;

  PROCEDURE Expect(s: ARRAY OF CHAR);
    VAR b: ARRAY 40 OF CHAR; n: INTEGER;
  BEGIN
    IF Is(s) THEN INC(tp) ELSE n := 0; AddStr(b, n, "expected '"); AddStr(b, n, s); AddStr(b, n, "'"); b[n] := 0X; SynErr(b) END
  END Expect;

  PROCEDURE Semi;
  BEGIN
    IF Is(";") THEN INC(tp)
    ELSIF ~(Is("}") OR (tkK[tp] = tEnd) OR tkNl[tp]) THEN SynErr("expected ';'")
    END
  END Semi;

  PROCEDURE Reserved(a: INTEGER): BOOLEAN;
  BEGIN
    RETURN (a = Atom("var")) OR (a = Atom("let")) OR (a = Atom("const")) OR (a = Atom("function")) OR (a = Atom("return"))
      OR (a = Atom("if")) OR (a = Atom("else")) OR (a = Atom("for")) OR (a = Atom("while")) OR (a = Atom("do"))
      OR (a = Atom("break")) OR (a = Atom("continue")) OR (a = Atom("new")) OR (a = Atom("typeof")) OR (a = Atom("delete"))
      OR (a = Atom("void")) OR (a = Atom("in")) OR (a = Atom("instanceof")) OR (a = Atom("throw")) OR (a = Atom("try"))
      OR (a = Atom("catch")) OR (a = Atom("finally")) OR (a = Atom("switch")) OR (a = Atom("case")) OR (a = Atom("default"))
      OR (a = Atom("class")) OR (a = Atom("this"))
  END Reserved;

  PROCEDURE Name(): INTEGER;   (* a name (of a variable) *)
    VAR a: INTEGER;
  BEGIN
    a := 0;
    IF (tkK[tp] = tName) & ~Reserved(tkA[tp]) THEN a := tkA[tp]; INC(tp) ELSE SynErr("expected a name") END
    RETURN a
  END Name;

  PROCEDURE Chain(VAR first, last: INTEGER; x: INTEGER);
  BEGIN IF first < 0 THEN first := x ELSE nNext[last] := x END; last := x
  END Chain;

  PROCEDURE Pattern(): INTEGER;   (* a name, or { a, b: c, d = 1 } / [ a, , b ] to take apart *)
    VAR x, first, last, e: INTEGER;
  BEGIN
    IF Is("{") THEN
      INC(tp); x := Node(eObj); nD[x] := 1; first := -1; last := -1;
      WHILE ~Is("}") & ~err & (tkK[tp] # tEnd) DO
        e := Node(eProp);
        IF Is("...") THEN INC(tp); nD[e] := 2; nA[e] := Pattern()
        ELSE
          IF (tkK[tp] = tName) OR (tkK[tp] = tStr) THEN nI[e] := tkA[tp]; INC(tp) ELSE SynErr("expected a name") END;
          IF Is(":") THEN INC(tp); nA[e] := Pattern() ELSE nA[e] := Node(eName); nI[nA[e]] := nI[e] END;
          IF Is("=") THEN INC(tp); nB[e] := pAssign() END
        END;
        Chain(first, last, e); IF ~Is("}") THEN Expect(",") END
      END;
      Expect("}"); nA[x] := first
    ELSIF Is("[") THEN
      INC(tp); x := Node(eArr); nD[x] := 1; first := -1; last := -1;
      WHILE ~Is("]") & ~err & (tkK[tp] # tEnd) DO
        IF Is(",") THEN e := Node(eHole)
        ELSIF Is("...") THEN INC(tp); e := Node(eSpread); nA[e] := Pattern()
        ELSE e := Node(eProp); nA[e] := Pattern(); IF Is("=") THEN INC(tp); nB[e] := pAssign() END
        END;
        Chain(first, last, e); IF ~Is("]") THEN Expect(",") END
      END;
      Expect("]"); nA[x] := first
    ELSE x := Node(eName); nI[x] := Name()
    END
    RETURN x
  END Pattern;

  PROCEDURE Params(): INTEGER;   (* ( a, b = 1, {c}, ...rest ) *)
    VAR first, last, x: INTEGER;
  BEGIN
    first := -1; last := -1; Expect("(");
    WHILE ~Is(")") & ~err & (tkK[tp] # tEnd) DO
      x := Node(eParam);
      IF Is("...") THEN INC(tp); nD[x] := 1 END;
      nB[x] := Pattern(); IF nK[nB[x]] = eName THEN nI[x] := nI[nB[x]] END;
      IF Is("=") THEN INC(tp); nA[x] := pAssign() END;
      Chain(first, last, x); IF ~Is(")") THEN Expect(",") END
    END;
    Expect(")")
    RETURN first
  END Params;

  PROCEDURE Body(): INTEGER;   (* { statements } -> the first *)
    VAR first, last, x: INTEGER;
  BEGIN
    first := -1; last := -1; Expect("{");
    WHILE ~Is("}") & ~err & (tkK[tp] # tEnd) DO x := pStmt(); IF x >= 0 THEN Chain(first, last, x) END END;
    Expect("}")
    RETURN first
  END Body;

  PROCEDURE FuncRest(name: INTEGER): INTEGER;   (* (params) { body } *)
    VAR x: INTEGER;
  BEGIN x := Node(eFunc); nI[x] := name; nA[x] := Params(); nB[x] := Body()
    RETURN x
  END FuncRest;

  PROCEDURE ParseFunction(): INTEGER;   (* after "function" *)
    VAR name: INTEGER;
  BEGIN
    name := -1; IF Is("*") THEN SynErr("generators (function*) are not known yet") END;
    IF tkK[tp] = tName THEN name := Name() END
    RETURN FuncRest(name)
  END ParseFunction;

  PROCEDURE MemberKey(e: INTEGER);   (* the key of a member: name, "string", number, [computed] *)
  BEGIN
    IF Is("[") THEN INC(tp); nB[e] := pAssign(); Expect("]"); nC[e] := 1
    ELSIF (tkK[tp] = tName) OR (tkK[tp] = tStr) THEN nI[e] := tkA[tp]; INC(tp)
    ELSIF (tkK[tp] = tNum) & ~tkReal[tp] THEN nI[e] := AtomInt(tkI[tp]); INC(tp)
    ELSE SynErr("expected a name of a member")
    END
  END MemberKey;

  PROCEDURE Accessor(VAR kind: INTEGER);   (* get x() / set x() / async x(): the word before the name *)
    VAR n: INTEGER;
  BEGIN
    n := tp + 1;
    IF ((tkK[n] = tName) OR (tkK[n] = tStr) OR (tkK[n] = tNum) OR IsAt(n, "[")) & ~tkNl[n] THEN
      IF Is("get") THEN kind := 2; INC(tp) ELSIF Is("set") THEN kind := 3; INC(tp) ELSIF Is("async") THEN kind := 1; INC(tp) END
    END
  END Accessor;

  PROCEDURE ParseClass(): INTEGER;   (* after "class": [name] [extends expr] { members } *)
    VAR x, first, last, e, f, kind, d: INTEGER; st: BOOLEAN;
  BEGIN
    x := Node(eClass);
    IF (tkK[tp] = tName) & ~Is("extends") THEN nI[x] := Name() END;
    IF Is("extends") THEN INC(tp); nA[x] := pAssign() END;
    d := Node(eFunc); nI[d] := nI[x]; nD[x] := d;   (* the constructor when none is written *)
    Expect("{"); first := -1; last := -1;
    WHILE ~Is("}") & ~err & (tkK[tp] # tEnd) DO
      IF Is(";") THEN INC(tp)
      ELSE
        st := FALSE; kind := 0;
        IF Is("static") & ~IsAt(tp + 1, "(") & ~IsAt(tp + 1, "=") & ~IsAt(tp + 1, ";") THEN INC(tp); st := TRUE END;
        IF st & Is("{") THEN SynErr("static blocks are not known yet") END;
        Accessor(kind);
        IF Is("*") THEN SynErr("generators are not known yet") END;
        e := Node(eProp); nC[e] := 0; MemberKey(e);
        IF Is("(") THEN
          f := FuncRest(nI[e]); nD[f] := kind; nA[e] := f;
          IF kind >= 2 THEN accessors := TRUE END;
          IF st THEN nD[e] := 1 ELSE nD[e] := 0 END;
          IF ~st & (nI[e] = Atom("constructor")) & (nC[e] = 0) THEN nC[x] := f; e := -1 END
        ELSE   (* a field *)
          IF Is("=") THEN INC(tp); nA[e] := pAssign() END;
          IF Is(";") THEN INC(tp) END;
          IF st THEN nD[e] := 3 ELSE nD[e] := 2 END
        END;
        IF e >= 0 THEN Chain(first, last, e) END
      END
    END;
    Expect("}"); nB[x] := first
    RETURN x
  END ParseClass;

  PROCEDURE Args(VAR first: INTEGER);   (* ( a, ...b ) *)
    VAR last, x: INTEGER;
  BEGIN
    first := -1; last := -1; Expect("(");
    WHILE ~Is(")") & ~err & (tkK[tp] # tEnd) DO
      IF Is("...") THEN INC(tp); x := Node(eSpread); nA[x] := pAssign() ELSE x := pAssign() END;
      Chain(first, last, x); IF ~Is(")") THEN Expect(",") END
    END;
    Expect(")")
  END Args;

  PROCEDURE Primary(): INTEGER;
    VAR x, e, first, last, a, k: INTEGER; more: BOOLEAN;
  BEGIN
    x := -1; k := tkK[tp]; a := tkA[tp];
    IF k = tNum THEN
      x := Node(eNum); IF tkReal[tp] THEN nD[x] := 1; nR[x] := tkR[tp] ELSE nI[x] := tkI[tp] END; INC(tp)
    ELSIF k = tStr THEN x := Node(eStr); nI[x] := a; INC(tp)
    ELSIF k = tTHead THEN
      x := Node(eTmpl); first := -1; last := -1;
      e := Node(eStr); nI[e] := a; Chain(first, last, e); INC(tp);
      more := TRUE;
      WHILE more DO
        e := pAssign(); Chain(first, last, e);
        IF err THEN more := FALSE
        ELSIF tkK[tp] = tTMid THEN e := Node(eStr); nI[e] := tkA[tp]; Chain(first, last, e); INC(tp)
        ELSIF tkK[tp] = tTTail THEN e := Node(eStr); nI[e] := tkA[tp]; Chain(first, last, e); INC(tp); more := FALSE
        ELSE SynErr("a template string not closed"); more := FALSE
        END
      END;
      nA[x] := first
    ELSIF Is("(") THEN
      INC(tp); x := pAssign(); WHILE Is(",") DO INC(tp); e := Node(eSeq); nA[e] := x; nB[e] := pAssign(); x := e END; Expect(")")
    ELSIF Is("[") THEN
      INC(tp); x := Node(eArr); first := -1; last := -1;
      WHILE ~Is("]") & ~err & (tkK[tp] # tEnd) DO
        IF Is(",") THEN e := Node(eHole)
        ELSIF Is("...") THEN INC(tp); e := Node(eSpread); nA[e] := pAssign()
        ELSE e := pAssign()
        END;
        Chain(first, last, e); IF ~Is("]") THEN Expect(",") END
      END;
      Expect("]"); nA[x] := first
    ELSIF Is("{") THEN
      INC(tp); x := Node(eObj); first := -1; last := -1;
      WHILE ~Is("}") & ~err & (tkK[tp] # tEnd) DO
        e := Node(eProp); k := 0;
        IF Is("...") THEN INC(tp); nD[e] := 2; nA[e] := pAssign()
        ELSE
          Accessor(k);
          IF Is("[") THEN INC(tp); nD[e] := 1; nB[e] := pAssign(); Expect("]")
          ELSIF (tkK[tp] = tName) OR (tkK[tp] = tStr) THEN nI[e] := tkA[tp]; INC(tp)
          ELSIF tkK[tp] = tNum THEN IF tkReal[tp] THEN SynErr("a key not known yet") ELSE nI[e] := AtomInt(tkI[tp]) END; INC(tp)
          ELSE SynErr("expected a key")
          END;
          IF Is(":") THEN INC(tp); nA[e] := pAssign()
          ELSIF Is("(") THEN nA[e] := FuncRest(nI[e]); nD[nA[e]] := k; IF k >= 2 THEN accessors := TRUE END
          ELSIF (Is(",") OR Is("}")) & (nD[e] = 0) THEN nA[e] := Node(eName); nI[nA[e]] := nI[e]
          ELSE SynErr("expected ':'")
          END
        END;
        Chain(first, last, e); IF ~Is("}") THEN Expect(",") END
      END;
      Expect("}"); nA[x] := first
    ELSIF k = tName THEN
      IF a = Atom("function") THEN INC(tp); x := pFunc()
      ELSIF a = Atom("true") THEN x := Node(eTrue); INC(tp)
      ELSIF a = Atom("false") THEN x := Node(eFalse); INC(tp)
      ELSIF a = Atom("null") THEN x := Node(eNull); INC(tp)
      ELSIF a = Atom("this") THEN x := Node(eThis); INC(tp)
      ELSIF a = Atom("class") THEN INC(tp); x := ParseClass()
      ELSIF a = Atom("super") THEN x := Node(eSuper); INC(tp)
      ELSIF (a = Atom("async")) & IsAt(tp + 1, "function") & ~tkNl[tp + 1] THEN INC(tp); INC(tp); x := pFunc(); nD[x] := 1
      ELSE x := Node(eName); nI[x] := Name()
      END
    ELSIF Is("/regex/") THEN x := Node(eStr); nI[x] := tkI[tp]; nD[x] := 2; INC(tp)
    ELSE SynErr("unexpected")
    END;
    IF x < 0 THEN x := Node(eUndef) END
    RETURN x
  END Primary;

  PROCEDURE Postfix(): INTEGER;
    VAR x, e, a: INTEGER; more: BOOLEAN;
  BEGIN
    IF Is("new") THEN
      INC(tp); x := Node(eNew); e := Primary();
      WHILE Is(".") OR Is("[") DO
        IF Is(".") THEN INC(tp); a := Node(eMem); nA[a] := e; nI[a] := tkA[tp]; INC(tp); e := a
        ELSE INC(tp); a := Node(eIdx); nA[a] := e; nB[a] := pAssign(); Expect("]"); e := a
        END
      END;
      nA[x] := e; IF Is("(") THEN Args(e); nB[x] := e END
    ELSE x := Primary()
    END;
    more := TRUE;
    WHILE more DO
      IF err THEN more := FALSE
      ELSIF Is(".") THEN INC(tp); e := Node(eMem); nA[e] := x; nI[e] := tkA[tp]; INC(tp); x := e
      ELSIF Is("?.") THEN
        INC(tp);
        IF Is("(") THEN e := Node(eCall); nA[e] := x; Args(a); nB[e] := a
        ELSIF Is("[") THEN INC(tp); e := Node(eIdx); nA[e] := x; nB[e] := pAssign(); Expect("]")
        ELSE e := Node(eMem); nA[e] := x; nI[e] := tkA[tp]; INC(tp)
        END;
        nD[e] := 1; x := e
      ELSIF Is("[") THEN INC(tp); e := Node(eIdx); nA[e] := x; nB[e] := pAssign(); Expect("]"); x := e
      ELSIF Is("(") THEN e := Node(eCall); nA[e] := x; Args(a); nB[e] := a; x := e
      ELSIF (Is("++") OR Is("--")) & ~tkNl[tp] THEN
        e := Node(eUpd); nA[e] := x; IF Is("++") THEN nI[e] := 1 ELSE nI[e] := -1 END; INC(tp); x := e; more := FALSE
      ELSE more := FALSE
      END
    END
    RETURN x
  END Postfix;

  PROCEDURE Unary(): INTEGER;
    VAR x, op: INTEGER;
  BEGIN
    op := 0;
    IF Is("!") THEN op := opNot ELSIF Is("-") THEN op := opNeg ELSIF Is("+") THEN op := opPlus ELSIF Is("~") THEN op := opBnot
    ELSIF Is("typeof") THEN op := opTypeof ELSIF Is("void") THEN op := opVoid ELSIF Is("delete") THEN op := opDelete
    ELSIF Is("await") & ~IsAt(tp + 1, ")") & ~IsAt(tp + 1, ";") & ~IsAt(tp + 1, ",") & ~IsAt(tp + 1, "=") THEN op := opAwait
    END;
    IF op # 0 THEN INC(tp); x := Node(eUn); nI[x] := op; nA[x] := Unary()
    ELSIF Is("++") OR Is("--") THEN
      x := Node(eUpd); IF Is("++") THEN nI[x] := 1 ELSE nI[x] := -1 END; nC[x] := 1; INC(tp); nA[x] := Unary()
    ELSE x := Postfix()
    END
    RETURN x
  END Unary;

  PROCEDURE Node2(k, op, x, y: INTEGER): INTEGER;
    VAR e: INTEGER;
  BEGIN e := Node(k); nI[e] := op; nA[e] := x; nB[e] := y
    RETURN e
  END Node2;

  PROCEDURE ToPattern(x: INTEGER): INTEGER;   (* [a, b] = ... : the array written becomes a pattern *)
    VAR e, w, first, last: INTEGER;
  BEGIN
    nD[x] := 1;
    IF nK[x] = eArr THEN
      e := nA[x]; first := -1; last := -1;
      WHILE e >= 0 DO
        IF (nK[e] = eHole) OR (nK[e] = eSpread) THEN w := e
        ELSE w := Node(eProp); nA[w] := e; IF (nK[e] = eObj) OR (nK[e] = eArr) THEN nA[w] := ToPattern(e) END
        END;
        e := nNext[e]; nNext[w] := -1; Chain(first, last, w)
      END;
      nA[x] := first
    END
    RETURN x
  END ToPattern;

  PROCEDURE BinOp(VAR op, prec: INTEGER);   (* the operator at tp, and how strongly it binds; 0 = none *)
  BEGIN
    op := 0; prec := 0;
    IF tkK[tp] = tPunct THEN
      IF Is("??") THEN op := opNullish; prec := 1 ELSIF Is("||") THEN op := opOr; prec := 2 ELSIF Is("&&") THEN op := opAnd; prec := 3
      ELSIF Is("|") THEN op := opBor; prec := 4 ELSIF Is("^") THEN op := opBxor; prec := 5 ELSIF Is("&") THEN op := opBand; prec := 6
      ELSIF Is("==") THEN op := opEq; prec := 7 ELSIF Is("!=") THEN op := opNe; prec := 7
      ELSIF Is("===") THEN op := opSeq; prec := 7 ELSIF Is("!==") THEN op := opSne; prec := 7
      ELSIF Is("<") THEN op := opLt; prec := 8 ELSIF Is(">") THEN op := opGt; prec := 8
      ELSIF Is("<=") THEN op := opLe; prec := 8 ELSIF Is(">=") THEN op := opGe; prec := 8
      ELSIF Is("<<") THEN op := opShl; prec := 9 ELSIF Is(">>") THEN op := opShr; prec := 9 ELSIF Is(">>>") THEN op := opUshr; prec := 9
      ELSIF Is("+") THEN op := opAdd; prec := 10 ELSIF Is("-") THEN op := opSub; prec := 10
      ELSIF Is("*") THEN op := opMul; prec := 11 ELSIF Is("/") THEN op := opDiv; prec := 11 ELSIF Is("%") THEN op := opMod; prec := 11
      ELSIF Is("**") THEN op := opPow; prec := 12
      END
    ELSIF tkK[tp] = tName THEN
      IF Is("instanceof") THEN op := opInst; prec := 8 ELSIF Is("in") THEN op := opIn; prec := 8 END
    END
  END BinOp;

  PROCEDURE Binary(min: INTEGER): INTEGER;
    VAR x, y, op, prec: INTEGER;
  BEGIN
    x := Unary(); BinOp(op, prec);
    WHILE (op # 0) & (prec >= min) & ~err DO
      INC(tp);
      IF op = opPow THEN y := Binary(prec) ELSE y := Binary(prec + 1) END;
      IF (op = opAnd) OR (op = opOr) OR (op = opNullish) THEN x := Node2(eLog, op, x, y) ELSE x := Node2(eBin, op, x, y) END;
      BinOp(op, prec)
    END
    RETURN x
  END Binary;

  PROCEDURE ArrowAhead(): BOOLEAN;   (* ( ... ) => or name => *)
    VAR t, d: INTEGER; r: BOOLEAN;
  BEGIN
    r := FALSE;
    IF (tkK[tp] = tName) & IsAt(tp + 1, "=>") THEN r := TRUE
    ELSIF Is("(") THEN
      t := tp; d := 0;
      REPEAT IF IsAt(t, "(") THEN INC(d) ELSIF IsAt(t, ")") THEN DEC(d) END; INC(t) UNTIL (d = 0) OR (t >= ntk) OR (tkK[t] = tEnd);
      r := IsAt(t, "=>")
    END
    RETURN r
  END ArrowAhead;

  PROCEDURE Assign(): INTEGER;
    VAR x, y, e, op: INTEGER; async: BOOLEAN;
  BEGIN
    async := FALSE;
    IF IsAt(tp, "async") & ~tkNl[tp + 1] & (IsAt(tp + 1, "(") OR (tkK[tp + 1] = tName) & IsAt(tp + 2, "=>")) THEN
      INC(tp); IF ArrowAhead() THEN async := TRUE ELSE DEC(tp) END
    END;
    IF ArrowAhead() THEN
      x := Node(eFunc); nC[x] := 1;
      IF Is("(") THEN nA[x] := Params() ELSE e := Node(eParam); nI[e] := tkA[tp]; nB[e] := Node(eName); nI[nB[e]] := tkA[tp]; INC(tp); nA[x] := e END;
      Expect("=>");
      IF Is("{") THEN nB[x] := Body() ELSE e := Node(sRet); nA[e] := Assign(); nB[x] := e END;
      IF async THEN nD[x] := 1 END
    ELSE
      x := Binary(1);
      IF Is("?") THEN
        INC(tp); e := Node(eCond); nA[e] := x; nB[e] := Assign(); Expect(":"); nC[e] := Assign(); x := e
      ELSIF tkK[tp] = tPunct THEN
        op := -1;
        IF Is("=") THEN op := 0 ELSIF Is("+=") THEN op := opAdd ELSIF Is("-=") THEN op := opSub ELSIF Is("*=") THEN op := opMul
        ELSIF Is("/=") THEN op := opDiv ELSIF Is("%=") THEN op := opMod ELSIF Is("**=") THEN op := opPow
        ELSIF Is("&=") THEN op := opBand ELSIF Is("|=") THEN op := opBor ELSIF Is("^=") THEN op := opBxor
        ELSIF Is("<<=") THEN op := opShl ELSIF Is(">>=") THEN op := opShr ELSIF Is(">>>=") THEN op := opUshr
        ELSIF Is("&&=") THEN op := opAnd ELSIF Is("||=") THEN op := opOr ELSIF Is("??=") THEN op := opNullish
        END;
        IF op >= 0 THEN
          IF (op = 0) & ((nK[x] = eObj) OR (nK[x] = eArr)) THEN x := ToPattern(x) END;
          INC(tp); y := Assign(); e := Node(eAsg); nI[e] := op; nA[e] := x; nB[e] := y; x := e
        END
      END
    END
    RETURN x
  END Assign;

  PROCEDURE Expr(): INTEGER;
    VAR x, e: INTEGER;
  BEGIN
    x := Assign(); WHILE Is(",") DO INC(tp); e := Node(eSeq); nA[e] := x; nB[e] := Assign(); x := e END
    RETURN x
  END Expr;

  PROCEDURE VarDecl(kind: INTEGER): INTEGER;   (* after var / let / const: a, b = 1, {c} = o *)
    VAR x, first, last, d: INTEGER;
  BEGIN
    x := Node(sVar); nI[x] := kind; first := -1; last := -1;
    REPEAT
      IF Is(",") THEN INC(tp) END;
      d := Node(sDecl); nB[d] := Pattern(); IF nK[nB[d]] = eName THEN nI[d] := nI[nB[d]] END;
      IF Is("=") THEN INC(tp); nA[d] := Assign() END;
      Chain(first, last, d)
    UNTIL ~Is(",") OR err;
    nA[x] := first
    RETURN x
  END VarDecl;

  PROCEDURE Stmt(): INTEGER;
    VAR x, e, first, last, kind, t, sw, y, c, d: INTEGER;
  BEGIN
    x := -1;
    IF Is("async") & IsAt(tp + 1, "function") & ~tkNl[tp + 1] THEN
      INC(tp); INC(tp); x := Node(sFunc); e := ParseFunction(); nD[e] := 1; nA[x] := e; nI[x] := nI[e]
    ELSIF Is("{") THEN
      x := Node(sBlock); nA[x] := Body();
      e := nA[x]; WHILE e >= 0 DO IF (nK[e] = sVar) & (nI[e] > 0) OR (nK[e] = sFunc) THEN nC[x] := 1 END; e := nNext[e] END
    ELSIF Is(";") THEN INC(tp); x := Node(sEmpty)
    ELSIF Is("var") OR Is("let") & ((tkK[tp + 1] = tName) OR IsAt(tp + 1, "{") OR IsAt(tp + 1, "[")) OR Is("const") THEN
      IF Is("var") THEN kind := 0 ELSIF Is("let") THEN kind := 1 ELSE kind := 2 END; INC(tp);
      x := VarDecl(kind); Semi
    ELSIF Is("function") THEN
      INC(tp); x := Node(sFunc); e := ParseFunction(); nA[x] := e; nI[x] := nI[e]
    ELSIF Is("if") THEN
      INC(tp); x := Node(sIf); Expect("("); nA[x] := Expr(); Expect(")"); nB[x] := Stmt();
      IF Is("else") THEN INC(tp); nC[x] := Stmt() END
    ELSIF Is("while") THEN
      INC(tp); x := Node(sWhile); Expect("("); nA[x] := Expr(); Expect(")"); nB[x] := Stmt()
    ELSIF Is("do") THEN
      INC(tp); x := Node(sDo); nB[x] := Stmt(); Expect("while"); Expect("("); nA[x] := Expr(); Expect(")"); IF Is(";") THEN INC(tp) END
    ELSIF Is("for") THEN
      INC(tp); Expect("(");
      kind := -1; IF Is("var") THEN kind := 0 ELSIF Is("let") THEN kind := 1 ELSIF Is("const") THEN kind := 2 END;
      t := tp; IF kind >= 0 THEN INC(t) END;
      IF (tkK[t] = tName) & (IsAt(t + 1, "of") OR IsAt(t + 1, "in")) THEN
        IF IsAt(t + 1, "of") THEN x := Node(sForOf) ELSE x := Node(sForIn) END;
        IF kind >= 0 THEN INC(tp); e := Node(sVar); nI[e] := kind; nA[e] := Node(sDecl); nI[nA[e]] := Name(); nB[nA[e]] := Node(eName); nI[nB[nA[e]]] := nI[nA[e]]
        ELSE e := Node(eName); nI[e] := Name()
        END;
        nA[x] := e; INC(tp); nB[x] := Expr(); Expect(")"); nC[x] := Stmt(); IF kind > 0 THEN nI[x] := 1 END
      ELSIF (kind >= 0) & (IsAt(t, "{") OR IsAt(t, "[")) THEN   (* for (const [a, b] of ...) *)
        INC(tp); e := Node(sVar); nI[e] := kind; nA[e] := Node(sDecl); nB[nA[e]] := Pattern();
        IF Is("of") THEN x := Node(sForOf) ELSE x := Node(sForIn) END; INC(tp);
        nA[x] := e; nB[x] := Expr(); Expect(")"); nC[x] := Stmt(); IF kind > 0 THEN nI[x] := 1 END
      ELSE
        x := Node(sFor);
        IF kind >= 0 THEN INC(tp); nA[x] := VarDecl(kind); IF kind > 0 THEN nI[x] := 1 END
        ELSIF ~Is(";") THEN e := Node(sExpr); nA[e] := Expr(); nA[x] := e
        END;
        Expect(";"); IF ~Is(";") THEN nB[x] := Expr() END; Expect(";");
        IF ~Is(")") THEN nC[x] := Expr() END; Expect(")"); nD[x] := Stmt()
      END
    ELSIF Is("return") THEN
      INC(tp); x := Node(sRet); IF ~(Is(";") OR Is("}") OR tkNl[tp] OR (tkK[tp] = tEnd)) THEN nA[x] := Expr() END; Semi
    ELSIF Is("break") THEN INC(tp); x := Node(sBreak); IF (tkK[tp] = tName) & ~tkNl[tp] THEN INC(tp) END; Semi
    ELSIF Is("continue") THEN INC(tp); x := Node(sCont); IF (tkK[tp] = tName) & ~tkNl[tp] THEN INC(tp) END; Semi
    ELSIF Is("throw") THEN INC(tp); x := Node(sThrow); nA[x] := Expr(); Semi
    ELSIF Is("try") THEN
      INC(tp); x := Node(sTry); nA[x] := Body();
      IF Is("catch") THEN
        INC(tp); nB[x] := 1;
        IF Is("(") THEN INC(tp); nI[x] := Name(); Expect(")") END;
        nC[x] := Body()
      END;
      IF Is("finally") THEN INC(tp); nD[x] := Body() ELSE nD[x] := -1 END
    ELSIF Is("switch") THEN
      INC(tp); sw := Node(sSwitch); Expect("("); nA[sw] := Expr(); Expect(")"); Expect("{"); first := -1; last := -1;
      WHILE ~Is("}") & ~err & (tkK[tp] # tEnd) DO
        e := Node(sCase);
        IF Is("default") THEN INC(tp) ELSE Expect("case"); nA[e] := Expr() END;
        Expect(":"); Chain(first, last, e);
        t := -1; kind := -1;
        WHILE ~Is("case") & ~Is("default") & ~Is("}") & ~err & (tkK[tp] # tEnd) DO
          y := Stmt(); IF y >= 0 THEN IF t < 0 THEN t := y ELSE nNext[kind] := y END; kind := y END
        END;
        nB[e] := t
      END;
      Expect("}"); nB[sw] := first; x := sw
    ELSIF (tkK[tp] = tName) & IsAt(tp + 1, ":") & ~Reserved(tkA[tp]) THEN INC(tp); INC(tp); x := Stmt()   (* a label: not used *)
    ELSIF Is("class") THEN   (* class A {} : let A = class A {} *)
      INC(tp); c := ParseClass(); x := Node(sVar); nI[x] := 1; d := Node(sDecl); nI[d] := nI[c];
      nB[d] := Node(eName); nI[nB[d]] := nI[c]; nA[d] := c; nA[x] := d
    ELSE x := Node(sExpr); nA[x] := Expr(); Semi
    END
    RETURN x
  END Stmt;

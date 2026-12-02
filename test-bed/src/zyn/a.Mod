MODULE ZyN7v7;  (* ZYN7 v7 (2 Dec 2026): OpenOut, OutByte, CloseOut: the console is opened and written by the engine
     itself (on the phone a file's handle works only in the module that opened it).
   ZYN7 v6 (2 Dec 2026): JSON.parse and fetch are known (their natives, 720 .. 723, are in ZyN7Dom).
   ZYN7 v5 (2 Dec 2026): Map and Set (WeakMap, WeakSet as them): new Map(entries), get, set, has, delete,
     clear, forEach, keys, values, entries, size; for ... of, spread and Array.from go through their items.
   ZYN7 v4 (2 Dec 2026): super.x when x is a getter: on this (Ozana as a fairy said "undefined has undefined wings").
   ZYN7 v3 (1 Dec 2026): step 4. Pion: "do them in order". class (extends, super, constructor, methods,
     static, fields, #private, get/set), regular expressions (/.../gimsy, RegExp, test, exec, match, matchAll, search,
     replace, split; groups, alternatives, classes, \d \w \s \b, quantifiers greedy and lazy, look ahead, back references),
     getters and setters (in classes and object literals, Object.defineProperty), Promise (then, catch, finally, resolve,
     reject, all, allSettled, race), async functions and await (her world is quick: await takes the value a promise has
     after the jobs waiting have run). The jobs of promises run when a script, a listener or a timer ends.
   ZYN7 v2 (1 Dec 2026): the JavaScript engine of Ozana. Pion named it. This is the language (Scanteie 1, grown);
     the page as objects (the DOM, step 2) is ZyN7Dom1, which hooks into it (Hooks): an object of the kind oElem is a node
     of the page, its properties and methods are asked from ZyN7Dom1, and so are the natives 600 .. 699.
   SCANTEIE 1 (1 Dec 2026): a JavaScript engine written in Oberon, for Ozana. Step 1: the language.
     Pion: "of course, what else do we have to do? let's try" (a browser no one has made before; not to break YouTube).
     It knows: numbers (whole ones exact, as INTEGER; others REAL), strings, true/false, null, undefined, NaN, Infinity,
     objects, arrays, functions with closures, arrow functions, rest parameters and spread, default parameters,
     var/let/const (let in loops: a new one each turn), if, for, for-in, for-of, while, do, switch, break, continue,
     return, throw, try/catch/finally, typeof, new, instanceof, in, delete, the operators of JavaScript, template
     strings, Error, console.log, Math, JSON.stringify, parseInt, parseFloat, Object.keys, the methods of strings,
     arrays and numbers.
     How it is made (no RECORD, no pointer, for OLL on the phone): everything lives in arrays.
       source -> tokens (tk...) -> a tree of nodes (n...) -> Eval walks the tree.
       a value is three numbers: kind, a whole number, a REAL; values wait on a value stack (sk, si, sr).
       objects (o...) keep their properties in a chain (p...); an array keeps its elements as the properties -1, -2, ...
       strings live in an arena (sc); names of properties are atoms (at...), kept for ever, and so are the strings of
       the source. A garbage collector (mark, sweep, the strings copied together) frees what nothing reaches.
       Procedures that call each other in a circle do it through procedure variables (Oberon-07 has no FORWARD).
     Use: Run(sourceFile, outFile): what console.log writes, and an error not caught, go to outFile.
   Pion & Claude, 1.12.2026 *)

  IMPORT Fisier;

  CONST
    SRC = 1000000; NT = 250000; NN = 250000;
    MA = 30000; ATC = 600000; AH = 65536;
    MS = 120000; SA = 2000000;
    MO = 120000; MP = 700000;
    VS = 20000; MF = 300; TB = 20000;
    MAXSTEPS = 200000000;
    (* value kinds *)
    kU = 0; kNull = 1; kB = 2; kI = 3; kR = 4; kS = 5; kO = 6; kF = 7; kNaN = 8; kInf = 9;
    (* object kinds *)
    oPlain = 0; oArr = 1; oFun = 2; oScope = 3; oErr = 4; oElem = 5; oClass = 6; oFree = 9;
    (* token kinds *)
    tEnd = 0; tName = 1; tNum = 2; tStr = 3; tPunct = 4; tTHead = 5; tTMid = 6; tTTail = 7;
    (* nodes: expressions *)
    eNum = 1; eStr = 2; eName = 3; eThis = 4; eArr = 5; eObj = 6; eProp = 7; eFunc = 8; eUn = 9; eBin = 10; eLog = 11;
    eCond = 12; eAsg = 13; eUpd = 14; eCall = 15; eNew = 16; eMem = 17; eIdx = 18; eSeq = 19; eTmpl = 20; eSpread = 21;
    eParam = 22; eTrue = 23; eFalse = 24; eNull = 25; eUndef = 26; eHole = 27; eClass = 28; eSuper = 29;
    (* nodes: statements *)
    sVar = 40; sDecl = 41; sExpr = 42; sBlock = 43; sIf = 44; sFor = 45; sForIn = 46; sForOf = 47; sWhile = 48; sDo = 49;
    sRet = 50; sBreak = 51; sCont = 52; sThrow = 53; sTry = 54; sFunc = 55; sEmpty = 56; sSwitch = 57; sCase = 58;
    (* operators *)
    opAdd = 1; opSub = 2; opMul = 3; opDiv = 4; opMod = 5; opPow = 6; opEq = 7; opNe = 8; opSeq = 9; opSne = 10;
    opLt = 11; opGt = 12; opLe = 13; opGe = 14; opBand = 15; opBor = 16; opBxor = 17; opShl = 18; opShr = 19; opUshr = 20;
    opIn = 21; opInst = 22; opAnd = 23; opOr = 24; opNullish = 25;
    opNot = 30; opNeg = 31; opPlus = 32; opBnot = 33; opTypeof = 34; opVoid = 35; opDelete = 36; opAwait = 37;
    (* control *)
    cNone = 0; cBreak = 1; cCont = 2; cRet = 3; cThrow = 4;
    (* natives *)
    nLog = 1; nFloor = 2; nCeil = 3; nRound = 4; nAbs = 5; nMax = 6; nMin = 7; nSqrt = 8; nPow = 9; nRandom = 10;
    nTrunc = 11; nParseInt = 12; nParseFloat = 13; nIsNaN = 14; nString = 15; nNumber = 16; nBoolean = 17;
    nIsArray = 18; nKeys = 19; nStringify = 20; nError = 21; nSign = 22; nValues = 23; nEntries = 24; nAssign = 25;
    nFromCharCode = 26; nArray = 27; nObject = 28; nIsInteger = 29;
    nRegExp = 37; nPromise = 38; nSymbol = 39; nCreate = 40; nDefProp = 41; nFreeze = 42; nGetProto = 43; nFrom = 44; nArrOf = 45;
    nThen = 320; nCatch = 321; nFinally = 322; nPResolve = 323; nPReject = 324; nPAll = 325; nPAllSettled = 326; nPRace = 327;
    nRxTest = 310; nRxExec = 311; nRxStr = 312;
    nMap = 700; nSet = 710;   (* Map and Set: their natives are in ZyN7Dom (700 .. 799) *)
    nsMatch = 124; nsSearch = 125; nsMatchAll = 126;
    (* regular expressions *)
    RN = 4000; RG = 20;
    xChar = 1; xAny = 2; xClass = 3; xBol = 4; xEol = 5; xWordB = 6; xNWordB = 7; xGroup = 8; xGEnd = 9; xRep = 10; xRLoop = 11;
    xAlt = 12; xBack = 13; xLook = 14; xLookEnd = 15; xJoin = 16;
    (* string methods (this: a string) *)
    nsCharAt = 100; nsCharCodeAt = 101; nsIndexOf = 102; nsLastIndexOf = 103; nsIncludes = 104; nsStartsWith = 105;
    nsEndsWith = 106; nsSlice = 107; nsSubstring = 108; nsSubstr = 109; nsUpper = 110; nsLower = 111; nsTrim = 112;
    nsSplit = 113; nsReplace = 114; nsReplaceAll = 115; nsRepeat = 116; nsPadStart = 117; nsPadEnd = 118;
    nsConcat = 119; nsAt = 120; nsTrimStart = 121; nsTrimEnd = 122; nsToString = 123;
    (* array methods *)
    naPush = 200; naPop = 201; naShift = 202; naUnshift = 203; naJoin = 204; naIndexOf = 205; naIncludes = 206;
    naSlice = 207; naConcat = 208; naReverse = 209; naForEach = 210; naMap = 211; naFilter = 212; naReduce = 213;
    naSome = 214; naEvery = 215; naFind = 216; naFindIndex = 217; naSort = 218; naSplice = 219; naFill = 220;
    naLastIndexOf = 221; naAt = 222; naToString = 223; naFlat = 224;
    (* number methods, object methods *)
    nnToFixed = 300; nnToString = 301; noHasOwn = 400; noToString = 401;

  TYPE
    PI = PROCEDURE (): INTEGER;
    PP = PROCEDURE (n: INTEGER);
    PG* = PROCEDURE (o, key: INTEGER): BOOLEAN;   (* the hooks of the page *)
    PS* = PROCEDURE (o, key, vat: INTEGER): BOOLEAN;
    PM* = PROCEDURE (key: INTEGER): INTEGER;
    PN* = PROCEDURE (id, base, argc: INTEGER);
    PRX = PROCEDURE (n, i: INTEGER): BOOLEAN;

  VAR
    src: ARRAY SRC OF CHAR; srcN: INTEGER;
    tkK, tkA, tkLine: ARRAY NT OF INTEGER; tkR: ARRAY NT OF REAL; tkI: ARRAY NT OF INTEGER; tkReal, tkNl: ARRAY NT OF BOOLEAN;
    ntk, tp: INTEGER;
    nK, nA, nB, nC, nD, nI, nNext: ARRAY NN OF INTEGER; nR: ARRAY NN OF REAL; nn: INTEGER;
    atC: ARRAY ATC OF CHAR; atOff, atLen: ARRAY MA OF INTEGER; atH: ARRAY AH OF INTEGER; nat, atTop: INTEGER;
    sc, sc2: ARRAY SA OF CHAR; scTop: INTEGER; sOff, sLen: ARRAY MS OF INTEGER; sMark: ARRAY MS OF BOOLEAN; sFree, ns: INTEGER;
    oK, oFirst, oLast, oProto, oLen, oNode, oEnv, oTK, oTI: ARRAY MO OF INTEGER; oMark: ARRAY MO OF BOOLEAN; oFreeL, no: INTEGER;
    gray: ARRAY MO OF INTEGER;
    pKey, pK, pI, pNext: ARRAY MP OF INTEGER; pR: ARRAY MP OF REAL; pFreeL, np: INTEGER;
    sk, si: ARRAY VS OF INTEGER; sr: ARRAY VS OF REAL; sp: INTEGER;
    fEnv, fThisK, fThisI: ARRAY MF OF INTEGER; fp: INTEGER;
    env, global, thisK, thisI: INTEGER;
    objectProto, arrayProto, functionProto, errorProto: INTEGER;
    ctl: INTEGER; rk, ri: INTEGER; rr: REAL;
    err: BOOLEAN; errMsg: ARRAY 300 OF CHAR;
    outH: INTEGER;
    tb: ARRAY TB OF CHAR;
    steps, seed: INTEGER;
    pAssign, pStmt, pFunc: PI;
    evalP: PP; callP: PP;
    aLength, aPrototype, aConstructor, aMessage, aName, aThen: INTEGER;
    noGc*: BOOLEAN;   (* the page's code works with nodes that are not yet tied to anything: no collecting then *)
    maxSteps: INTEGER;   (* how many turns of loops a program may make *)
    rxK, rxA, rxB, rxNext, rxSub, rxAlt, rxMin, rxMax, rxCnt, rxLast, clLo, clHi: ARRAY RN OF INTEGER; rxLazy: ARRAY RN OF BOOLEAN;
    rxN, clN, rxG, rxP, rxPn, rxPos, rxSrcS, rxFlagS, rxRoot, rxS, rxLen, rxEnd, rxSteps: INTEGER;
    rxBad, rxIc, rxMl, rxDot, rxOk: BOOLEAN; cS, cE, gTmp: ARRAY RG OF INTEGER; rxM: PRX;
    regexpProto, promiseProto, aRx, aLastIndex, aSuperV, aClassV, aFields, aPState, aPValue, aPCbs, aJf, aJr, aJp, aJobs, aSetPfx: INTEGER;
    mapProto, setProto, aItems, aSize: INTEGER;   (* Map and Set: their items in #items *)
    awaitMiss: BOOLEAN;   (* an await found its promise still waiting (a fetch): the page runs again when the answers came *)
    accessors: BOOLEAN;   (* a getter or a setter was made: assignments look for setters *)
    root: INTEGER;   (* one more object that always lives (the page's document) *)
    hGet: PG; hSet: PS; hMethod: PM; hNative: PN;   (* the page (ZyN7Dom1) *)

  (* ---------- little helpers ---------- *)

  PROCEDURE Fail(m: ARRAY OF CHAR);
    VAR i: INTEGER;
  BEGIN
    IF ~err THEN err := TRUE; i := 0; WHILE (i < LEN(m)) & (m[i] # 0X) & (i < LEN(errMsg) - 1) DO errMsg[i] := m[i]; INC(i) END; errMsg[i] := 0X END
  END Fail;

  PROCEDURE IsDigit(c: CHAR): BOOLEAN;
  BEGIN RETURN (c >= "0") & (c <= "9")
  END IsDigit;

  PROCEDURE IsAlpha(c: CHAR): BOOLEAN;
  BEGIN RETURN (c >= "a") & (c <= "z") OR (c >= "A") & (c <= "Z") OR (c = "_") OR (c = "$") OR (ORD(c) >= 128)
  END IsAlpha;

  PROCEDURE IsSpace(c: CHAR): BOOLEAN;
  BEGIN RETURN (c = " ") OR (c = 9X) OR (c = 0AX) OR (c = 0DX) OR (c = 0BX) OR (c = 0CX)
  END IsSpace;

  (* ---------- atoms: names kept for ever ---------- *)

  PROCEDURE AtomOf(VAR b: ARRAY OF CHAR; off, n: INTEGER): INTEGER;   (* the atom of b[off .. off + n - 1] *)
    VAR h, i, k, a: INTEGER; same: BOOLEAN;
  BEGIN
    h := 7; FOR i := 0 TO n - 1 DO h := (h * 31 + ORD(b[off + i])) MOD 1000003 END; h := h MOD AH;
    a := -1;
    WHILE (a < 0) & (atH[h] # 0) DO
      k := atH[h] - 1;
      IF atLen[k] = n THEN
        same := TRUE; i := 0; WHILE same & (i < n) DO IF atC[atOff[k] + i] # b[off + i] THEN same := FALSE END; INC(i) END;
        IF same THEN a := k END
      END;
      IF a < 0 THEN h := (h + 1) MOD AH END
    END;
    IF a < 0 THEN
      IF (nat < MA) & (atTop + n < ATC) THEN
        a := nat; INC(nat); atOff[a] := atTop; atLen[a] := n;
        FOR i := 0 TO n - 1 DO atC[atTop + i] := b[off + i] END; atTop := atTop + n; atH[h] := a + 1
      ELSE Fail("too many names or strings in the program"); a := 0
      END
    END
    RETURN a
  END AtomOf;

  PROCEDURE Atom(s: ARRAY OF CHAR): INTEGER;
    VAR n: INTEGER; b: ARRAY 64 OF CHAR;
  BEGIN n := 0; WHILE (n < LEN(s)) & (s[n] # 0X) & (n < 63) DO b[n] := s[n]; INC(n) END
    RETURN AtomOf(b, 0, n)
  END Atom;

  PROCEDURE AtomInt(v: INTEGER): INTEGER;   (* the atom of a whole number written in decimal *)
    VAR b: ARRAY 16 OF CHAR; t: ARRAY 16 OF CHAR; n, k: INTEGER; neg: BOOLEAN;
  BEGIN
    neg := v < 0; IF neg THEN v := -v END; k := 0;
    REPEAT t[k] := CHR(ORD("0") + v MOD 10); v := v DIV 10; INC(k) UNTIL v = 0;
    n := 0; IF neg THEN b[0] := "-"; n := 1 END; WHILE k > 0 DO DEC(k); b[n] := t[k]; INC(n) END
    RETURN AtomOf(b, 0, n)
  END AtomInt;

  (* ---------- strings: >= 0 in the arena, < 0 the atom -s - 1 ---------- *)

  PROCEDURE SLen(s: INTEGER): INTEGER;
    VAR n: INTEGER;
  BEGIN IF s < 0 THEN n := atLen[-s - 1] ELSE n := sLen[s] END
    RETURN n
  END SLen;

  PROCEDURE SCh(s, k: INTEGER): CHAR;
    VAR c: CHAR;
  BEGIN IF s < 0 THEN c := atC[atOff[-s - 1] + k] ELSE c := sc[sOff[s] + k] END
    RETURN c
  END SCh;

  PROCEDURE StrAtom(s: INTEGER): INTEGER;   (* the atom of a string: a property's name *)
    VAR a, n, i: INTEGER; b: ARRAY 2000 OF CHAR;
  BEGIN
    IF s < 0 THEN a := -s - 1
    ELSE n := sLen[s]; IF n > 1999 THEN n := 1999 END; FOR i := 0 TO n - 1 DO b[i] := sc[sOff[s] + i] END; a := AtomOf(b, 0, n)
    END
    RETURN a
  END StrAtom;

  PROCEDURE SameStr(a, b: INTEGER): BOOLEAN;
    VAR n, k: INTEGER; same: BOOLEAN;
  BEGIN
    IF a = b THEN same := TRUE
    ELSE n := SLen(a); same := n = SLen(b); k := 0; WHILE same & (k < n) DO IF SCh(a, k) # SCh(b, k) THEN same := FALSE END; INC(k) END
    END
    RETURN same
  END SameStr;

  PROCEDURE CmpStr(a, b: INTEGER): INTEGER;   (* -1, 0, 1 by the codes of the letters *)
    VAR na, nb, k, r: INTEGER;
  BEGIN
    na := SLen(a); nb := SLen(b); k := 0; r := 0;
    WHILE (r = 0) & (k < na) & (k < nb) DO
      IF SCh(a, k) < SCh(b, k) THEN r := -1 ELSIF SCh(a, k) > SCh(b, k) THEN r := 1 END; INC(k)
    END;
    IF r = 0 THEN IF na < nb THEN r := -1 ELSIF na > nb THEN r := 1 END END
    RETURN r
  END CmpStr;

  PROCEDURE AtomStr(a: INTEGER): INTEGER;   (* the string value of an atom *)
  BEGIN RETURN -a - 1
  END AtomStr;

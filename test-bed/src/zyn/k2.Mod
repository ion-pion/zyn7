
  (* ---------- the properties of the page's nodes (ZyN7 v2) ---------- *)

  PROCEDURE PushNode(e: INTEGER);
  BEGIN IF e >= 0 THEN PushO(e) ELSE Push(kNull, 0, 0.0) END
  END PushNode;

  PROCEDURE AttrPush(e, name: INTEGER);   (* the attribute as a string; "" when there is none *)
    VAR s: INTEGER;
  BEGIN s := AttrStr(e, name); IF s = noStr THEN s := AtomStr(0) END; PushS(s)
  END AttrPush;

  PROCEDURE DataKey(a: INTEGER; VAR b: ARRAY OF CHAR; VAR n: INTEGER);   (* data-user-id -> userId *)
    VAR k: INTEGER; up: BOOLEAN; c: CHAR;
  BEGIN
    up := FALSE;
    FOR k := 5 TO atLen[a] - 1 DO
      c := atC[atOff[a] + k];
      IF c = "-" THEN up := TRUE ELSE IF up & (c >= "a") & (c <= "z") THEN c := CHR(ORD(c) - 32) END; up := FALSE; AddCh(b, n, c) END
    END
  END DataKey;

  PROCEDURE ElemGet(o, key: INTEGER): BOOLEAN;   (* a property of the page that is computed: pushed, TRUE *)
    VAR d, t, n, x, p, a, j, s: INTEGER; done, old: BOOLEAN; c: CHAR; b: ARRAY 64 OF CHAR;
  BEGIN
    d := 0; IF (key >= 0) & (key < MA) THEN d := domId[key] END;
    t := TagOf(o);
    done := (d > 0) & (d < 600) & ((t # aHText) OR (d = dTextContent) OR (d = dNodeValue) OR (d = dNodeType) OR (d = dNodeName)
      OR (d >= dParentNode) & (d <= dPrevEl) OR (d = dOwnerDoc) OR (d = dConnected));
    IF done THEN
      Room; old := noGc; SetNoGc(TRUE);
      IF (d = dTagName) OR (d = dNodeName) THEN
        n := 0;
        FOR j := 0 TO atLen[t] - 1 DO
          c := atC[atOff[t] + j]; IF (c >= "a") & (c <= "z") & (t # aHText) & (t # aDoc) & (t # aFrag) THEN c := CHR(ORD(c) - 32) END; AddCh(tb, n, c)
        END;
        s := NewStr(tb, n); PushS(s)
      ELSIF d = dNodeType THEN IF t = aHText THEN PushI(3) ELSIF t = aDoc THEN PushI(9) ELSIF t = aFrag THEN PushI(11) ELSE PushI(1) END
      ELSIF d = dId THEN AttrPush(o, aId)
      ELSIF d = dClassName THEN AttrPush(o, aClass)
      ELSIF d = dAttrStr THEN AttrPush(o, key)
      ELSIF (d = dTextContent) OR (d = dInnerText) OR (d = dNodeValue) THEN
        IF (t = aDoc) & (d # dInnerText) OR (d = dNodeValue) & (t # aHText) THEN Push(kNull, 0, 0.0)
        ELSE n := 0; TextOf(o, d = dInnerText, hob, n); s := NewStr(hob, n); PushS(s)
        END
      ELSIF (d = dInnerHTML) OR (d = dOuterHTML) THEN
        hon := 0;
        IF d = dOuterHTML THEN Ser(o, FALSE, FALSE, FALSE)
        ELSE a := ObjOf(o, aKids); IF a >= 0 THEN p := oFirst[a]; WHILE p >= 0 DO IF pK[p] = kO THEN Ser(pI[p], FALSE, FALSE, FALSE) END; p := pNext[p] END END
        END;
        s := NewStr(hob, hon); PushS(s)
      ELSIF (d = dChildren) OR (d = dChildNodes) THEN
        x := NewArr(); PushO(x); a := ObjOf(o, aKids);
        IF a >= 0 THEN p := oFirst[a]; WHILE p >= 0 DO IF (pK[p] = kO) & ((d = dChildNodes) OR IsElement(pI[p])) THEN ArrPush(x, kO, pI[p], 0.0) END; p := pNext[p] END END
      ELSIF d = dFirstChild THEN PushNode(KidAt(o, 0))
      ELSIF d = dLastChild THEN PushNode(KidAt(o, -1))
      ELSIF d = dFirstEl THEN PushNode(ElKid(o, FALSE))
      ELSIF d = dLastEl THEN PushNode(ElKid(o, TRUE))
      ELSIF d = dParentNode THEN PushNode(ParentOf(o))
      ELSIF d = dParentEl THEN x := ParentOf(o); IF (x >= 0) & ~IsElement(x) THEN x := -1 END; PushNode(x)
      ELSIF d = dNextSib THEN PushNode(Sibling(o, 1, FALSE))
      ELSIF d = dPrevSib THEN PushNode(Sibling(o, -1, FALSE))
      ELSIF d = dNextEl THEN PushNode(Sibling(o, 1, TRUE))
      ELSIF d = dPrevEl THEN PushNode(Sibling(o, -1, TRUE))
      ELSIF d = dChildCount THEN
        n := 0; a := ObjOf(o, aKids); IF a >= 0 THEN p := oFirst[a]; WHILE p >= 0 DO IF (pK[p] = kO) & IsElement(pI[p]) THEN INC(n) END; p := pNext[p] END END;
        PushI(n)
      ELSIF d = dStyle THEN x := StyleOf(o); PushO(x)
      ELSIF d = dClassList THEN
        x := NewObj(oPlain, objectProto); PushO(x); SetOwn(x, aEl, kO, o, 0.0);
        SetOwn(x, Atom("add"), kF, xClsAdd, 0.0); SetOwn(x, Atom("remove"), kF, xClsRemove, 0.0);
        SetOwn(x, Atom("toggle"), kF, xClsToggle, 0.0); SetOwn(x, Atom("contains"), kF, xClsHas, 0.0)
      ELSIF d = dDataset THEN
        x := NewObj(oPlain, objectProto); PushO(x); a := ObjOf(o, aAttrs);
        IF a >= 0 THEN
          p := oFirst[a];
          WHILE p >= 0 DO
            j := pKey[p];
            IF (atLen[j] > 5) & (atC[atOff[j]] = "d") & (atC[atOff[j] + 1] = "a") & (atC[atOff[j] + 2] = "t") & (atC[atOff[j] + 3] = "a") & (atC[atOff[j] + 4] = "-") THEN
              n := 0; DataKey(j, b, n); n := AtomOf(b, 0, n); j := 0; AddAttr(p, hob, j); s := NewStr(hob, j); SetOwn(x, n, kS, s, 0.0)
            END;
            p := pNext[p]
          END
        END
      ELSIF d = dValue THEN
        p := FindOwn(o, aValue);
        IF p >= 0 THEN Push(pK[p], pI[p], pR[p])
        ELSIF t = Atom("textarea") THEN n := 0; TextOf(o, FALSE, hob, n); s := NewStr(hob, n); PushS(s)
        ELSE AttrPush(o, key)
        END
      ELSIF d = dTitle THEN
        IF t = aDoc THEN x := FindTag(aTitle); n := 0; IF x >= 0 THEN TextOf(x, FALSE, hob, n) END; s := NewStr(hob, n); PushS(s)
        ELSE AttrPush(o, aTitle)
        END
      ELSIF (d = dHidden) OR (d = dChecked) OR (d = dDisabled) OR (d = dSelected) THEN PushB(AttrP(o, key) >= 0)
      ELSIF d = dBody THEN PushNode(FindTag(aBody))
      ELSIF d = dHead THEN PushNode(FindTag(aHead))
      ELSIF d = dDocEl THEN x := FindTag(aHtml); IF x < 0 THEN x := ElKid(document, FALSE) END; PushNode(x)
      ELSIF d = dReadyState THEN PushS(AtomStr(docState))
      ELSIF d = dCookie THEN p := FindOwn(document, aCookie); IF p >= 0 THEN Push(pK[p], pI[p], pR[p]) ELSE PushS(AtomStr(0)) END
      ELSIF d = dURL THEN PushS(pageUrl)
      ELSIF d = dOwnerDoc THEN PushO(document)
      ELSIF d = dConnected THEN PushB(Inside(o, document))
      ELSIF d = dLocation THEN p := FindOwn(global, aLocation); IF p >= 0 THEN Push(pK[p], pI[p], pR[p]) ELSE PushU END
      ELSIF d = dDefaultView THEN PushO(global)
      ELSIF d = dCurScript THEN PushNode(curScript)
      ELSE PushU
      END;
      SetNoGc(old)
    END
    RETURN done
  END ElemGet;

  PROCEDURE ElemSet(o, key, vat: INTEGER): BOOLEAN;   (* a property of the page that does something when written: TRUE *)
    VAR d, t, s, x: INTEGER; done, old: BOOLEAN;
  BEGIN
    d := 0; IF (key >= 0) & (key < MA) THEN d := domId[key] END;
    t := TagOf(o);
    done := (d = dId) OR (d = dClassName) OR (d = dAttrStr) OR (d = dTextContent) OR (d = dInnerText) OR (d = dNodeValue)
      OR (d = dInnerHTML) OR (d = dOuterHTML) OR (d = dValue) OR (d = dTitle) OR (d = dHidden) OR (d = dChecked) OR (d = dDisabled)
      OR (d = dSelected) OR (d = dCookie) OR (d = dStyle);
    IF done THEN
      Room; old := noGc; SetNoGc(TRUE);
      IF (d = dHidden) OR (d = dChecked) OR (d = dDisabled) OR (d = dSelected) THEN
        IF Truthy(sk[vat], si[vat], sr[vat]) THEN SetAttrS(o, key, AtomStr(0)) ELSE DelAttr(o, key) END
      ELSE
        s := ToStr(vat);
        IF d = dId THEN SetAttrS(o, aId, s)
        ELSIF d = dClassName THEN SetAttrS(o, aClass, s)
        ELSIF d = dAttrStr THEN SetAttrS(o, key, s)
        ELSIF (d = dTextContent) OR (d = dInnerText) THEN IF t # aDoc THEN SetText(o, s) END
        ELSIF d = dNodeValue THEN IF t = aHText THEN SetText(o, s) END
        ELSIF d = dInnerHTML THEN ClearKids(o); HtmlInto(o, s, -1)
        ELSIF d = dOuterHTML THEN x := ParentOf(o); IF x >= 0 THEN HtmlInto(x, s, o); Unlink(o) END
        ELSIF d = dValue THEN SetOwn(o, aValue, kS, s, 0.0); dirty := TRUE
        ELSIF d = dTitle THEN
          IF t = aDoc THEN x := FindTag(aTitle); IF x >= 0 THEN SetText(x, s) END ELSE SetAttrS(o, aTitle, s) END
        ELSIF d = dCookie THEN SetOwn(document, aCookie, kS, s, 0.0)
        ELSIF d = dStyle THEN SetAttrS(o, aStyleA, s); DelOwn(o, aStyle)
        END
      END;
      SetNoGc(old)
    END
    RETURN done
  END ElemSet;

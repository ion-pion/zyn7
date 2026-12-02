
  (* ---------- ZyN7 v2: a page ---------- *)

  PROCEDURE Fl(name: ARRAY OF CHAR; f: INTEGER);   (* the tag name gets the flag f *)
    VAR a: INTEGER;
  BEGIN a := Atom(name); IF ~Bit(tagFlag[a], f) THEN tagFlag[a] := tagFlag[a] + f END
  END Fl;

  PROCEDURE Fls(names: ARRAY OF CHAR; f: INTEGER);   (* names with spaces between *)
    VAR b: ARRAY 32 OF CHAR; i, n: INTEGER;
  BEGIN
    i := 0;
    WHILE (i < LEN(names)) & (names[i] # 0X) DO
      n := 0; WHILE (i < LEN(names)) & (names[i] # 0X) & (names[i] # " ") DO IF n < 31 THEN b[n] := names[i]; INC(n) END; INC(i) END;
      b[n] := 0X; IF n > 0 THEN Fl(b, f) END;
      WHILE (i < LEN(names)) & (names[i] = " ") DO INC(i) END
    END
  END Fls;

  PROCEDURE Ds(names: ARRAY OF CHAR; d: INTEGER);   (* names with spaces between: domId d; d = 0: the next number each *)
    VAR b: ARRAY 40 OF CHAR; i, n: INTEGER;
  BEGIN
    i := 0;
    WHILE (i < LEN(names)) & (names[i] # 0X) DO
      n := 0; WHILE (i < LEN(names)) & (names[i] # 0X) & (names[i] # " ") DO IF n < 39 THEN b[n] := names[i]; INC(n) END; INC(i) END;
      IF n > 0 THEN domId[AtomOf(b, 0, n)] := d END;
      WHILE (i < LEN(names)) & (names[i] = " ") DO INC(i) END
    END
  END Ds;

  PROCEDURE D(name: ARRAY OF CHAR; d: INTEGER);
  BEGIN domId[Atom(name)] := d
  END D;

  PROCEDURE UrlPart(o: INTEGER; name: ARRAY OF CHAR; from, to: INTEGER);   (* location.name := pageUrl[from .. to) *)
    VAR n, s: INTEGER;
  BEGIN n := 0; AddS(tb, n, pageUrl, from, to); s := NewStr(tb, n); SetOwn(o, Atom(name), kS, s, 0.0)
  END UrlPart;

  PROCEDURE InitDom(url: ARRAY OF CHAR);
    VAR o, i, n, k, h, ps, q, hs: INTEGER; b: ARRAY 2000 OF CHAR;
  BEGIN
    aTag := Atom("#tag"); aKids := Atom("#kids"); aAttrs := Atom("#attrs"); aParent := Atom("#parent"); aText := Atom("#text");
    aOn := Atom("#on"); aStyle := Atom("#style"); aDoc := Atom("#document"); aHText := aText; aFrag := Atom("#document-fragment");
    aEl := Atom("#el"); aValue := Atom("#value"); aStop := Atom("#stop"); aStopNow := Atom("#stopnow"); aTimers := Atom("#timers");
    aCookie := Atom("#cookie"); aFn := Atom("#fn"); aDue := Atom("#due"); aEvery := Atom("#every"); aTid := Atom("#tid"); aDead := Atom("#dead");
    aClass := Atom("class"); aId := Atom("id"); aOnclick := Atom("onclick"); aStyleA := Atom("style"); aType := Atom("type");
    aTarget := Atom("target"); aCurTarget := Atom("currentTarget"); aPrevented := Atom("defaultPrevented"); aHidden := Atom("hidden");
    aClick := Atom("click"); aCss := Atom("#css"); aDisplay := Atom("display"); aNone := Atom("none"); aHref := Atom("href"); aRole := Atom("role");
    aLabel := Atom("aria-label"); aTitle := Atom("title"); aSrc := Atom("src"); aBody := Atom("body"); aHead := Atom("head");
    aHtml := Atom("html"); aScript := Atom("script"); aLocation := Atom("location"); aInput := Atom("input");
    Fls("area base br col embed hr img input link meta source track wbr param keygen", fVoid);
    Fls("script style textarea title noscript xmp", fRaw); Fls("textarea title", fRc);
    Fls("address article aside blockquote details dialog div dl fieldset figcaption figure footer form h1 h2 h3 h4 h5 h6", fClosesP);
    Fls("header hgroup hr main menu nav ol p pre section table ul", fClosesP);
    Fl("li", fLi); Fls("ul ol menu", fUlOl); Fls("dt dd", fDtDd); Fl("dl", fDl); Fl("tr", fTr); Fls("table tbody thead tfoot", fTableBox);
    Fls("td th", fCell); Fls("option optgroup", fOpt); Fls("script template", fHide); Fl("p", fP); Fl("button", fButton);
    D("tagName", dTagName); D("nodeName", dNodeName); D("nodeType", dNodeType); D("id", dId); D("className", dClassName);
    D("textContent", dTextContent); D("innerText", dInnerText); D("innerHTML", dInnerHTML); D("outerHTML", dOuterHTML);
    D("children", dChildren); D("childNodes", dChildNodes); D("firstChild", dFirstChild); D("lastChild", dLastChild);
    D("firstElementChild", dFirstEl); D("lastElementChild", dLastEl); D("parentNode", dParentNode); D("parentElement", dParentEl);
    D("nextSibling", dNextSib); D("previousSibling", dPrevSib); D("nextElementSibling", dNextEl); D("previousElementSibling", dPrevEl);
    D("childElementCount", dChildCount); D("style", dStyle); D("classList", dClassList); D("value", dValue); D("title", dTitle);
    D("hidden", dHidden); D("checked", dChecked); D("disabled", dDisabled); D("selected", dSelected); D("nodeValue", dNodeValue);
    D("data", dNodeValue); D("body", dBody); D("head", dHead); D("documentElement", dDocEl); D("readyState", dReadyState);
    D("cookie", dCookie); D("URL", dURL); D("ownerDocument", dOwnerDoc); D("isConnected", dConnected); D("dataset", dDataset);
    D("location", dLocation); D("defaultView", dDefaultView); D("currentScript", dCurScript);
    Ds("href src name type alt placeholder rel target lang dir action method content", dAttrStr);
    D("getElementById", xGetById); D("querySelector", xQuery); D("querySelectorAll", xQueryAll); D("getElementsByTagName", xByTag);
    D("getElementsByClassName", xByClass); D("getElementsByName", xGetByName); D("createElement", xCreate);
    D("createTextNode", xCreateText); D("createDocumentFragment", xFragment); D("appendChild", xAppend); D("removeChild", xRemoveChild);
    D("insertBefore", xInsertBefore); D("replaceChild", xReplaceChild); D("setAttribute", xSetAttr); D("getAttribute", xGetAttr);
    D("removeAttribute", xRemoveAttr); D("hasAttribute", xHasAttr); D("toggleAttribute", xToggleAttr);
    D("addEventListener", xListen); D("removeEventListener", xUnlisten); D("remove", xRemove); D("append", xAppendN);
    D("prepend", xPrepend); D("after", xAfter); D("before", xBefore); D("replaceWith", xReplaceWith); D("closest", xClosest);
    D("matches", xMatches); D("contains", xContains); D("hasChildNodes", xHasKids); D("cloneNode", xClone); D("write", xWrite);
    D("writeln", xWriteln); D("click", xClick); D("insertAdjacentHTML", xAdjacent); D("getBoundingClientRect", xRect);
    Ds("focus blur scrollIntoView select setSelectionRange", xNoop);
    (* the page's url *)
    n := 0; WHILE (n < LEN(url)) & (url[n] # 0X) & (n < 1999) DO b[n] := url[n]; INC(n) END; pageUrl := NewStr(b, n);
    (* the window: the global object *)
    G("window", kO, global); G("self", kO, global); G("parent", kO, global); G("top", kO, global);
    document := NewNode(aDoc); SetRoot(document); G("document", kO, document);
    M(global, "addEventListener", xListen); M(global, "removeEventListener", xUnlisten);
    M(global, "setTimeout", xTimeout); M(global, "setInterval", xInterval); M(global, "clearTimeout", xClear);
    M(global, "clearInterval", xClear); M(global, "requestAnimationFrame", xFrame); M(global, "cancelAnimationFrame", xClear);
    M(global, "queueMicrotask", xMicro); M(global, "alert", xAlert); M(global, "confirm", xConfirm); M(global, "prompt", xPrompt);
    M(global, "getComputedStyle", xComputed); M(global, "matchMedia", xMedia);
    M(global, "encodeURIComponent", xEncURI); M(global, "encodeURI", xEncURI + 10); M(global, "decodeURIComponent", xDecURI);
    M(global, "decodeURI", xDecURI); M(global, "scrollTo", xNoop); M(global, "scroll", xNoop); M(global, "scrollBy", xNoop);
    M(global, "focus", xNoop); M(global, "blur", xNoop); M(global, "postMessage", xNoop);
    G("innerWidth", kI, 412); G("innerHeight", kI, 892); G("outerWidth", kI, 412); G("outerHeight", kI, 892);
    G("devicePixelRatio", kI, 2); G("scrollX", kI, 0); G("scrollY", kI, 0); G("pageXOffset", kI, 0); G("pageYOffset", kI, 0);
    o := NewObj(oPlain, objectProto); G("performance", kO, o); M(o, "now", xNow);
    o := NewObj(oPlain, objectProto); G("Date", kO, o); M(o, "now", xNow);
    o := NewObj(oPlain, objectProto); G("screen", kO, o); SetOwn(o, Atom("width"), kI, 412, 0.0); SetOwn(o, Atom("height"), kI, 892, 0.0);
    o := NewObj(oPlain, objectProto); G("navigator", kO, o);
    i := 0; AddStr(tb, i, "Mozilla/5.0 (Linux; Android 14) Ozana/9 ZyN7/2"); k := NewStr(tb, i); SetOwn(o, Atom("userAgent"), kS, k, 0.0);
    SetOwn(o, Atom("language"), kS, AtomStr(Atom("ro-RO")), 0.0); SetOwn(o, Atom("platform"), kS, AtomStr(Atom("Linux")), 0.0);
    SetOwn(o, Atom("onLine"), kB, 1, 0.0); SetOwn(o, Atom("cookieEnabled"), kB, 0, 0.0);
    o := NewObj(oPlain, objectProto); G("localStorage", kO, o);
    M(o, "getItem", xGetItem); M(o, "setItem", xSetItem); M(o, "removeItem", xRemoveItem); M(o, "clear", xClearItems);
    o := NewObj(oPlain, objectProto); G("sessionStorage", kO, o);
    M(o, "getItem", xGetItem); M(o, "setItem", xSetItem); M(o, "removeItem", xRemoveItem); M(o, "clear", xClearItems);
    (* location: the parts of the url *)
    o := NewObj(oPlain, objectProto); G("location", kO, o); SetOwn(o, aHref, kS, pageUrl, 0.0);
    M(o, "assign", xAssign); M(o, "replace", xAssign); M(o, "reload", xNoop);
    k := 0; WHILE (k < n) & (b[k] # ":") DO INC(k) END;   (* https: *)
    IF k < n THEN
      UrlPart(o, "protocol", 0, k + 1); h := k + 1; WHILE (h < n) & (b[h] = "/") DO INC(h) END;
      ps := h; WHILE (ps < n) & (b[ps] # "/") & (b[ps] # "?") & (b[ps] # "#") DO INC(ps) END;
      UrlPart(o, "host", h, ps); q := h; WHILE (q < ps) & (b[q] # ":") DO INC(q) END; UrlPart(o, "hostname", h, q);
      UrlPart(o, "origin", 0, ps);
      q := ps; WHILE (q < n) & (b[q] # "?") & (b[q] # "#") DO INC(q) END;
      IF q > ps THEN UrlPart(o, "pathname", ps, q) ELSE SetOwn(o, Atom("pathname"), kS, AtomStr(Atom("/")), 0.0) END;
      hs := q; WHILE (hs < n) & (b[hs] # "#") DO INC(hs) END;
      UrlPart(o, "search", q, hs); UrlPart(o, "hash", hs, n)
    END;
    vnow := 0; timerSeq := 0; runs := 0; dirty := FALSE; anyDelegate := FALSE; curScript := -1; docState := Atom("loading")
  END InitDom;

  PROCEDURE LoadHtml(name: ARRAY OF CHAR): BOOLEAN;   (* the page into hb; FALSE: not there, or too big *)
    VAR h, c: INTEGER; ok: BOOLEAN;
  BEGIN
    hn := 0; h := Fisier.Deschide(name); ok := h >= 0;
    IF ok THEN
      c := Fisier.Citeste(h);
      WHILE (c >= 0) & (hn < HB DIV 2) DO hb[hn] := CHR(c); INC(hn); c := Fisier.Citeste(h) END;
      ok := c < 0; Fisier.Gata(h)
    END;
    hb[hn] := 0X; hTop := hn + 1
    RETURN ok
  END LoadHtml;

  PROCEDURE HasScripts(): BOOLEAN;   (* <script somewhere, with code in it *)
    VAR i: INTEGER; found: BOOLEAN; c: CHAR;
  BEGIN
    i := 0; found := FALSE;
    WHILE ~found & (i + 8 < hn) DO
      IF hb[i] = "<" THEN
        c := hb[i + 1]; IF (c = "s") OR (c = "S") THEN found := HbIs(i + 1, "script") OR HbIs(i + 1, "SCRIPT") END
      END;
      INC(i)
    END
    RETURN found
  END HasScripts;

  PROCEDURE IsJs(e: INTEGER): BOOLEAN;   (* a script that is JavaScript (written in the page, or from elsewhere) *)
  BEGIN
    RETURN ((AttrP(e, aType) < 0) OR (ALen(AttrP(e, aType)) = 0) OR AttrIs(e, aType, "text/javascript")
      OR AttrIs(e, aType, "application/javascript") OR AttrIs(e, aType, "application/ecmascript"))
  END IsJs;

  PROCEDURE SrcOf(e: INTEGER; VAR s: ARRAY OF CHAR);   (* the address in src= (as written in the page) *)
    VAR p, n, k: INTEGER;
  BEGIN
    p := AttrP(e, aSrc); n := 0;
    IF p >= 0 THEN n := 0; AddAttr(p, tb, n); IF n > LEN(s) - 1 THEN n := 0 END; FOR k := 0 TO n - 1 DO s[k] := tb[k] END END;
    s[n] := 0X
  END SrcOf;

  PROCEDURE Has(VAR s: ARRAY OF CHAR; t: ARRAY OF CHAR): BOOLEAN;   (* t is in s *)
    VAR i, j: INTEGER; found: BOOLEAN;
  BEGIN
    found := FALSE; i := 0;
    WHILE ~found & (s[i] # 0X) DO
      j := 0; WHILE (t[j] # 0X) & (s[i + j] = t[j]) DO INC(j) END;
      found := t[j] = 0X; INC(i)
    END
    RETURN found
  END Has;

  PROCEDURE Tracker(VAR s: ARRAY OF CHAR): BOOLEAN;   (* ads and counting of visitors: she does not fetch them *)
  BEGIN
    RETURN Has(s, "googletagmanager") OR Has(s, "google-analytics") OR Has(s, "doubleclick") OR Has(s, "googlesyndication")
      OR Has(s, "adsystem") OR Has(s, "facebook") OR Has(s, "chartbeat") OR Has(s, "scorecardresearch") OR Has(s, "taboola")
      OR Has(s, "outbrain") OR Has(s, "hotjar") OR Has(s, "criteo") OR Has(s, "adnxs") OR Has(s, "prebid") OR Has(s, "/ads")
      OR Has(s, "analytics") OR Has(s, "optimizely") OR Has(s, "segment.") OR Has(s, "newrelic") OR Has(s, "onetrust")
  END Tracker;

  PROCEDURE NeedOf(VAR s: ARRAY OF CHAR): INTEGER;   (* which of the scripts from elsewhere s is; -1 *)
    VAR k, r, i: INTEGER;
  BEGIN
    r := -1; k := 0;
    WHILE (r < 0) & (k < needN) DO
      i := 0; WHILE (needUrl[k][i] # 0X) & (needUrl[k][i] = s[i]) DO INC(i) END;
      IF needUrl[k][i] = s[i] THEN r := k END; INC(k)
    END
    RETURN r
  END NeedOf;

  PROCEDURE LoadScript(k: INTEGER): INTEGER;   (* zsK.js into hob: its length; -1 when it is not there *)
    VAR h, c, n: INTEGER; nm: ARRAY 16 OF CHAR;
  BEGIN
    nm := "zs00.js"; nm[2] := CHR(ORD("0") + k DIV 10); nm[3] := CHR(ORD("0") + k MOD 10);
    n := -1; h := Fisier.Deschide(nm);
    IF h >= 0 THEN
      n := 0; c := Fisier.Citeste(h); WHILE (c >= 0) & (n < HOB - 1) DO hob[n] := CHR(c); INC(n); c := Fisier.Citeste(h) END;
      Fisier.Gata(h)
    END
    RETURN n
  END LoadScript;

  PROCEDURE RunScripts(VAR nRun, nOut: INTEGER);   (* the page's scripts, in order (with full: those from elsewhere too) *)
    VAR list, j, e, p, t, s, k, x, n, i: INTEGER; u: ARRAY 600 OF CHAR;
  BEGIN
    nRun := 0; nOut := 0;
    list := NewArr(); SetOwn(document, Atom("#scripts"), kO, list, 0.0); s := AtomStr(aScript); x := Search(document, 2, s, list);
    FOR j := 0 TO oLen[list] - 1 DO
      p := ArrGet(list, j); e := pI[p];
      IF IsJs(e) & Inside(e, document) & (AttrP(e, aSrc) >= 0) THEN   (* from elsewhere (ZyN7 step 3) *)
        SrcOf(e, u);
        IF (u[0] # 0X) & ~Tracker(u) THEN
          IF ~full THEN
            INC(nOut); IF (needN < NNEED) & (NeedOf(u) < 0) THEN i := 0; WHILE u[i] # 0X DO needUrl[needN][i] := u[i]; INC(i) END; needUrl[needN][i] := 0X; INC(needN) END
          ELSE
            k := NeedOf(u); n := -1; IF k >= 0 THEN n := LoadScript(k) END;
            IF n >= 0 THEN
              curScript := e;
              IF RunCode(hob, 0, n) THEN INC(nRun)
              ELSE k := 0; AddStr(tb, k, "ZyN7: no more room for "); AddStr(tb, k, u); WriteOut(tb, k)
              END;
              TopReset
            ELSE INC(nOut)
            END
          END
        END
      ELSIF IsJs(e) & Inside(e, document) THEN
        t := KidAt(e, 0); p := -1; IF t >= 0 THEN p := FindOwn(t, aText) END;
        IF (p >= 0) & (pK[p] = kI) THEN
          curScript := e;
          IF RunCode(hb, pI[p], FLOOR(pR[p])) THEN INC(nRun)
          ELSE k := 0; AddStr(tb, k, "ZyN7: a script too long for her"); WriteOut(tb, k)
          END;
          TopReset
        END
      END
    END;
    curScript := -1
  END RunScripts;

  PROCEDURE NavTarget(): INTEGER;   (* the address the scripts went to (location.href = ...); noStr *)
    VAR p, o, r: INTEGER;
  BEGIN
    r := noStr; p := FindOwn(global, aLocation);
    IF (p >= 0) & (pK[p] = kS) THEN r := pI[p]
    ELSIF (p >= 0) & (pK[p] = kO) THEN
      o := pI[p]; p := FindOwn(o, aHref);
      IF (p >= 0) & (pK[p] = kS) & ~SameStr(pI[p], pageUrl) THEN r := pI[p] END
    END
    RETURN r
  END NavTarget;

  (* ---------- CSS (ZyN7Dom7): the rules of <style> that hide (display: none, visibility: hidden) or show ---------- *)

  PROCEDURE CLow(k: INTEGER): CHAR;
    VAR c: CHAR;
  BEGIN c := cssB[k]; IF (c >= "A") & (c <= "Z") THEN c := CHR(ORD(c) + 32) END
    RETURN c
  END CLow;

  PROCEDURE CIs(k, to: INTEGER; w: ARRAY OF CHAR): BOOLEAN;   (* cssB at k starts with w (small letters) *)
    VAR i: INTEGER;
  BEGIN i := 0; WHILE (w[i] # 0X) & (k + i < to) & (CLow(k + i) = w[i]) DO INC(i) END
    RETURN w[i] = 0X
  END CIs;

  PROCEDURE CFind(from, to: INTEGER; w: ARRAY OF CHAR): INTEGER;   (* where w is in cssB[from .. to); -1 *)
    VAR k: INTEGER;
  BEGIN k := from; WHILE (k < to) & ~CIs(k, to, w) DO INC(k) END; IF k >= to THEN k := -1 END
    RETURN k
  END CFind;

  PROCEDURE CSkip(VAR k: INTEGER; to: INTEGER);   (* spaces and comments *)
    VAR go: BOOLEAN;
  BEGIN
    go := TRUE;
    WHILE go & (k < to) DO
      IF IsSpace(cssB[k]) THEN INC(k)
      ELSIF (cssB[k] = "/") & (k + 1 < to) & (cssB[k + 1] = "*") THEN
        k := k + 2; WHILE (k + 1 < to) & ~((cssB[k] = "*") & (cssB[k + 1] = "/")) DO INC(k) END; k := k + 2
      ELSE go := FALSE
      END
    END
  END CSkip;

  PROCEDURE CBlockEnd(k, to: INTEGER): INTEGER;   (* cssB[k] is a {: where its } is (after it) *)
    VAR d: INTEGER;
  BEGIN
    d := 0;
    REPEAT
      IF cssB[k] = "{" THEN INC(d) ELSIF cssB[k] = "}" THEN DEC(d) END; INC(k)
    UNTIL (d = 0) OR (k >= to)
    RETURN k
  END CBlockEnd;

  PROCEDURE CNum(k, to: INTEGER): INTEGER;   (* the width after "max-width:" (px; em as 16 px); -1 *)
    VAR n: INTEGER; em: BOOLEAN;
  BEGIN
    WHILE (k < to) & ((cssB[k] = ":") OR IsSpace(cssB[k])) DO INC(k) END;
    n := -1; IF (k < to) & (cssB[k] >= "0") & (cssB[k] <= "9") THEN n := 0 END;
    WHILE (k < to) & (cssB[k] >= "0") & (cssB[k] <= "9") DO n := n * 10 + ORD(cssB[k]) - ORD("0"); INC(k) END;
    WHILE (k < to) & ((cssB[k] >= "0") & (cssB[k] <= "9") OR (cssB[k] = ".")) DO INC(k) END;
    em := CIs(k, to, "em") OR CIs(k, to, "rem"); IF em & (n >= 0) THEN n := n * 16 END
    RETURN n
  END CNum;

  PROCEDURE MediaOk(from, to: INTEGER): BOOLEAN;   (* @media ...: true on a phone (a screen about 400 px wide, standing) *)
    VAR ok: BOOLEAN; k, n: INTEGER;
  BEGIN
    ok := ~((CFind(from, to, "print") >= 0) & (CFind(from, to, "screen") < 0));
    IF CFind(from, to, "landscape") >= 0 THEN ok := FALSE END;
    IF CFind(from, to, "prefers-color-scheme") >= 0 THEN ok := FALSE END;
    k := CFind(from, to, "max-width"); IF k >= 0 THEN n := CNum(k + 9, to); IF (n >= 0) & (n < 400) THEN ok := FALSE END END;
    k := CFind(from, to, "min-width"); IF k >= 0 THEN n := CNum(k + 9, to); IF n > 400 THEN ok := FALSE END END
    RETURN ok
  END MediaOk;

  PROCEDURE CssDisp(from, to: INTEGER): INTEGER;   (* the declarations cssB[from .. to): 1 hide, 2 show, 0 neither *)
    VAR k, r, v: INTEGER;
  BEGIN
    r := 0; k := from;
    WHILE k < to DO
      IF CIs(k, to, "display") & ((k = from) OR ~((CLow(k - 1) >= "a") & (CLow(k - 1) <= "z") OR (cssB[k - 1] = "-"))) THEN
        v := k + 7; WHILE (v < to) & IsSpace(cssB[v]) DO INC(v) END;
        IF (v < to) & (cssB[v] = ":") THEN
          INC(v); WHILE (v < to) & IsSpace(cssB[v]) DO INC(v) END;
          IF CIs(v, to, "none") THEN r := 1 ELSE r := 2 END
        END
      ELSIF CIs(k, to, "visibility") THEN
        v := k + 10; WHILE (v < to) & ((cssB[v] = ":") OR IsSpace(cssB[v])) DO INC(v) END;
        IF CIs(v, to, "hidden") OR CIs(v, to, "collapse") THEN r := 1 END
      END;
      INC(k)
    END
    RETURN r
  END CssDisp;

  PROCEDURE CssSel(from, to, disp: INTEGER);   (* one selector (no commas) of a rule that hides or shows *)
    VAR k, sp, d: INTEGER; ok: BOOLEAN; c: CHAR;
  BEGIN
    WHILE (from < to) & IsSpace(cssB[from]) DO INC(from) END;
    WHILE (to > from) & IsSpace(cssB[to - 1]) DO DEC(to) END;
    ok := (from < to) & (cssR < NCSS); k := from; sp := 0; d := 0;
    WHILE ok & (k < to) DO   (* what ZyN7 cannot judge: :hover, :not(...), ::before, + and ~ *)
      c := cssB[k];
      IF c = "[" THEN INC(d) ELSIF c = "]" THEN DEC(d)
      ELSIF d = 0 THEN
        IF (c = "+") OR (c = "~") OR (c = "(") OR (c = "@") THEN ok := FALSE
        ELSIF c = ":" THEN ok := CIs(k, to, ":first-child") OR CIs(k, to, ":last-child"); IF ok THEN INC(sp, 10) END
        ELSIF c = "#" THEN INC(sp, 100)
        ELSIF c = "." THEN INC(sp, 10)
        ELSIF ((c >= "a") & (c <= "z") OR (c >= "A") & (c <= "Z")) & ((k = from) OR IsSpace(cssB[k - 1]) OR (cssB[k - 1] = ">")) THEN INC(sp)
        END
      END;
      IF c = "[" THEN INC(sp, 10) END;
      INC(k)
    END;
    IF ok THEN cFrom[cssR] := from; cTo[cssR] := to; cDisp[cssR] := disp; cSpec[cssR] := sp; INC(cssR) END
  END CssSel;

  PROCEDURE CssRules(from, to: INTEGER; on: BOOLEAN);   (* the rules in cssB[from .. to) *)
    VAR k, s, e, b, disp, d: INTEGER;
  BEGIN
    k := from;
    WHILE k < to DO
      CSkip(k, to);
      IF k < to THEN
        IF cssB[k] = "@" THEN
          s := k; WHILE (k < to) & (cssB[k] # "{") & (cssB[k] # ";") DO INC(k) END;
          IF (k < to) & (cssB[k] = "{") THEN
            e := CBlockEnd(k, to);
            IF CIs(s, to, "@media") THEN CssRules(k + 1, e - 1, on & MediaOk(s + 6, k))
            ELSIF CIs(s, to, "@supports") THEN CssRules(k + 1, e - 1, on)
            END;
            k := e
          ELSE INC(k)
          END
        ELSIF cssB[k] = "}" THEN INC(k)
        ELSE
          s := k; WHILE (k < to) & (cssB[k] # "{") DO INC(k) END;
          IF k < to THEN
            b := k; e := CBlockEnd(k, to);
            disp := 0; IF on THEN disp := CssDisp(b + 1, e - 1) END;
            IF disp # 0 THEN   (* its selectors, one by one *)
              d := 0; k := s;
              WHILE k < b DO
                IF cssB[k] = "(" THEN INC(d) ELSIF cssB[k] = ")" THEN DEC(d)
                ELSIF (cssB[k] = ",") & (d = 0) THEN CssSel(s, k, disp); s := k + 1
                END;
                INC(k)
              END;
              CssSel(s, b, disp)
            END;
            k := e
          END
        END
      END
    END
  END CssRules;

  PROCEDURE CssFile(e: INTEGER);   (* <link rel=stylesheet href=...>: asked (Needs), or its text into cssB (full) *)
    VAR p, n, k, i: INTEGER; u: ARRAY 600 OF CHAR;
  BEGIN
    p := AttrP(e, aHref); n := 0; IF p >= 0 THEN AddAttr(p, tb, n); IF n > 599 THEN n := 0 END END;
    FOR k := 0 TO n - 1 DO u[k] := tb[k] END; u[n] := 0X;
    IF (n > 0) & ~Has(u, "font") & ~Has(u, "print") THEN
      IF ~full THEN
        IF (cssF < NCSSF) & (needN < NNEED) & (NeedOf(u) < 0) THEN
          i := 0; WHILE u[i] # 0X DO needUrl[needN][i] := u[i]; INC(i) END; needUrl[needN][i] := 0X; INC(needN); INC(cssF)
        END
      ELSE
        k := NeedOf(u); n := -1; IF k >= 0 THEN n := LoadScript(k) END;
        i := 0; WHILE (i < n) & (cssN < CSSB - 1) DO cssB[cssN] := hob[i]; INC(cssN); INC(i) END;
        IF cssN < CSSB - 1 THEN cssB[cssN] := 0AX; INC(cssN) END
      END
    END
  END CssFile;

  PROCEDURE CssTake(e: INTEGER);   (* the <style> and <link rel=stylesheet> elements under e: their text into cssB *)
    VAR a, p, m: INTEGER;
  BEGIN
    IF (TagOf(e) = Atom("link")) & AttrIs(e, Atom("rel"), "stylesheet") THEN
      m := AttrP(e, Atom("media"));
      IF (m < 0) OR AttrIs(e, Atom("media"), "screen") OR AttrIs(e, Atom("media"), "all") THEN CssFile(e) END
    ELSIF TagOf(e) = Atom("style") THEN
      m := AttrP(e, Atom("media"));
      IF (m < 0) OR AttrIs(e, Atom("media"), "screen") OR AttrIs(e, Atom("media"), "all") THEN
        TextOf(e, FALSE, cssB, cssN); IF cssN < CSSB - 1 THEN cssB[cssN] := 0AX; INC(cssN) END
      END
    ELSIF TagOf(e) # aHText THEN
      a := ObjOf(e, aKids);
      IF a >= 0 THEN p := oFirst[a]; WHILE p >= 0 DO IF pK[p] = kO THEN CssTake(pI[p]) END; p := pNext[p] END END
    END
  END CssTake;

  PROCEDURE CssLoad;   (* after the page is parsed: its CSS that hides or shows *)
    VAR k, n, m, r, i: INTEGER;
  BEGIN
    cssN := 0; cssR := 0; cssF := 0; aCss := Atom("#css"); CssTake(document);
    IF cssN > 0 THEN CssRules(0, cssN, TRUE) END;
    m := 0; r := 0;   (* only the selectors stay, in a small string of JavaScript *)
    FOR k := 0 TO cssR - 1 DO
      n := cTo[k] - cFrom[k];
      IF m + n + 1 < CSSSEL THEN
        FOR i := 0 TO n - 1 DO cssSel[m + i] := cssB[cFrom[k] + i] END; cssSel[m + n] := " ";
        cFrom[r] := m; cTo[r] := m + n; cDisp[r] := cDisp[k]; cSpec[r] := cSpec[k]; INC(r); m := m + n + 1
      END
    END;
    cssR := r; cssStr := noStr;
    IF cssR > 0 THEN cssStr := NewStr(cssSel, m); SetOwn(global, aCss, kS, cssStr, 0.0) END
  END CssLoad;

  PROCEDURE CssMark(e: INTEGER);   (* each element under e that the CSS hides gets #css (Ser leaves it out) *)
    VAR a, p, k, best, bs, st: INTEGER; hide: BOOLEAN;
  BEGIN
    IF IsElement(e) THEN
      best := 0; bs := -1;
      FOR k := 0 TO cssR - 1 DO
        IF (cSpec[k] >= bs) & MatchCx(e, cssStr, cFrom[k], cTo[k]) THEN best := cDisp[k]; bs := cSpec[k] END
      END;
      hide := best = 1;
      IF (AttrP(e, aStyleA) >= 0) OR (ObjOf(e, aStyle) >= 0) THEN   (* the element's own style is stronger *)
        st := StyleOf(e); p := FindOwn(st, aDisplay);
        IF (p >= 0) & (pK[p] = kS) & (SLen(pI[p]) > 0) THEN hide := SameStr(pI[p], AtomStr(aNone)) END
      END;
      IF hide THEN SetOwn(e, aCss, kB, 1, 0.0) ELSIF FindOwn(e, aCss) >= 0 THEN DelOwn(e, aCss) END
    ELSE hide := FALSE
    END;
    IF ~hide & (TagOf(e) # aHText) THEN
      a := ObjOf(e, aKids);
      IF a >= 0 THEN p := oFirst[a]; WHILE p >= 0 DO IF pK[p] = kO THEN CssMark(pI[p]) END; p := pNext[p] END END
    END
  END CssMark;

  PROCEDURE HasCss(): BOOLEAN;   (* <style somewhere, or style="display: none": the page goes through ZyN7Dom too *)
    VAR i: INTEGER; found: BOOLEAN;
  BEGIN
    i := 0; found := FALSE;
    WHILE ~found & (i + 8 < hn) DO
      IF (hb[i] = "<") & ((hb[i + 1] = "s") OR (hb[i + 1] = "S")) THEN found := HbIs(i + 1, "style") OR HbIs(i + 1, "STYLE")
      ELSIF (hb[i] = ":") & ((hb[i + 1] = "n") OR (hb[i + 2] = "n")) THEN found := HbIs(i + 1, "none") OR HbIs(i + 2, "none")
      ELSIF (hb[i] = "y") & (i >= 2) THEN found := HbIs(i - 2, "stylesheet")
      END;
      INC(i)
    END
    RETURN found
  END HasCss;

  PROCEDURE WritePage(outFile: ARRAY OF CHAR): BOOLEAN;
    VAR h, k: INTEGER; old: BOOLEAN;
  BEGIN
    hon := 0; anyDelegate := anyDelegate OR Listens(global, aClick) OR Listens(document, aClick);
    old := noGc; SetNoGc(TRUE); CssMark(document); SetNoGc(old);
    Ser(document, TRUE, FALSE, FALSE);
    CloseOut; conH := -1;   (* the console is closed first *)
    h := Fisier.Creeaza(outFile);
    IF h >= 0 THEN FOR k := 0 TO hon - 1 DO Fisier.Scrie(h, ORD(hob[k])) END; Fisier.Gata(h) END
    RETURN h >= 0
  END WritePage;

  PROCEDURE Note(s: ARRAY OF CHAR; v: INTEGER);
    VAR n: INTEGER;
  BEGIN n := 0; AddStr(tb, n, s); AddInt(tb, n, v); WriteOut(tb, n)
  END Note;

  PROCEDURE ConMore(consoleFile: ARRAY OF CHAR);   (* the console again, keeping what the page wrote before (a tap, a fetch) *)
    VAR h, c, n, k: INTEGER;
  BEGIN
    n := 0; h := Fisier.Deschide(consoleFile);
    IF h >= 0 THEN c := Fisier.Citeste(h); WHILE (c >= 0) & (n < 200000) DO hob[n] := CHR(c); INC(n); c := Fisier.Citeste(h) END; Fisier.Gata(h) END;
    conH := OpenOut(consoleFile);
    FOR k := 0 TO n - 1 DO OutByte(ORD(hob[k])) END
  END ConMore;

  PROCEDURE TapPath(n: INTEGER): BOOLEAN;   (* the tap on node n is kept as the way to it from the document *)
    VAR a, p, k, e, d, i, t: INTEGER; ok: BOOLEAN; path: ARRAY 48 OF INTEGER;
  BEGIN
    ok := tapN < 64; e := n; d := 0;
    WHILE ok & (e # document) DO
      a := ObjOf(e, aParent); ok := (a >= 0) & (d < 48);
      IF ok THEN
        p := ObjOf(a, aKids); k := -1; i := 0;
        IF p >= 0 THEN t := oFirst[p]; WHILE (t >= 0) & (k < 0) DO IF (pK[t] = kO) & (pI[t] = e) THEN k := i END; INC(i); t := pNext[t] END END;
        ok := k >= 0; path[d] := k; INC(d); e := a
      END
    END;
    IF ok THEN FOR i := 0 TO d - 1 DO tapP[tapN][i] := path[d - 1 - i] END; tapL[tapN] := d; INC(tapN) END
    RETURN ok
  END TapPath;

  PROCEDURE TapNode(k: INTEGER): INTEGER;   (* the node of tap k, in the page as it is now; -1 *)
    VAR e, i, a, p: INTEGER;
  BEGIN
    e := document; i := 0;
    WHILE (e >= 0) & (i < tapL[k]) DO
      a := ObjOf(e, aKids); e := -1;
      IF a >= 0 THEN p := ArrGet(a, tapP[k][i]); IF (p >= 0) & (pK[p] = kO) THEN e := pI[p] END END;
      INC(i)
    END
    RETURN e
  END TapNode;

  PROCEDURE Go(outFile, consoleFile, url: ARRAY OF CHAR): INTEGER;   (* the page in hb, from the start *)
    VAR r, nRun, nOut, x: INTEGER; b: BOOLEAN;
  BEGIN
    r := 0; INC(zGen); fN := 0; fMiss := FALSE;
    x := 0; WHILE (x < 599) & (x < LEN(url)) & (url[x] # 0X) DO pUrl[x] := url[x]; INC(x) END; pUrl[x] := 0X;
    Start(-1); conH := OpenOut(consoleFile); InitDom(url); SetLimit(3000000); hTop := hn + 1;
    ParseHtml(0, hn, document); dirty := FALSE;
    IF ~err THEN
      IF ~full THEN needN := 0 END; CssLoad;
      RunScripts(nRun, nOut);
      docState := Atom("interactive"); b := Dispatch(document, Atom("DOMContentLoaded"), TRUE); TopReset;
      docState := Atom("complete"); b := Dispatch(global, Atom("load"), FALSE); TopReset;
      RunTimers(5000); TopReset;
      Note("ZyN7: scripts run ", nRun);
      IF (nOut > 0) & ~full THEN Note("ZyN7: scripts from elsewhere, to fetch: ", needN)
      ELSIF nOut > 0 THEN Note("ZyN7: scripts from elsewhere that did not come: ", nOut)
      END;
      FOR x := 0 TO tapN - 1 DO   (* the page runs again (its fetches came): the taps again, in their order *)
        nRun := TapNode(x);
        IF (nRun >= 0) & (oK[nRun] = oElem) THEN SetOwn(global, Atom("#tap"), kO, nRun, 0.0); b := Dispatch(nRun, aClick, TRUE); TopReset; RunTimers(2000); TopReset END
      END;
      Note("ZyN7: loop turns ", Steps()); fMiss := awaitMiss & (fN > 0);
      IF cssR > 0 THEN dirty := TRUE; Note("ZyN7: CSS rules that hide or show ", cssR) END;
      IF fCame > fN THEN fCame := fN END;
      x := NavTarget();
      IF x # noStr THEN r := 2 ELSIF dirty & WritePage(outFile) THEN r := 1 END
    ELSE TopReset
    END;
    CloseOut; conH := -1
    RETURN r
  END Go;

  PROCEDURE Page*(inFile, outFile, consoleFile, url: ARRAY OF CHAR): INTEGER;
    (* the page as it came, with its scripts written in it. 0: nothing to do (no scripts, nothing changed): show inFile as
       it is; 1: the page, after its scripts, is in outFile; 2: the scripts went to another address: Target gives it.
       After it, Needs: the scripts from elsewhere; fetched into zs00.js, zs01.js ..., Full runs the page with them. *)
    VAR r: INTEGER;
  BEGIN
    r := 0; full := FALSE; needN := 0; have := FALSE; fCame := 0; tapN := 0; fullDone := FALSE;
    IF LoadHtml(inFile) & (HasScripts() OR HasCss()) THEN have := TRUE; r := Go(outFile, consoleFile, url) ELSE INC(zGen) END
    RETURN r
  END Page;

  PROCEDURE Needs*(): INTEGER;   (* how many scripts from elsewhere the last Page wants (ads and counters left out) *)
  BEGIN RETURN needN
  END Needs;

  PROCEDURE NeedUrl*(k: INTEGER; VAR s: ARRAY OF CHAR);   (* the address of script k, as the page wrote it *)
    VAR i: INTEGER;
  BEGIN
    s[0] := 0X; IF (k >= 0) & (k < needN) THEN i := 0; WHILE (i < LEN(s) - 1) & (needUrl[k][i] # 0X) DO s[i] := needUrl[k][i]; INC(i) END; s[i] := 0X END
  END NeedUrl;

  PROCEDURE Full*(outFile, consoleFile, url: ARRAY OF CHAR): INTEGER;   (* the last page again, with the scripts from elsewhere that came *)
    VAR r: INTEGER;
  BEGIN
    r := 0; IF have THEN full := TRUE; fullDone := TRUE; r := Go(outFile, consoleFile, url); full := FALSE END
    RETURN r
  END Full;

  PROCEDURE LinkHref(e: INTEGER): INTEGER;   (* the a with a real href that e is in; -1 *)
    VAR r: INTEGER;
  BEGIN
    r := -1;
    WHILE (e >= 0) & (r < 0) DO
      IF (TagOf(e) = Atom("a")) & (AttrP(e, aHref) >= 0) & ~AttrStarts(e, aHref, "#") & ~AttrStarts(e, aHref, "javascript") THEN r := e END;
      e := ObjOf(e, aParent)
    END
    RETURN r
  END LinkHref;

  PROCEDURE Click*(g, n: INTEGER; outFile, consoleFile: ARRAY OF CHAR): INTEGER;
    (* a tap on node n of page g: 0: that page is not here any more; 1: the page again, in outFile; 2: go to Target *)
    VAR r, x, a: INTEGER; ok: BOOLEAN;
  BEGIN
    r := 0;
    IF (g = zGen) & (document >= 0) & (n >= 0) & (n < no) & (oK[n] = oElem) THEN
      ConMore(consoleFile); SetLimit(3000000); runs := 0; fMiss := FALSE;
      SetOwn(global, Atom("#tap"), kO, n, 0.0); ok := TapPath(n);
      ok := Dispatch(n, aClick, TRUE); TopReset; RunTimers(2000); TopReset;
      fMiss := awaitMiss & (fN > fCame);   (* an await of the tap waits for a fetch: when it came, page and taps again *)
      x := NavTarget(); a := LinkHref(n);
      IF x # noStr THEN r := 2
      ELSIF ok & (a >= 0) THEN x := AttrStr(a, aHref); SetOwn(global, aLocation, kS, x, 0.0); r := 2
      ELSIF WritePage(outFile) THEN r := 1
      END;
      CloseOut; conH := -1
    END
    RETURN r
  END Click;

  PROCEDURE FetchCame*(k, status: INTEGER; file, outFile, consoleFile: ARRAY OF CHAR): INTEGER;
    (* fetch k came (status 0: it did not): its promise settles, the page's .then run; 0 the page is the same, 1 again in
       outFile, 2 go to Target. When an await of the page waited for a fetch, the page runs again from the start once
       all its fetches came, now with their answers ready (as with the scripts from elsewhere) *)
    VAR r, a, p, h, c, n, x: INTEGER;
  BEGIN
    r := 0; a := ObjOf(global, Atom("#fetches"));
    IF (document >= 0) & (a >= 0) & (k >= 0) & (k < oLen[a]) & (k < NFETCH) THEN
      fSt[k] := status; n := 0;
      IF status # 0 THEN
        h := Fisier.Deschide(file);
        IF h >= 0 THEN c := Fisier.Citeste(h); WHILE (c >= 0) & (n < FANS) DO fAns[k][n] := CHR(c); INC(n); c := Fisier.Citeste(h) END; Fisier.Gata(h) END
      END;
      fAnsN[k] := n; IF k >= fCame THEN fCame := k + 1 END;
      IF fMiss & (fCame >= fN) THEN full := fullDone; r := Go(outFile, consoleFile, pUrl); full := FALSE
      ELSE
        ConMore(consoleFile); SetLimit(3000000); runs := 0; dirty := FALSE;
        p := ArrGet(a, k); p := pI[p]; SettleFetch(k, p);
        TopReset; RunTimers(2000); TopReset;
        x := NavTarget();
        IF x # noStr THEN r := 2 ELSIF dirty & WritePage(outFile) THEN r := 1 END;
        CloseOut; conH := -1
      END
    END
    RETURN r
  END FetchCame;

  PROCEDURE Target*(VAR s: ARRAY OF CHAR);   (* where the page wants to go (after Page or Click gave 2) *)
    VAR x, k, n: INTEGER;
  BEGIN
    x := NavTarget(); IF x = noStr THEN x := AtomStr(0) END; n := SLen(x); IF n > LEN(s) - 1 THEN n := LEN(s) - 1 END;
    FOR k := 0 TO n - 1 DO s[k] := SCh(x, k) END; s[n] := 0X;
    x := FindOwn(global, aLocation); IF (x >= 0) & (pK[x] = kO) THEN SetOwn(pI[x], aHref, kS, pageUrl, 0.0) END
  END Target;

  PROCEDURE Gen*(): INTEGER;   (* the number of the page now *)
  BEGIN RETURN zGen
  END Gen;

  PROCEDURE ElemMethod(key: INTEGER): INTEGER;   (* a method of the nodes: its native; 0 *)
    VAR m: INTEGER;
  BEGIN m := 0; IF (key >= 0) & (key < MA) & (domId[key] >= 600) THEN m := domId[key] END
    RETURN m
  END ElemMethod;

BEGIN
  Hooks(ElemGet, ElemSet, ElemMethod, NativeAll); document := -1; zGen := 0; conH := -1; needN := 0; full := FALSE; have := FALSE
END ZyN7Dom12.

MODULE ZyN7Dom12;  (* ZYN7 DOM 12 (2 Dec 2026): on ZyN7v7: the console is opened and written by the engine (OpenOut,
     OutByte, CloseOut): on the phone the handle of a file opened here did not work in the engine, so it stayed empty.
   ZYN7 DOM 11 (2 Dec 2026): the console is closed before the page is written: on the phone only
     one file is written at a time, so the console stayed empty.
   ZYN7 DOM 10 (2 Dec 2026): a tap or a fetch that came writes after what the page wrote in the
     console, no longer over it (Pion saw nora:jsconsole empty).
   ZYN7 DOM 9 (2 Dec 2026): await in a tap. A tap whose listener waits (await) for a fetch: when
     the answer came, the page runs again from the start with the answers ready, and the taps of the page again, in
     their order (kept as the way to the node from the document); so the listener goes on past its await. The run
     again keeps the scripts from elsewhere (it did not before).
   ZYN7 DOM 8 (2 Dec 2026): the CSS of files from elsewhere too (<link rel="stylesheet">, at most
     4, not those of fonts or for print): they are asked with the scripts (Needs, zsNN.js) and Full reads them before
     the scripts run. Only the selectors of the rules that hide or show are kept.
   ZYN7 DOM 7 (2 Dec 2026): CSS, the part that hides and shows. The rules of the page's <style>
     (also those in @media for a phone's screen) with display: none or visibility: hidden hide what they choose, and
     display: block (or another) shows it again; the stronger selector wins (#id over .class over a tag), then the
     later one; the element's own style is stronger still. The rules are judged when the page is written, so a class
     that JavaScript puts or takes away (classList.toggle) hides or shows at once. A page without scripts but with such
     CSS goes through ZyN7Dom too. Not yet: the CSS of files from elsewhere, :hover, :not, + and ~.
   ZYN7 DOM 6 (2 Dec 2026): JSON.parse, and fetch: a page's fetch(url) gives a promise; Nora fetches the
     address over her HTTPS (Fetches, FetchUrl), FetchCame settles the promise with a response (ok, status, text(),
     json()); the page's .then run, and the page is written again if they changed it.
   ZYN7 DOM 5 (2 Dec 2026): on ZyN7v5; Map and Set (NativeLib, 700 .. 717).
   ZYN7 DOM 4 (2 Dec 2026): on ZyN7v4.
   ZYN7 DOM 3 (1 Dec 2026): ZyN7Dom2 on ZyN7v3 (class, regular expressions, promises, async).
   ZYN7 DOM 2 (1 Dec 2026): step 3, the scripts a page loads from elsewhere. Pion: "go on to 3".
     Page runs what is written in the page and remembers the scripts from elsewhere (Needs, NeedUrl; ads and counters of
     visitors are left out, and at most 12); Nora fetches them into zs00.js, zs01.js ... over her own HTTPS while you
     already read the page; then Full runs the page again from the start, every script in its order, and Nora shows the
     page as they left it.
   ZYN7 DOM 1 (1 Dec 2026): the page as objects, for ZyN7v2, the JavaScript engine of Ozana (step 2).
     The page's HTML becomes a tree of nodes: objects of the kind oElem of ZyN7v2, whose tag, attributes, children,
     parent, style and event listeners are kept in properties whose names start with # (JavaScript cannot write them as
     a.b). ZyN7v2 asks this module for the properties and the methods of such objects (Hooks). The page's own scripts
     run, in order (those written in it; those it loads from elsewhere: step 3), then DOMContentLoaded and load, then the
     timers (setTimeout, setInterval, requestAnimationFrame) in the order they are due, on a clock of their own, up to
     5 seconds. The tree is written back as HTML for Nora: what JavaScript hid is left out, a script is left out, and
     an element that listens for a tap becomes a link nora:jsclick?PAGE.N: Click runs its listeners (bubbling up to the
     document and the window) and writes the page again; a real link tapped goes on as a link.
     document: getElementById, querySelector(All) (tag, #id, .class, [attr], [attr=v], ^= $= *= ~=, descendants, >,
       commas, :first-child, :last-child), getElementsByTagName/ClassName/Name, createElement, createTextNode,
       createDocumentFragment, body, head, documentElement, title, cookie, readyState, currentScript, write.
     an element: tagName, id, className, classList, textContent, innerText, innerHTML and outerHTML (read and written),
       style (display: none hides it), dataset, value, hidden, href, src ..., children, childNodes, parentNode, the
       siblings, appendChild, removeChild, insertBefore, replaceChild, append, prepend, before, after, replaceWith,
       remove, cloneNode, closest, matches, contains, get/set/remove/has/toggleAttribute, insertAdjacentHTML,
       addEventListener, click.
     the window: setTimeout, setInterval, requestAnimationFrame, location (href, host, pathname ...; written: the page
       goes there), navigator, localStorage, sessionStorage, alert (into the console), matchMedia, getComputedStyle,
       encodeURIComponent, performance.now.
     Use: Page(html, out, console, url): 0 nothing changed, 1 the page is in out, 2 go to Target;
          Click(page, n, out, console): the same after a tap.
   Pion & Claude, 1.12.2026 *)

  IMPORT Fisier, ZyN7v7;

  CONST
    (* as in ZyN7v2 *)
    kU = 0; kNull = 1; kB = 2; kI = 3; kR = 4; kS = 5; kO = 6; kF = 7; kNaN = 8; kInf = 9;
    oPlain = 0; oArr = 1; oFun = 2; oScope = 3; oErr = 4; oElem = 5;
    cNone = 0; cThrow = 4;
    noStr = -1000000000;
    NNEED = 12;
    NFETCH = 16; FANS = 12000; NCSS = 600; CSSB = 400000; CSSSEL = 60000; NCSSF = 4;   (* fetch(...) of a page, at most *)   (* scripts from elsewhere, at most *)   (* "no string" (a string may be < 0: an atom) *)
    HB = 4000000; HOB = 3000000;   (* the page as it came (and what innerHTML added after it); the page written back *)
    (* the flags of tags (tagFlag): sums of these *)
    fVoid = 1; fRaw = 2; fClosesP = 4; fLi = 8; fUlOl = 16; fDtDd = 32; fDl = 64; fTr = 128; fTableBox = 256; fCell = 512;
    fOpt = 1024; fHide = 2048; fP = 4096; fButton = 8192; fRc = 16384;
    (* the DOM: properties (domId < 600) and methods (600 ..) *)
    dTagName = 1; dNodeName = 2; dNodeType = 3; dId = 4; dClassName = 5; dTextContent = 6; dInnerText = 7; dInnerHTML = 8;
    dOuterHTML = 9; dChildren = 10; dChildNodes = 11; dFirstChild = 12; dLastChild = 13; dFirstEl = 14; dLastEl = 15;
    dParentNode = 16; dParentEl = 17; dNextSib = 18; dPrevSib = 19; dNextEl = 20; dPrevEl = 21; dChildCount = 22;
    dStyle = 23; dClassList = 24; dValue = 25; dAttrStr = 26; dTitle = 28; dHidden = 33; dChecked = 34; dDisabled = 35;
    dNodeValue = 36; dBody = 38; dHead = 39; dDocEl = 40; dReadyState = 41; dCookie = 42; dURL = 43; dOwnerDoc = 44;
    dConnected = 45; dDataset = 46; dLocation = 48; dDefaultView = 49; dCurScript = 50; dSelected = 51; dTextLen = 52;
    xGetById = 600; xQuery = 601; xQueryAll = 602; xByTag = 603; xByClass = 604; xCreate = 605; xCreateText = 606;
    xAppend = 607; xRemoveChild = 608; xInsertBefore = 609; xReplaceChild = 610; xSetAttr = 611; xGetAttr = 612;
    xRemoveAttr = 613; xHasAttr = 614; xListen = 615; xUnlisten = 616; xRemove = 617; xAppendN = 618; xPrepend = 619;
    xClosest = 620; xMatches = 621; xContains = 622; xHasKids = 623; xClone = 624; xWrite = 625; xWriteln = 626;
    xFragment = 627; xClick = 628; xAdjacent = 630; xAfter = 631; xBefore = 632; xReplaceWith = 633; xNoop = 634;
    xRect = 636; xToggleAttr = 639; xGetByName = 640;
    xClsAdd = 650; xClsRemove = 651; xClsToggle = 652; xClsHas = 653;
    xPrevent = 660; xStop = 661; xStopNow = 662;
    xTimeout = 670; xInterval = 671; xClear = 672; xFrame = 674; xAlert = 675; xComputed = 676;
    xGetItem = 677; xSetItem = 678; xRemoveItem = 679; xClearItems = 680; xMicro = 681; xEncURI = 682; xDecURI = 683;
    xMedia = 684; xConfirm = 685; xPrompt = 686; xNow = 688; xAssign = 690;

  VAR
    hb: ARRAY HB OF CHAR; hn, hTop: INTEGER;   (* the page as it came; hTop: where innerHTML writes next *)
    hob: ARRAY HOB OF CHAR; hon: INTEGER;
    tagFlag, domId: ARRAY MA OF INTEGER;
    aTag, aKids, aAttrs, aParent, aText, aOn, aStyle, aDoc, aHText, aFrag, aEl, aValue, aClass, aId, aOnclick, aStop, aStopNow,
    aTimers, aCookie, aStyleA, aType, aTarget, aCurTarget, aPrevented, aHidden, aClick, aFn, aDue, aEvery, aTid, aDead,
    aDisplay, aNone, aHref, aRole, aButtonW, aLabel, aTitle, aSrc, aBody, aHead, aHtml, aScript, aLocation,
    aInput, aName2, aCurScript, aState, aUrl: INTEGER;
    document, zGen, vnow, timerSeq, runs, pageUrl, curScript, docState: INTEGER;
    dirty, anyDelegate: BOOLEAN;
    tb: ARRAY 20000 OF CHAR;   (* a line being made *)
    conH: INTEGER;   (* the console of the page *)
    fUrl: ARRAY NFETCH, 600 OF CHAR; fBody: ARRAY NFETCH, 2000 OF CHAR; fPost: ARRAY NFETCH OF BOOLEAN; fN: INTEGER;
    fAns: ARRAY NFETCH, FANS OF CHAR; fAnsN, fSt: ARRAY NFETCH OF INTEGER; fCame: INTEGER;   (* the answers that came: kept, so the page can run again *)
    cssB: ARRAY CSSB OF CHAR; cssSel: ARRAY CSSSEL OF CHAR; cssN, cssR, cssStr, aCss, cssF: INTEGER;   (* cssF: CSS files asked *)   (* the CSS of the page: its text; the rules that show or hide *)
    cFrom, cTo, cDisp, cSpec: ARRAY NCSS OF INTEGER;   (* a rule: its selector cssB[cFrom .. cTo), 1 hides, 2 shows; how strong *)
    tapP: ARRAY 64, 48 OF INTEGER; tapL: ARRAY 64 OF INTEGER; tapN: INTEGER;   (* the taps of this page (paths from the document) *)
    fullDone: BOOLEAN;   (* Full ran: when the page runs again, with the scripts from elsewhere *)
    fMiss: BOOLEAN; pUrl: ARRAY 600 OF CHAR;   (* an await of the page load found a fetch still waiting; the address of the page *)
    needUrl: ARRAY NNEED, 600 OF CHAR; needN: INTEGER; full, have: BOOLEAN;   (* the scripts from elsewhere (step 3) *)


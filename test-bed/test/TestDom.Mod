MODULE TestDom;  (* t.html -> ZyN7Dom12.Page -> t.out.html, t.con; then a tap on the first nora:jsclick (t2.out.html, t2.con) *)
  IMPORT ZyN7Dom12, Fisier, Out;
  VAR r, h, c, g, n, st: INTEGER; post: BOOLEAN; s: ARRAY 2000 OF CHAR; pat: ARRAY 20 OF CHAR; body: ARRAY 2000 OF CHAR;
BEGIN
  r := ZyN7Dom12.Page("t.html", "t.out.html", "t.con", "https://example.com/a/b?x=1#h");
  Out.String("page "); Out.Int(r, 0); Out.Ln;
  IF r = 2 THEN ZyN7Dom12.Target(s); Out.String("go "); Out.String(s); Out.Ln END;
  IF ZyN7Dom12.Needs() > 0 THEN   (* step 3: the scripts from elsewhere are already in zs00.js ... (the test puts them) *)
    FOR n := 0 TO ZyN7Dom12.Needs() - 1 DO ZyN7Dom12.NeedUrl(n, s); Out.String("need "); Out.String(s); Out.Ln END;
    r := ZyN7Dom12.Full("t.out.html", "t.con", "https://example.com/a/b?x=1#h"); Out.String("full "); Out.Int(r, 0); Out.Ln
  END;
  IF ZyN7Dom12.Fetches() > 0 THEN   (* fetch: the answer is f.json (the test puts it) *)
    FOR n := 0 TO ZyN7Dom12.Fetches() - 1 DO
      ZyN7Dom12.FetchUrl(n, s, post, body); Out.String("fetch "); Out.String(s); Out.Ln;
      IF n = 0 THEN r := ZyN7Dom12.FetchCame(n, 200, "f.json", "t.out.html", "f0.con") ELSE r := ZyN7Dom12.FetchCame(n, 200, "f.json", "t.out.html", "f1.con") END; Out.String("came "); Out.Int(r, 0); Out.Ln
    END
  END;
  IF r = 1 THEN   (* the first link nora:jsclick?G.N *)
    h := Fisier.Deschide("t.out.html"); pat := "nora:jsclick?"; st := 0; g := -1; n := -1;
    c := Fisier.Citeste(h);
    WHILE (c >= 0) & (n < 0) DO
      IF st < 13 THEN IF CHR(c) = pat[st] THEN INC(st) ELSE st := 0; IF CHR(c) = pat[0] THEN st := 1 END END
      ELSIF st = 13 THEN g := 0; st := 14; g := c - ORD("0")
      ELSIF (st = 14) & (c # ORD(".")) THEN g := g * 10 + c - ORD("0")
      ELSIF st = 14 THEN st := 15; n := -2; c := Fisier.Citeste(h); n := c - ORD("0"); c := Fisier.Citeste(h);
        WHILE (c >= ORD("0")) & (c <= ORD("9")) DO n := n * 10 + c - ORD("0"); c := Fisier.Citeste(h) END
      END;
      IF n < 0 THEN c := Fisier.Citeste(h) END
    END;
    Fisier.Gata(h);
    IF n >= 0 THEN
      r := ZyN7Dom12.Click(g, n, "t2.out.html", "t2.con"); Out.String("tap "); Out.Int(n, 0); Out.String(" -> "); Out.Int(r, 0); Out.Ln;
      IF r = 2 THEN ZyN7Dom12.Target(s); Out.String("go "); Out.String(s); Out.Ln END;
      WHILE ZyN7Dom12.FetchesCame() < ZyN7Dom12.Fetches() DO   (* the fetches of the tap *)
        n := ZyN7Dom12.FetchesCame(); ZyN7Dom12.FetchUrl(n, s, post, body); Out.String("tap fetch "); Out.String(s); Out.Ln;
        r := ZyN7Dom12.FetchCame(n, 200, "f.json", "t3.out.html", "t3.con"); Out.String("came "); Out.Int(r, 0); Out.Ln
      END
    END
  END
END TestDom.

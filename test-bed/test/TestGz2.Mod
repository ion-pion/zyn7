MODULE TestGz2;
  IMPORT Gz2, Fisier, Out;
  VAR src: ARRAY 4000000 OF CHAR; dst: ARRAY 8000000 OF CHAR; h, c, n, out, k: INTEGER; ok: BOOLEAN;
BEGIN
  h := Fisier.Deschide("in.gz"); n := 0;
  IF h >= 0 THEN c := Fisier.Citeste(h); WHILE c >= 0 DO src[n] := CHR(c); INC(n); c := Fisier.Citeste(h) END; Fisier.Gata(h) END;
  ok := Gz2.Unpack(src, 0, n, dst, out);
  IF ok THEN Out.String("ok ") ELSE Out.String("bad "); Out.String(Gz2.why); Out.String(" ") END; Out.Int(out, 0); Out.Ln;
  h := Fisier.Creeaza("out.bin"); FOR k := 0 TO out - 1 DO Fisier.Scrie(h, ORD(dst[k]) MOD 256) END; Fisier.Gata(h)
END TestGz2.

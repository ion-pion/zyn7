MODULE Radacini1;  (* RADACINI 1 (1 Dec 2026): the roots Ozana trusts, for checking the certificates
     (step 4 of her own HTTPS): 116 roots of Mozilla's list (certifi 2026.10.18), made by env/make-roots.py,
     the bytes in the modules Radacini1p1, Radacini1p2, Radacini1p3 (split so that no module is too big for a compiler).
     Each root: kind (1 RSA, 2 P-256, 3 P-384), SHA-256 of its subject name (32 bytes), then its key
     (RSA: n length in 2 bytes, n, e length in 1 byte, e; EC: the point 04 X Y). Left out: CN=e-Szigno TLS Root CA 2023,2.5.4.97=VATHU-23584497,O=Microsec Ltd.,L.
   Pion & Claude *)

  IMPORT Radacini1p1, Radacini1p2, Radacini1p3;

  CONST N* = 116; SIZE* = 42957;

  VAR blob: ARRAY SIZE OF CHAR; n: INTEGER;

  PROCEDURE Get*(i: INTEGER): INTEGER;   (* the byte i of the list *)
  BEGIN RETURN ORD(blob[i]) MOD 256
  END Get;

BEGIN
  n := 0; Radacini1p1.Fill(blob, n); Radacini1p2.Fill(blob, n); Radacini1p3.Fill(blob, n)
END Radacini1.

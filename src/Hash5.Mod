MODULE Hash5;  (* HASH 5 (1 Dec 2026): SHA-384 and SHA-512, for checking the certificates (step 4 of Ozana's own HTTPS).
     Many certificates are signed with SHA-384 (the ECDSA P-384 ones above all). A 64-bit word is 4 limbs of 16 bits, big
     end first: W[4w] .. W[4w + 3]. As in Cifru 2: no RECORD, no number past 2^31, + - * DIV MOD on numbers >= 0,
     XOR and AND through Cifru2.X8 and a table of its own.  Pion & Claude, 1.12.2026 *)

  IMPORT Cifru2;

  CONST
    B16 = 65536;
    rW = 0; rA = 80 * 4; rK = 88 * 4; rH = 168 * 4; rT = 176 * 4; NR = 184 * 4;   (* the registers: 4 limbs each *)

  VAR
    R: ARRAY NR OF INTEGER;
    at: ARRAY 65536 OF CHAR;   (* AND of two bytes *)
    P2: ARRAY 17 OF INTEGER;
    st: ARRAY 8 * 4 OF INTEGER;
    blk: ARRAY 128 OF INTEGER;
    h384, h512: ARRAY 8 * 4 OF INTEGER;

  PROCEDURE X16(a, b: INTEGER): INTEGER;
  BEGIN RETURN Cifru2.X8(a DIV 256, b DIV 256) * 256 + Cifru2.X8(a MOD 256, b MOD 256)
  END X16;

  PROCEDURE A16(a, b: INTEGER): INTEGER;
  BEGIN RETURN ORD(at[(a DIV 256) * 256 + b DIV 256]) MOD 256 * 256 + ORD(at[(a MOD 256) * 256 + b MOD 256]) MOD 256
  END A16;

  PROCEDURE Add(r, a, b: INTEGER);   (* registers are given as their first limb *)
    VAR k, c, t: INTEGER; s: ARRAY 4 OF INTEGER;
  BEGIN
    c := 0; FOR k := 3 TO 0 BY -1 DO t := R[a + k] + R[b + k] + c; s[k] := t MOD B16; c := t DIV B16 END;
    FOR k := 0 TO 3 DO R[r + k] := s[k] END
  END Add;

  PROCEDURE Xor(r, a, b: INTEGER);
    VAR k: INTEGER;
  BEGIN FOR k := 0 TO 3 DO R[r + k] := X16(R[a + k], R[b + k]) END
  END Xor;

  PROCEDURE Rotr(r, a, n: INTEGER);   (* rotate right by n, 0 < n < 64 *)
    VAR k, q, b: INTEGER; x, y: ARRAY 4 OF INTEGER;
  BEGIN
    q := n DIV 16; b := n MOD 16;
    FOR k := 0 TO 3 DO x[k] := R[a + (k - q + 4) MOD 4] END;
    IF b = 0 THEN FOR k := 0 TO 3 DO y[k] := x[k] END
    ELSE FOR k := 0 TO 3 DO y[k] := x[k] DIV P2[b] + (x[(k + 3) MOD 4] MOD P2[b]) * P2[16 - b] END
    END;
    FOR k := 0 TO 3 DO R[r + k] := y[k] END
  END Rotr;

  PROCEDURE Shr(r, a, n: INTEGER);   (* shift right by n, 0 < n < 64 *)
    VAR k, q, b: INTEGER; x, y: ARRAY 4 OF INTEGER;
  BEGIN
    q := n DIV 16; b := n MOD 16;
    FOR k := 0 TO 3 DO IF k - q >= 0 THEN x[k] := R[a + k - q] ELSE x[k] := 0 END END;
    IF b = 0 THEN FOR k := 0 TO 3 DO y[k] := x[k] END
    ELSE
      FOR k := 0 TO 3 DO
        y[k] := x[k] DIV P2[b]; IF k > 0 THEN y[k] := y[k] + (x[k - 1] MOD P2[b]) * P2[16 - b] END
      END
    END;
    FOR k := 0 TO 3 DO R[r + k] := y[k] END
  END Shr;

  PROCEDURE Mov(r, a: INTEGER);
    VAR k: INTEGER;
  BEGIN FOR k := 0 TO 3 DO R[r + k] := R[a + k] END
  END Mov;

  PROCEDURE Set(r: INTEGER; hex: ARRAY OF CHAR);   (* 16 hex digits *)
    VAR i, d, v: INTEGER;
  BEGIN
    FOR i := 0 TO 3 DO
      v := 0;
      FOR d := 0 TO 3 DO
        IF hex[4 * i + d] <= "9" THEN v := v * 16 + ORD(hex[4 * i + d]) - ORD("0") ELSE v := v * 16 + ORD(hex[4 * i + d]) - ORD("a") + 10 END
      END;
      R[r + i] := v
    END
  END Set;

  PROCEDURE Block;   (* blk[0 .. 127] into st *)
    VAR i, k, x, y, z, t1, t2, ch, A: INTEGER;
  BEGIN
    x := rT; y := rT + 4; z := rT + 8; t1 := rT + 12; t2 := rT + 16; ch := rT + 20; A := rA;
    FOR i := 0 TO 15 DO FOR k := 0 TO 3 DO R[rW + 4 * i + k] := blk[8 * i + 2 * k] * 256 + blk[8 * i + 2 * k + 1] END END;
    FOR i := 16 TO 79 DO
      Rotr(x, rW + 4 * (i - 15), 1); Rotr(y, rW + 4 * (i - 15), 8); Xor(x, x, y); Shr(y, rW + 4 * (i - 15), 7); Xor(t1, x, y);
      Rotr(x, rW + 4 * (i - 2), 19); Rotr(y, rW + 4 * (i - 2), 61); Xor(x, x, y); Shr(y, rW + 4 * (i - 2), 6); Xor(t2, x, y);
      Add(x, rW + 4 * (i - 16), t1); Add(x, x, rW + 4 * (i - 7)); Add(rW + 4 * i, x, t2)
    END;
    FOR i := 0 TO 31 DO R[A + i] := st[i] END;   (* a .. h = A + 0, 4 .. 28 *)
    FOR i := 0 TO 79 DO
      Rotr(x, A + 16, 14); Rotr(y, A + 16, 18); Xor(x, x, y); Rotr(y, A + 16, 41); Xor(z, x, y);   (* S1 *)
      FOR k := 0 TO 3 DO R[ch + k] := X16(A16(R[A + 16 + k], R[A + 20 + k]), A16(65535 - R[A + 16 + k], R[A + 24 + k])) END;
      Add(t1, A + 28, z); Add(t1, t1, ch); Add(t1, t1, rK + 4 * i); Add(t1, t1, rW + 4 * i);
      Rotr(x, A, 28); Rotr(y, A, 34); Xor(x, x, y); Rotr(y, A, 39); Xor(z, x, y);   (* S0 *)
      FOR k := 0 TO 3 DO
        R[ch + k] := X16(X16(A16(R[A + k], R[A + 4 + k]), A16(R[A + k], R[A + 8 + k])), A16(R[A + 4 + k], R[A + 8 + k]))
      END;
      Add(t2, z, ch);
      Mov(A + 28, A + 24); Mov(A + 24, A + 20); Mov(A + 20, A + 16); Add(A + 16, A + 12, t1);
      Mov(A + 12, A + 8); Mov(A + 8, A + 4); Mov(A + 4, A); Add(A, t1, t2)
    END;
    FOR i := 0 TO 7 DO
      FOR k := 0 TO 3 DO R[x + k] := st[4 * i + k] END; Add(x, x, A + 4 * i);
      FOR k := 0 TO 3 DO st[4 * i + k] := R[x + k] END
    END
  END Block;

  PROCEDURE Run(VAR h0: ARRAY OF INTEGER; d: ARRAY OF CHAR; off, n: INTEGER; VAR out: ARRAY OF CHAR; oo, outN: INTEGER);
    VAR i, nb, total, k, c, v: INTEGER; len: ARRAY 16 OF INTEGER;
  BEGIN
    FOR i := 0 TO 31 DO st[i] := h0[i] END;
    nb := 0; total := n;
    FOR i := 0 TO n - 1 DO blk[nb] := ORD(d[off + i]) MOD 256; INC(nb); IF nb = 128 THEN Block; nb := 0 END END;
    FOR i := 0 TO 15 DO len[i] := 0 END;
    k := 15; v := total; WHILE v > 0 DO len[k] := v MOD 256; v := v DIV 256; DEC(k) END;
    c := 0; FOR k := 15 TO 0 BY -1 DO v := len[k] * 8 + c; len[k] := v MOD 256; c := v DIV 256 END;   (* bits *)
    blk[nb] := 128; INC(nb); IF nb = 128 THEN Block; nb := 0 END;
    WHILE nb # 112 DO blk[nb] := 0; INC(nb); IF nb = 128 THEN Block; nb := 0 END END;
    FOR i := 0 TO 15 DO blk[112 + i] := len[i] END; Block;
    FOR i := 0 TO outN DIV 2 - 1 DO out[oo + 2 * i] := CHR(st[i] DIV 256); out[oo + 2 * i + 1] := CHR(st[i] MOD 256) END
  END Run;

  PROCEDURE Sha384*(d: ARRAY OF CHAR; off, n: INTEGER; VAR out: ARRAY OF CHAR; oo: INTEGER);   (* 48 bytes *)
  BEGIN Run(h384, d, off, n, out, oo, 48)
  END Sha384;

  PROCEDURE Sha512*(d: ARRAY OF CHAR; off, n: INTEGER; VAR out: ARRAY OF CHAR; oo: INTEGER);   (* 64 bytes *)
  BEGIN Run(h512, d, off, n, out, oo, 64)
  END Sha512;

  PROCEDURE Init;
    VAR a, b, x, y, s, p, i: INTEGER;
  BEGIN
    P2[0] := 1; FOR i := 1 TO 16 DO P2[i] := P2[i - 1] * 2 END;
    FOR a := 0 TO 255 DO FOR b := 0 TO 255 DO
      x := a; y := b; s := 0; p := 1;
      FOR i := 0 TO 7 DO IF (x MOD 2 = 1) & (y MOD 2 = 1) THEN s := s + p END; x := x DIV 2; y := y DIV 2; p := p * 2 END;
      at[a * 256 + b] := CHR(s)
    END END;
    Set(rH, "cbbb9d5dc1059ed8"); Set(rH + 4, "629a292a367cd507"); Set(rH + 8, "9159015a3070dd17"); Set(rH + 12, "152fecd8f70e5939");
    Set(rH + 16, "67332667ffc00b31"); Set(rH + 20, "8eb44a8768581511"); Set(rH + 24, "db0c2e0d64f98fa7"); Set(rH + 28, "47b5481dbefa4fa4");
    FOR i := 0 TO 31 DO h384[i] := R[rH + i] END;
    Set(rH, "6a09e667f3bcc908"); Set(rH + 4, "bb67ae8584caa73b"); Set(rH + 8, "3c6ef372fe94f82b"); Set(rH + 12, "a54ff53a5f1d36f1");
    Set(rH + 16, "510e527fade682d1"); Set(rH + 20, "9b05688c2b3e6c1f"); Set(rH + 24, "1f83d9abfb41bd6b"); Set(rH + 28, "5be0cd19137e2179");
    FOR i := 0 TO 31 DO h512[i] := R[rH + i] END;
    Set(rK, "428a2f98d728ae22"); Set(rK + 4, "7137449123ef65cd"); Set(rK + 8, "b5c0fbcfec4d3b2f"); Set(rK + 12, "e9b5dba58189dbbc");
    Set(rK + 16, "3956c25bf348b538"); Set(rK + 20, "59f111f1b605d019"); Set(rK + 24, "923f82a4af194f9b"); Set(rK + 28, "ab1c5ed5da6d8118");
    Set(rK + 32, "d807aa98a3030242"); Set(rK + 36, "12835b0145706fbe"); Set(rK + 40, "243185be4ee4b28c"); Set(rK + 44, "550c7dc3d5ffb4e2");
    Set(rK + 48, "72be5d74f27b896f"); Set(rK + 52, "80deb1fe3b1696b1"); Set(rK + 56, "9bdc06a725c71235"); Set(rK + 60, "c19bf174cf692694");
    Set(rK + 64, "e49b69c19ef14ad2"); Set(rK + 68, "efbe4786384f25e3"); Set(rK + 72, "0fc19dc68b8cd5b5"); Set(rK + 76, "240ca1cc77ac9c65");
    Set(rK + 80, "2de92c6f592b0275"); Set(rK + 84, "4a7484aa6ea6e483"); Set(rK + 88, "5cb0a9dcbd41fbd4"); Set(rK + 92, "76f988da831153b5");
    Set(rK + 96, "983e5152ee66dfab"); Set(rK + 100, "a831c66d2db43210"); Set(rK + 104, "b00327c898fb213f"); Set(rK + 108, "bf597fc7beef0ee4");
    Set(rK + 112, "c6e00bf33da88fc2"); Set(rK + 116, "d5a79147930aa725"); Set(rK + 120, "06ca6351e003826f"); Set(rK + 124, "142929670a0e6e70");
    Set(rK + 128, "27b70a8546d22ffc"); Set(rK + 132, "2e1b21385c26c926"); Set(rK + 136, "4d2c6dfc5ac42aed"); Set(rK + 140, "53380d139d95b3df");
    Set(rK + 144, "650a73548baf63de"); Set(rK + 148, "766a0abb3c77b2a8"); Set(rK + 152, "81c2c92e47edaee6"); Set(rK + 156, "92722c851482353b");
    Set(rK + 160, "a2bfe8a14cf10364"); Set(rK + 164, "a81a664bbc423001"); Set(rK + 168, "c24b8b70d0f89791"); Set(rK + 172, "c76c51a30654be30");
    Set(rK + 176, "d192e819d6ef5218"); Set(rK + 180, "d69906245565a910"); Set(rK + 184, "f40e35855771202a"); Set(rK + 188, "106aa07032bbd1b8");
    Set(rK + 192, "19a4c116b8d2d0c8"); Set(rK + 196, "1e376c085141ab53"); Set(rK + 200, "2748774cdf8eeb99"); Set(rK + 204, "34b0bcb5e19b48a8");
    Set(rK + 208, "391c0cb3c5c95a63"); Set(rK + 212, "4ed8aa4ae3418acb"); Set(rK + 216, "5b9cca4f7763e373"); Set(rK + 220, "682e6ff3d6b2b8a3");
    Set(rK + 224, "748f82ee5defb2fc"); Set(rK + 228, "78a5636f43172f60"); Set(rK + 232, "84c87814a1f0ab72"); Set(rK + 236, "8cc702081a6439ec");
    Set(rK + 240, "90befffa23631e28"); Set(rK + 244, "a4506cebde82bde9"); Set(rK + 248, "bef9a3f7b2c67915"); Set(rK + 252, "c67178f2e372532b");
    Set(rK + 256, "ca273eceea26619c"); Set(rK + 260, "d186b8c721c0c207"); Set(rK + 264, "eada7dd6cde0eb1e"); Set(rK + 268, "f57d4f7fee6ed178");
    Set(rK + 272, "06f067aa72176fba"); Set(rK + 276, "0a637dc5a2c898a6"); Set(rK + 280, "113f9804bef90dae"); Set(rK + 284, "1b710b35131c471b");
    Set(rK + 288, "28db77f523047d84"); Set(rK + 292, "32caab7b40c72493"); Set(rK + 296, "3c9ebe0a15c9bebc"); Set(rK + 300, "431d67c49c100d4c");
    Set(rK + 304, "4cc5d4becb3e42b6"); Set(rK + 308, "597f299cfc657e2a"); Set(rK + 312, "5fcb6fab3ad6faec"); Set(rK + 316, "6c44198c4a475817")
  END Init;

BEGIN
  Init
END Hash5.

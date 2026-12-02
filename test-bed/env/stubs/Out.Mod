(* Out of Byz7 (it has Flush too), only for compiling in the test bed *)
DEFINITION Out;
  PROCEDURE Char(ch: CHAR);
  PROCEDURE String(str: ARRAY OF CHAR);
  PROCEDURE Int(x, n: INTEGER);
  PROCEDURE Ln;
  PROCEDURE Flush;
END Out.

(* Grafica of Byz7, only for compiling in the test bed *)
DEFINITION Grafica;
  PROCEDURE Dreptunghi(x, y, w, h, c: INTEGER);
  PROCEDURE RGB(r, g, b: INTEGER): INTEGER;
  PROCEDURE Text(x, y: INTEGER; s: ARRAY OF CHAR; m, c: INTEGER);
  PROCEDURE Litera(x, y: INTEGER; ch: CHAR; m, c: INTEGER);
END Grafica.

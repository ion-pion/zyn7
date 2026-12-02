(* Fisier, as in Byz7 (OLL): files of HOME, a byte at a time. In the virtual test bed it is env/java/Fisier.java. *)
DEFINITION Fisier;
  PROCEDURE Creeaza(name: ARRAY OF CHAR): INTEGER;
  PROCEDURE Deschide(name: ARRAY OF CHAR): INTEGER;
  PROCEDURE Citeste(h: INTEGER): INTEGER;
  PROCEDURE Scrie(h, b: INTEGER);
  PROCEDURE Gata(h: INTEGER);
  PROCEDURE Sterge(name: ARRAY OF CHAR);
END Fisier.

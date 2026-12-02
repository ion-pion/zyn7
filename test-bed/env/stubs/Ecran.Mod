(* Ecran of Byz7, only for compiling in the test bed (no screen here) *)
DEFINITION Ecran;
  PROCEDURE Citeste(k: INTEGER): INTEGER;
  PROCEDURE Pune(a, b, c: INTEGER);
  PROCEDURE Latime(): INTEGER;
  PROCEDURE Inaltime(): INTEGER;
  PROCEDURE Arata;
  PROCEDURE Deschide(): BOOLEAN;
  PROCEDURE Deschis(): BOOLEAN;
END Ecran.

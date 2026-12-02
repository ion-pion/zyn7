MODULE TestZ;  (* runs t.js with ZyN7v7 (and ZyN7Dom12, for Map and Set) into t.out (HOME) *)
  IMPORT ZyN7v7, ZyN7Dom12, Out;
  VAR g: INTEGER;
BEGIN g := ZyN7Dom12.Gen();   (* its body hooks Map and Set into ZyN7v7 *)
  IF ZyN7v7.Run("t.js", "t.out") THEN Out.String("ok") ELSE Out.String("error") END; Out.Ln
END TestZ.

MODULE ZyN7Browser1;  (* ZYN7 BROWSER 1 (2 Dec 2026): the browser Ozana, named ZyN7 after her own JavaScript engine.
     The same as Ozana Solo 25 (Nora49 alone, her own HTTPS, gzip, ZyN7v7 and ZyN7Dom12), under the name "ZyN7".
     Build:
       OLL2.Apk Motor2.Mod OllGL4.Mod OllGL7.Mod OllGL6t.Mod Synth9.Mod Text1.Mod Keys1.Mod Fs2.Mod Gazda4.Mod Desk6.Mod Pic6.Mod Filme1.Mod Tcp3.Mod Cifru2.Mod Aes1.Mod Hash5.Mod Mare3.Mod Radacini1p1.Mod Radacini1p2.Mod Radacini1p3.Mod Radacini1.Mod Cert4.Mod Tls8.Mod Gz2.Mod Http11.Mod Tub1.Mod ZyN7v7.Mod ZyN7Dom12.Mod Nora49.Mod ZyN7Browser1.Mod "ZyN7"
   Pion & Claude, 2.12.2026 *)

  IMPORT Motor2, Gazda4, Desk6, Nora49;

  VAR W, H, lCore, r: INTEGER; started: BOOLEAN;

  PROCEDURE Core(ev, val: INTEGER);
  BEGIN
    IF ev = Motor2.Scena THEN
      IF ~started THEN
        started := TRUE; W := Motor2.Latime(); H := Motor2.Inaltime();
        Desk6.Start(W, H);
        Nora49.SetName("ZyN7"); Nora49.Alone; Nora49.Start(W, H); Nora49.Enter
      END
    ELSIF (ev = Motor2.Tick) & started THEN
      Gazda4.Poll;
      r := Nora49.Frame(Motor2.Jos(), Motor2.X(), Motor2.Y());
      Motor2.Arat
    END
  END Core;

BEGIN
  W := 1; H := 1; r := 0; started := FALSE;
  lCore := Motor2.Litera("CORE", Core, {Motor2.Tick, Motor2.Scena});
  Motor2.Ruleaza
END ZyN7Browser1.

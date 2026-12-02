for (let i = 0; i < 5; i++) { if (i === 1) continue; if (i === 4) break; console.log("i", i); }
let k = 0; while (k < 3) k++; console.log(k);
do { k--; } while (k > 0); console.log(k);
function grade(x) { switch (true) { case x >= 9: return "A"; case x >= 5: return "B"; default: return "C"; } }
console.log(grade(10), grade(6), grade(1));
function sw(v) { let r = ""; switch (v) { case 1: r += "one"; case 2: r += "two"; break; case 3: r += "three"; break; default: r = "other"; } return r; }
console.log(sw(1), sw(2), sw(3), sw(4));
try { null.x; } catch (e) { console.log("caught", e.message); }
try { throw new Error("boom"); } catch (e) { console.log(e.name, e.message, String(e)); } finally { console.log("finally"); }
function f() { try { return "try"; } finally { console.log("fin in f"); } }
console.log(f());
try { undefinedFn(); } catch (e) { console.log(e instanceof ReferenceError, e.message); }
const fns = []; for (let i = 0; i < 3; i++) fns.push(() => i); console.log(fns.map(g => g()));
const fv = []; for (var j = 0; j < 3; j++) fv.push(() => j); console.log(fv.map(g => g()));
outer: for (let a = 0; a < 2; a++) { console.log("a", a); }
console.log(null ?? "def", 0 || "or", 0 ?? "nn", 1 && "and");
let u; u ??= 5; console.log(u);

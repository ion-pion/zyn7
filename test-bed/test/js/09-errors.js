function deep(n) { return deep(n + 1); }
try { deep(0); } catch (e) { console.log(e.name); }
try { (void 0).foo; } catch (e) { console.log(e.message); }
try { let z = 1; z(); } catch (e) { console.log(e.message); }
const e2 = new TypeError("bad type"); console.log(e2.name + ": " + e2.message);
console.log("end");
throw new Error("not caught");

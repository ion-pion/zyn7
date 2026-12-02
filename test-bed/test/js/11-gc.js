let keep = [];
for (let i = 0; i < 200000; i++) { const o = { i, s: "n" + i, a: [i, i + 1] }; if (i % 1000 === 0) keep.push(o); }
console.log(keep.length, keep[150].s, keep[199].a[1]);
let s = ""; for (let i = 0; i < 20000; i++) { s = s + "x"; if (s.length > 100) s = s.slice(50); }
console.log(s.length);
const m = {}; for (let i = 0; i < 5000; i++) m["k" + (i % 100)] = i; console.log(Object.keys(m).length, m.k99);
function mk(n) { return n === 0 ? null : { n, next: mk(n - 1) }; }
let list = mk(200), cnt = 0; while (list) { cnt += list.n; list = list.next; } console.log(cnt);
const big = []; for (let i = 0; i < 3000; i++) big.push({ v: (i * 7919) % 3001 });
big.sort((a, b) => a.v - b.v); console.log(big[0].v, big[2999].v);

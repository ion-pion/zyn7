function primes(n) { const s = []; for (let i = 2; s.length < n; i++) { if (s.every(p => i % p !== 0)) s.push(i); } return s; }
console.log(primes(15).join(" "));
const words = "the quick brown fox jumps over the lazy dog the end".split(" ");
const freq = {}; for (const w of words) freq[w] = (freq[w] || 0) + 1;
console.log(Object.entries(freq).filter(([w, c]) => c > 1).map(([w, c]) => w + "=" + c).join(","));
const big = []; for (let i = 0; i < 2000; i++) big.push(i * i);
console.log(big.length, big[1999], big.reduce((a, b) => a + b, 0) % 1000);
let str = ""; for (let i = 0; i < 1000; i++) str += String.fromCharCode(97 + i % 26); console.log(str.length, str.slice(0, 30));
const memo = {}; function fibm(n) { if (n < 2) return n; if (memo[n]) return memo[n]; return memo[n] = fibm(n - 1) + fibm(n - 2); } console.log(fibm(40));
const sorted = [5, 2, 9, 1, 5, 6].map((v, i) => ({ v, i })).sort((a, b) => a.v - b.v || a.i - b.i).map(o => o.v); console.log(sorted);

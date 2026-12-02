function fact(n) { return n <= 1 ? 1 : n * fact(n - 1); }
console.log(fact(10));
function fib(n) { if (n < 2) return n; return fib(n - 1) + fib(n - 2); }
console.log(fib(20));
var add = function (a, b) { return a + b; };
const mul = (a, b) => a * b;
const sq = x => x * x;
console.log(add(2, 3), mul(4, 5), sq(9));
function counter() { let c = 0; return () => ++c; }
const c1 = counter(), c2 = counter();
console.log(c1(), c1(), c1(), c2());
function def(a, b = 10, ...rest) { return [a, b, rest]; }
console.log(def(1), def(1, 2, 3, 4));
console.log(hoisted());
function hoisted() { return "hoisted ok"; }

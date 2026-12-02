function Point(x, y) { this.x = x; this.y = y; }
Point.prototype.len2 = function () { return this.x * this.x + this.y * this.y; };
const p = new Point(3, 4);
console.log(p.len2(), p instanceof Point, p.x, typeof Point.prototype);
const obj = { n: 1, inc() { this.n++; return this; } };
console.log(obj.inc().inc().n);
function sum() { let s = 0; for (let i = 0; i < arguments.length; i++) s += arguments[i]; return s; }
console.log(sum(1, 2, 3, 4), sum.call(null, 5, 6), sum.apply(null, [7, 8]));
console.log(Object.entries({ a: 1, b: 2 }), Object.values({ a: 1, b: 2 }), Object.assign({}, { a: 1 }, { b: 2 }));
console.log({ a: 1 }.hasOwnProperty("a"), [1, 2].toString(), String({}));

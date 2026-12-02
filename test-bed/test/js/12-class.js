class Animal {
  #secret = 7;
  legs = 4;
  static count = 0;
  constructor(name) { this.name = name; Animal.count++; }
  speak() { return this.name + ' makes a sound'; }
  get info() { return this.name + ' has ' + this.legs + ' legs, secret ' + this.#secret; }
  set nick(v) { this.name = v.toUpperCase(); }
  static create(n) { return new Animal(n); }
}
class Dog extends Animal {
  tail = true;
  constructor(name) { super(name); this.kind = 'dog'; }
  speak() { return super.speak() + ', woof'; }
}
class Puppy extends Dog {}
const d = new Dog('Rex'), a = Animal.create('Cat'), p = new Puppy('Bob');
console.log(d.speak(), '|', a.speak(), '|', p.speak());
console.log(d.info, d.tail, d.kind, d.legs, p.tail, p.legs);
d.nick = 'max'; console.log(d.name, Animal.count, d instanceof Animal, d instanceof Dog, a instanceof Dog);
console.log(typeof Animal, Dog.create('x').name, Object.getPrototypeOf(d) === Dog.prototype);
class MyErr extends Error { constructor(m) { super(m); this.name = 'MyErr'; } }
try { throw new MyErr('boom'); } catch (e) { console.log(e.name, e.message, e instanceof Error); }
const o = { _v: 1, get v() { return this._v * 10; }, set v(x) { this._v = x; }, async go() { return 5; } };
o.v = 3; console.log(o.v, o._v);
const Point = class { constructor(x) { this.x = x; } double() { return this.x * 2; } };
console.log(new Point(21).double());

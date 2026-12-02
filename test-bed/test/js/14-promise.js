console.log('start');
async function f(x) { const a = await Promise.resolve(x * 2); const b = await 3; return a + b; }
async function g() { throw new TypeError('bad'); }
const h = async () => { try { await Promise.reject(new Error('inner')); } catch (e) { return 'recovered ' + e.message; } };
async function main() {
  const v = await Promise.resolve(1).then(v => v + 1).then(v => v * 10);
  console.log('chain', v);
  try { await new Promise((res, rej) => rej(new Error('nope'))); } catch (e) { console.log('caught', e.message); }
  console.log('async', await f(5));
  await g().catch(e => console.log('async error', e.name));
  console.log(await h());
  const all = await Promise.all([1, Promise.resolve(2), f(1)]); console.log('all', all.join(','));
  const st = await Promise.allSettled([Promise.reject(new Error('x')), 4]); console.log(st.map(s => s.status).join(','));
  const p = new Promise(res => res('made')); console.log(await p, p instanceof Promise);
}
main().then(() => console.log('done'));

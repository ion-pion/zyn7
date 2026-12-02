const o = JSON.parse('{"name":"Ozana","n":7,"x":-1.5e2,"ok":true,"no":null,"list":[1,"doi",{"a":[]}],"s":"a\\"b\\\\c\\n\\u0103"}');
console.log(o.name, o.n, o.x, o.ok, o.no, o.list.length, o.list[1], o.list[2].a.length, o.s);
console.log(JSON.stringify(JSON.parse('[1, 2, {"k": "v"}]')), JSON.parse(' 42 '), JSON.parse('"str"'));
try { JSON.parse('{bad}'); } catch (e) { console.log('caught', e.name); }

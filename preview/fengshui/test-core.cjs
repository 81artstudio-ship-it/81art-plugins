const assert=require('node:assert/strict'),C=require('./source/art81_fengshui/core.js');
const cases=[[1985,'male',6],[1991,'male',9],[1997,'male',3],[1997,'female',3],[1983,'male',8],[1983,'female',7],[2005,'male',4],[2005,'female',2],[2009,'male',9],[2009,'female',6],[2000,'male',9],[2000,'female',6],[1995,'male',2],[2008,'female',8],[1900,'male',1]];
for(const [y,s,n] of cases)assert.equal(C.person(y,s).n,n,y+s);
for(let y=1900;y<=2099;y++)for(const s of ['male','female']){
  const p=C.person(y,s);assert.equal(p.sectors.filter(x=>x.good).length,4);
  assert.equal(new Set(p.sectors.map(x=>x.name)).size,8);
  for(let i=0;i<24;i++){
    const r=C.read(p,i*15);
    assert.equal(r.mountain,C.mountains[i]);
    assert.equal(r.angle,i*15);
  }
}
const p=C.person(1985,'male'),q=C.person(1991,'male');
assert.equal(C.read(p,73).name,'Ngũ Quỷ');
assert.equal(C.read(p,73).mountain,'Giáp');
assert.equal(C.read(p,270).name,'Sinh Khí');
assert.equal(C.read(q,132).name,'Thiên Y');
assert.deepEqual(C.mainMountains(132).map(x=>x.name),['Thìn','Tốn','Tỵ']);
assert.equal(C.read(p,352.5).mountain,'Tý');
assert.equal(C.read(p,337.5).mountain,'Nhâm');
assert.equal(C.read(p,-7.6).mountain,'Nhâm');
assert.equal(C.read(p,7.5).mountain,'Quý');
assert.equal(C.read(p,22.5).direction,'Đông Bắc');
assert.equal(C.read(p,337.5).direction,'Bắc');
assert.equal(C.bearing(1,0,90),0);assert.equal(C.bearing(0,1,90),270);
assert.equal(C.bearing(0,-1),180);assert.throws(()=>C.bearing(0,0));
assert.throws(()=>C.person(1899,'male'));assert.throws(()=>C.person(1991.5,'male'));assert.throws(()=>C.person(1991,'other'));
console.log('PASS: 15 reference cases, 400 year/sex pairs, 9600 mountain checks, 2 chart examples, boundary/rotation/validation.');

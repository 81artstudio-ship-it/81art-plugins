const assert=require('assert'),m=require(process.argv[2]);
let q=m.quantities([1400,1400],0,3);assert.deepStrictEqual(q.counts,{2:0,3:1});assert.equal(q.rolls,1);
q=m.quantities([4000,1000,1000],10,3);assert(q.stock>=6600);assert(q.rolls>=2);assert(q.joins>=1);
assert.deepStrictEqual(m.sources([1000,1000],12,12,20).counts,{5:1,10:0});assert.equal(m.sources([10000],12,12,20).over,1);
assert.equal(m.quantities([],10,3).rolls,0);
console.log('PASS stock lengths, cut grouping, reserve, rolls, source loads, over-capacity guard');

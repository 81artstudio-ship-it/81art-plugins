const assert=require('assert'),m=require(process.argv[2]);const h=[900,1600,2000,2400];
assert.equal(m.estimate({height:800,width:450,thickness:18},h,750,.5).count,2);
assert.equal(m.estimate({height:1500,width:450,thickness:18},h,750,.5).count,3);
assert.equal(m.estimate({height:2200,width:550,thickness:18},h,750,.5).count,5);
assert.equal(m.estimate({height:850,width:700,thickness:18},h,750,.5).count,null);
assert.equal(m.estimate({height:1200,width:600,thickness:40},h,1000,.5).count,null);
console.log('PASS hinge threshold, load and unsupported door guards');

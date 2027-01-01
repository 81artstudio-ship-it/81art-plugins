const a=require(process.argv[2]),assert=require('assert');
const s=a.aggregate([{type:a.hinges[0],mode:a.modes[1],qty:2},{type:a.hinges[0],mode:a.modes[1],qty:3},{type:'',mode:'',qty:2}],[{type:a.rays[3],length:450,qty:1},{type:a.rays[3],length:450,qty:2},{type:a.rays[4],length:null,qty:1}]);
assert.equal(s.totalH,5);assert.equal(s.totalR,3);assert.equal(s.pendingH,1);assert.equal(s.pendingR,1);assert.equal(s.rows.length,2);assert.equal(a.lengthFor(470),450);assert.equal(a.lengthFor(180),null);console.log('PASS aggregate and length suggestion');

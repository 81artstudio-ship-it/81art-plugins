/* 81ART — Bát Trạch reference core. 24-star interpretation deliberately excluded. */
(function(root){
  'use strict';
  const directions=['Bắc','Đông Bắc','Đông','Đông Nam','Nam','Tây Nam','Tây','Tây Bắc'];
  const short=['B','ĐB','Đ','ĐN','N','TN','T','TB'];
  const mountains=['Tý','Quý','Sửu','Cấn','Dần','Giáp','Mão','Ất','Thìn','Tốn','Tỵ','Bính','Ngọ','Đinh','Mùi','Khôn','Thân','Canh','Dậu','Tân','Tuất','Càn','Hợi','Nhâm'];
  const names={1:'Khảm',2:'Khôn',3:'Chấn',4:'Tốn',6:'Càn',7:'Đoài',8:'Cấn',9:'Ly'};
  const labels=['Sinh Khí','Thiên Y','Phúc Đức','Phục Vị','Họa Hại','Ngũ Quỷ','Lục Sát','Tuyệt Mệnh'];
  // Rows give direction indices for the eight labels, checked against published tables.
  const rows={
    1:[3,2,4,0,6,1,7,5],
    2:[1,6,7,5,3,4,2,0],
    3:[4,0,3,2,5,7,1,6],
    4:[0,4,2,3,7,5,6,1],
    6:[6,1,5,7,3,2,0,4],
    7:[7,5,1,6,0,4,3,2],
    8:[5,7,6,1,4,0,2,3],
    9:[2,3,0,4,1,6,5,7]
  };
  function angle(v){ if(!Number.isFinite(v)) throw Error('Góc không hợp lệ'); return ((v%360)+360)%360; }
  function root9(n){ return n===0?0:1+(n-1)%9; }
  function person(year,sex){
    if(!Number.isInteger(year)||year<1900||year>2099||!['male','female'].includes(sex)) throw Error('Chọn năm quy đổi âm lịch từ 1900–2099 và giới tính.');
    const sum=root9(year%100);
    let n=sex==='male'?root9((year<2000?10:9)-sum):root9((year<2000?5:6)+sum);
    if(n===0)n=9;
    if(n===5)n=sex==='male'?2:8;
    const sectors=Array(8);
    rows[n].forEach((d,i)=>sectors[d]={direction:directions[d],short:short[d],name:labels[i],good:i<4,bearing:d*45});
    return {year,sex,n,name:names[n],group:[1,3,4,9].includes(n)?'Đông tứ mệnh':'Tây tứ mệnh',sectors};
  }
  function read(p,bearing){
    const a=angle(bearing),d=Math.floor((a+22.5)/45)%8,m=Math.floor((a+7.5)/15)%24;
    return {...p.sectors[d],angle:a,mountain:mountains[m],mountainBearing:m*15,
      nearBoundary:Math.abs(((a+7.5)%15+15)%15-7.5)>6.5};
  }
  // Coordinates: SketchUp +Y as nominal north; +X east. Horizontal vector.
  function bearing(dx,dy,north=0){
    if(!Number.isFinite(dx)||!Number.isFinite(dy)||Math.hypot(dx,dy)<1e-8)throw Error('Hai điểm phải khác nhau theo mặt bằng.');
    return angle(Math.atan2(dx,dy)*180/Math.PI-north);
  }
  function mainMountains(bearing){
    const a=angle(bearing),m=Math.floor((a+7.5)/15)%24;
    return [-1,0,1].map(offset=>{const i=(m+offset+24)%24;return {name:mountains[i],bearing:i*15};});
  }
  const api={directions,short,mountains,person,angle,read,bearing,mainMountains};
  if(typeof module!=='undefined'&&module.exports)module.exports=api;
  else root.FengCore=api;
})(typeof globalThis!=='undefined'?globalThis:this);

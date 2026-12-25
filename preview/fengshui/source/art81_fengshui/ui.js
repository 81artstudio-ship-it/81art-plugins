'use strict';
const C=window.FengCore,$=id=>document.getElementById(id);
let center=null, targetVector=null, houseVector=null, snapshot=null;
const esc=s=>String(s).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&apos;'}[c]));
const coord=(a,r)=>[240+Math.sin(a*Math.PI/180)*r,240-Math.cos(a*Math.PI/180)*r];
const xy=(a,r)=>coord(a,r).join(' ');
const polarPath=(start,end,inner,outer)=>`M ${xy(start,outer)} A ${outer} ${outer} 0 0 1 ${xy(end,outer)} L ${xy(end,inner)} A ${inner} ${inner} 0 0 0 ${xy(start,inner)} Z`;
function tx(a,r,t,sz,fill,weight=500){const [x,y]=coord(a,r);return `<text x="${x}" y="${y}" text-anchor="middle" dominant-baseline="middle" font-size="${sz}" font-weight="${weight}" fill="${fill}">${esc(t)}</text>`;}
function wheel(p,house,target,rotation=0){
  let s='<svg xmlns="http://www.w3.org/2000/svg" class="chart" viewBox="0 0 480 480" font-family="Segoe UI, Arial, sans-serif" role="img" aria-label="La bàn Bát Trạch">';
  s+='<circle cx="240" cy="240" r="237" fill="#191b20" stroke="#555962"/>';
  for(const d of p.sectors){
    const a=d.bearing+rotation;
    s+=`<path d="${polarPath(a-22.5,a+22.5,67,162)}" fill="${d.good?'#214738':'#512b35'}" stroke="#6d737b" stroke-width="1"/>`;
    s+=tx(a,135,d.direction,12,'#e1e4e9',600)+tx(a,111,d.name,12,d.good?'#a1f1ba':'#ffbec5',700);
  }
  C.mountains.forEach((m,i)=>{
    const a=i*15+rotation;
    s+=`<path d="${polarPath(a-7.5,a+7.5,162,207)}" fill="#252930" stroke="#575c67"/>`;
    s+=tx(a,184,m,11,'#f1f2f4');
  });
  for(let i=0;i<360;i+=5){
    const a=i+rotation,major=i%15===0;
    s+=`<line x1="${coord(a,209)[0]}" y1="${coord(a,209)[1]}" x2="${coord(a,major?219:214)[0]}" y2="${coord(a,major?219:214)[1]}" stroke="#969da9" stroke-width="${major?1.5:0.8}"/>`;
    if(i%45===0)s+=tx(a,223,i===0?'B':i+'°',10,'#f7c780',700);
  }
  const line=(a,color,sz,dash='')=>{const [x,y]=coord(a+rotation,207);return `<line x1="240" y1="240" x2="${x}" y2="${y}" stroke="${color}" stroke-width="${sz}" ${dash?'stroke-dasharray="'+dash+'"':''}/>`;};
  s+=line(house,'#ffd06f',3);
  if(target!==null)s+=line(target,'#80cfff',2,'5 5');
  s+='<circle cx="240" cy="240" r="65" fill="#1b1e23" stroke="#848994" stroke-width="2"/>';
  s+=tx(0,20,p.name,25,'#fff',700)+tx(180,12,p.year+' · '+(p.sex==='male'?'Nam':'Nữ'),12,'#cfd4dc')+tx(180,30,p.group,10,'#bac0cb');
  return s+'</svg>';
}
function num(id){const v=$(id).value;if(!v.trim())throw Error('Nhập đủ thông số.');const n=Number(v);if(!Number.isFinite(n))throw Error('Số không hợp lệ.');return n;}
function bearingInput(id){return C.angle(num(id));}
function text(id,v){$(id).textContent=v;}
function update(){
  try{
    const p=C.person(num('year'),$('sex').value),north=bearingInput('north'),house=bearingInput('house');
    if(houseVector){$('house').value=C.bearing(...houseVector,north).toFixed(3);}
    if(targetVector){$('target').value=C.bearing(...targetVector,north).toFixed(3);}
    const h=bearingInput('house'),target=$('target').value.trim()?bearingInput('target'):null;
    const diameter=num('diameter');
    if(diameter<200||diameter>500000)throw Error('Đường kính từ 200 đến 500.000 mm.');
    const data=C.read(p,h),svg=wheel(p,h,target,0);
    $('wheel').innerHTML=svg;
    $('summary').innerHTML=`<b class="${data.good?'good':'bad'}">${esc(data.name)}</b><div>${esc(data.direction)} · ${h.toFixed(1)}° · Sơn ${esc(data.mountain)}</div><div class="status">3 sơn lân cận: ${C.mainMountains(h).map(m=>esc(m.name)).join(' · ')}${data.nearBoundary?' · Gần ranh sơn, cần đo lại.':''}</div>`;
    $('directionTable').innerHTML='<table class="table">'+p.sectors.map(d=>`<tr><td>${esc(d.direction)}</td><td class="${d.good?'good':'bad'}">${esc(d.name)}</td></tr>`).join('')+'</table>';
    if(target!==null){const t=C.read(p,target);text('targetResult',`${$('targetType').value}: ${t.angle.toFixed(1)}° · ${t.direction} · ${t.name} · Sơn ${t.mountain}${t.nearBoundary?' · Gần ranh sơn':''}`);}
    else text('targetResult','Chưa chọn vị trí.');
    snapshot={year:p.year,sex:p.sex,diameter,north,house:h,sectors:p.sectors.map(d=>d.name),svg};
    text('error','');$('place').disabled=!center||!window.sketchup;$('export').disabled=!window.sketchup;
  }catch(e){snapshot=null;text('error',e.message);$('place').disabled=true;$('export').disabled=true;$('summary').textContent='Chưa có kết quả hợp lệ.';$('directionTable').textContent='';$('wheel').textContent='';text('targetResult','Chưa có kết quả hợp lệ.');}
}
function host(name,...args){if(window.sketchup&&typeof window.sketchup[name]==='function')window.sketchup[name](...args);else text('error','Chức năng cần mở trong SketchUp.');}
window.receivePick=d=>{
  try{
    if(d.mode==='center'){center=d.point;targetVector=null;$('target').value='';text('centerStatus','Đã chọn tâm nhà.');}
    else if(d.mode==='north'){$('north').value=C.bearing(d.dx,d.dy).toFixed(3);}
    else if(d.mode==='house'){houseVector=[d.dx,d.dy];$('house').value=C.bearing(...houseVector,bearingInput('north')).toFixed(3);}
    else if(d.mode==='target'){targetVector=[d.dx,d.dy];$('target').value=C.bearing(...targetVector,bearingInput('north')).toFixed(3);}
    update();
  }catch(e){text('error',e.message);}
};
['year','sex','north','house','target','diameter','targetType'].forEach(id=>$(id).addEventListener('input',()=>{if(id==='house')houseVector=null;if(id==='target')targetVector=null;update();}));
$('center').onclick=()=>host('pick','center');
$('pickNorth').onclick=()=>host('pick','north');
$('pickHouse').onclick=()=>host('pick','house');
$('pickTarget').onclick=()=>host('pick','target');
$('place').onclick=()=>{if(snapshot&&center){const {svg,...data}=snapshot;host('place',JSON.stringify(data));}};
$('export').onclick=()=>{if(snapshot)host('export',snapshot.svg);};
update();

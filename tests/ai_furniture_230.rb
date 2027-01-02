require ARGV[0]
require ARGV[1]
p=ART81::FurniturePlan
def assert(b,msg);raise msg unless b;end
def rejects;begin;yield;rescue StandardError;return;end;raise 'expected rejection';end
x=p.build([500,400,450],{'name'=>'Tab','bays'=>[{'drawers'=>1}]})
assert(x['boards'].length==11,'one drawer board count')
assert(x['hardware'][0]['qty']==1 && x['hardware'][0]['length']==350,'ray length and qty')
assert(x['notes'].any?{|s|s.include?('giả định')},'draft clearance disclosed')
y=p.build([500,400,450],{'bays'=>[{'drawers'=>2}]})
assert(y['boards'].length==17 && y['drawer_count']==2,'two drawers')
z=p.build([1200,600,850],{'bays'=>[{'drawers'=>2,'shelves'=>1,'doors'=>1,'drawer_zone'=>360},{'drawers'=>0,'shelves'=>2,'doors'=>2}],
'rail_type'=>'Ray bi 3 tầng giảm chấn','rail_length'=>500,'side_clearance'=>12.7,'rear_clearance'=>10,'vertical_clearance'=>12})
assert(z['hardware'][0]['qty']==2,'mixed ray')
assert(z['boards'].count{|b|b['name'].include?('Cánh')}==3,'mixed doors')
assert(z['boards'].count{|b|b['name'].include?('Đợt')}==4,'shelves and separator')
[x,y,z].each do |plan|
 plan['boards'].each do |b|
   assert(b['size'].all?{|s|s>0},'positive board')
   assert((0..2).any?{|i|i!=b['grain_axis']&&(b['size'][i]-b['thickness']).abs<0.001},'thickness axis')
 end
end
rejects{p.build([500,250,450],{'bays'=>[{'drawers'=>1}],'rail_length'=>500})}
rejects{p.build([500,400,450],{'bays'=>[{'drawers'=>10}]})}
rejects{p.build([500,400,450],{'bays'=>[{'width'=>300},{'width'=>300}]})}
puts 'PASS one/two drawer, mixed bays, board geometry, rail sizing and invalid configuration rejection'

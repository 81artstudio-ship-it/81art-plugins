require 'json'
require 'digest'
ROOT=File.expand_path('core')
module Sketchup
  def self.version; '22.0.316'; end
  def self.find_support_file(name); ROOT; end
end
core=File.join(ROOT,'art81_tools')
eval(File.read(File.join(core,'runtime.rb')).sub("require 'sketchup.rb'",""))
u=File.read(File.join(core,'updater.rb'))
eval("module ART81; module Tools; extend self\n"+u[u.index('    def archive_entries(path)')...u.index('    def update_busy?')]+"\nend; end")
load File.join(core,'archive_safety.rb')
online=File.read(File.join(core,'online_updates.rb'))
eval(online[online.index('module ART81')...online.index('    def fetch(url, limit)')]+"\nend; end")
manifest=ART81::OnlineUpdates.manifest(File.binread('versions.json'))
def check(v,msg='assertion failed');raise msg unless v;end
%w[ai_assistant cabinet].each do |id|
 p=manifest.find { |e|e['id']==id }
 check(File.size(p['filename'])==p['size'] && Digest::SHA256.file(p['filename']).hexdigest==p['sha256'])
 payload=ART81::Tools.archive_payload(p['filename'])
 c=ART81::Tools.check_package_contract(payload,p['loader'])
 check(c['version']==p['version'])
end
load 'cabinet/art81_cabinet/templates.rb'
load 'cabinet/art81_cabinet/repeat.rb'
t=ART81::CabinetTemplates
def board(name,lo,hi);{'path'=>name,'lo'=>lo,'hi'=>hi,'features'=>[[],[],[]]};end
rows=[
 board('Hồi trái',[0,17,0],[17,441,350]),
 board('Hồi phải',[483,17,0],[500,441,350]),
 board('Đáy',[17,17,0],[483,441,17]),
 board('Nóc',[17,17,333],[483,441,350]),
 board('Hậu',[17,441,17],[483,450,333]),
 board('Mặt hộc',[0,0,30],[500,17,320]),
 board('Thành trái',[29,30,65],[46,400,290]),
 board('Thành phải',[454,30,65],[471,400,290]),
 board('Thành trước',[46,30,65],[454,47,290]),
 board('Thành sau',[46,383,65],[454,400,290]),
 board('Đáy hộc',[46,47,65],[454,383,74])
]
old=[500,450,350]
sample=[{'id'=>'abcdef012345','name'=>'MẪU TAB 1'}]
q=t.template_direct_request('Dựng theo TAB 1, chia hai hộc ngang',sample)
check(q && q['template_repeat_count']==2 && q['template_repeat_axis']=='horizontal','alias')
q=t.template_direct_request('Dùng mẫu TAB 1 theo kích thước khối chia 3 hộc đứng',sample)
check(q && q['template_repeat_count']==3 && q['template_repeat_axis']=='vertical' && q['fit']=='selection','fit alias')
p=t.repeat_plan(rows,old,[1000,450,350],t.repeat_options({'template_repeat_count'=>2}))
check(p[:count]==2 && p[:dividers].length==1 && p[:parts].count{|x|x[:group]==0}==5,'one shell')
check((p[:bay]-474.5).abs<0.01 && (p[:front]-499).abs<0.01,'bay/front')
check((p[:dividers][0]['hi'][0]-p[:dividers][0]['lo'][0]-17).abs<0.01,'divider')
p[:parts].each do |x|
 dims=x[:row]['hi'].zip(x[:row]['lo']).map{|a,b|a-b}
 newdims=x[:box]['hi'].zip(x[:box]['lo']).map{|a,b|a-b}
 i=dims.index(dims.min)
 check((newdims[i]-dims[i]).abs<0.01,'stock thickness')
end
%w[horizontal vertical].each do |axis|
 dims=axis=='horizontal' ? [1500,450,350] : [500,450,700]
 n=axis=='horizontal' ? 3 : 2
 plan=t.repeat_plan(rows,old,dims,t.repeat_options({'template_repeat_count'=>n,'template_repeat_axis'=>axis}))
 check(plan[:count]==n && plan[:dividers].length==(axis=='horizontal' ? n-1 : 0),'layout')
end
begin
 t.repeat_plan(rows,old,[200,450,350],t.repeat_options({'template_repeat_count'=>3}))
 raise 'wrongly accepted undersized cabinet'
rescue RuntimeError=>e
 check(e.message!='wrongly accepted undersized cabinet')
end
puts 'PASS: real installer, Vietnamese command, single carcass, 2/3 drawer repeats, side divider, 17/9mm thickness, vertical repeat and too-small rejection'

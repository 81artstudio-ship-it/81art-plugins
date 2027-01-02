require 'json'
require 'digest'
require 'tmpdir'
require 'fileutils'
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
def check(v);raise 'assertion failed' unless v;end
packages={}
%w[ai_assistant cabinet].each do |id|
 p=manifest.find { |e|e['id']==id }
 check(File.size(p['filename'])==p['size'] && Digest::SHA256.file(p['filename']).hexdigest==p['sha256'])
 payload=ART81::Tools.archive_payload(p['filename'])
 c=ART81::Tools.check_package_contract(payload,p['loader'])
 check(c['version']==p['version'])
 packages[id]=payload
end
load 'cabinet/art81_cabinet/templates.rb'
t=ART81::CabinetTemplates
ai=packages['ai_assistant']['art81_ai_assistant/main.rb'].force_encoding('UTF-8')
check(ai.include?("call_service('cabinet.templates.save.v1'") && ai.include?("call_service('cabinet.templates.insert.v1'"))
cab=packages['cabinet']['art81_cabinet/main.rb'].force_encoding('UTF-8')
check(cab.include?("register_service('cabinet.templates.save.v1'") && cab.include?("register_service('cabinet.templates.insert.v1'"))
Dir.mktmpdir do |dir|
 root=File.join(dir,'C:\\Users\\Mẫu')
 FileUtils.mkdir_p(root)
 t.define_singleton_method(:template_dir){root}
 id='abcdef012345';folder=File.join(root,id)
 FileUtils.mkdir_p(folder)
 File.binwrite(File.join(folder,'model.skp'),'fixture')
 File.binwrite(File.join(folder,'meta.json'),JSON.generate({'id'=>id,'name'=>'MẪU TAB 1','size'=>[500,450,350],'created'=>'2027-01-02','adaptable'=>false}))
 check(t.template_entries.length==1 && t.template_catalog.first['name']=='MẪU TAB 1')
 check(t.template_direct_request('dựng tab theo mẫu tab 1')['id']==id)
 check(t.template_direct_request('dùng mẫu tab 1 để dựng theo kích thước khối')['fit']=='selection')
end
rows=[{'lo'=>[0,0,0],'hi'=>[17,450,350]},{'lo'=>[483,0,0],'hi'=>[500,450,350]},{'lo'=>[29,0,0],'hi'=>[471,450,9]}]
out=t.template_adapt_plan(rows,[500,450,350],[800,433,350])
check((out[1]['hi'][0]-out[1]['lo'][0]-17).abs<1e-6)
check((out[2]['hi'][2]-out[2]['lo'][2]-9).abs<1e-6)
check((out[2]['lo'][0]-out[0]['hi'][0]-12).abs<1e-6)
check((out[1]['hi'][0]-800).abs<1e-6 && (out[1]['hi'][1]-433).abs<1e-6)
map=t.template_axis_map([[0,500],[0,17],[483,500]],500,800,[[180,220]],[180,200,220])
check((map[220]-map[180]-40).abs<1e-6)
check((map[200]-map[180]-20).abs<1e-6)
tr=Struct.new(:to_a).new([-1,0,0,0,0,2,0,0,0,0,1,0,0,0,0,1])
check(t.template_axis_frame?(tr))
tr2=Struct.new(:to_a).new([1,1,0,0,0,1,0,0,0,0,1,0,0,0,0,1])
check(!t.template_axis_frame?(tr2))
puts 'PASS: real updater both packages, common library, command aliases, feature lock and 17/9 mm board math'

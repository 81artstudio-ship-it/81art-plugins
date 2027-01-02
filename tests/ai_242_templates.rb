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
p=ART81::OnlineUpdates.manifest(File.binread('versions.json')).find { |e|e['id']=='ai_assistant' }
raise 'checksum' unless File.size(p['filename'])==p['size'] && Digest::SHA256.file(p['filename']).hexdigest==p['sha256']
payload=ART81::Tools.archive_payload(p['filename'])
contract=ART81::Tools.check_package_contract(payload,p['loader'])
raise 'contract version' unless contract['version']=='2.4.2'
src=payload.fetch('art81_ai_assistant/main.rb').force_encoding('UTF-8')
mod=Module.new
mod.module_eval('extend self')
mod.module_eval(src[src.index('    def template_dir')...src.index('    def schema')])
def check(v);raise 'assertion failed' unless v;end
Dir.mktmpdir do |dir|
 root=File.join(dir,'C:\\Users\\Mẫu')
 FileUtils.mkdir_p(root)
 mod.define_singleton_method(:template_dir){root}
 id='abcdef012345';folder=File.join(root,id)
 FileUtils.mkdir_p(folder)
 File.binwrite(File.join(folder,'model.skp'),'fixture')
 File.binwrite(File.join(folder,'meta.json'),JSON.generate({'id'=>id,'name'=>'MẪU TAB 1','size'=>[500,450,350],'created'=>'2027-01-02','adaptable'=>false}))
 check(mod.template_entries.length==1)
 check(mod.template_catalog.first['name']=='MẪU TAB 1')
 check(mod.template_direct_request('dựng tab theo mẫu tab 1')['id']==id)
 result=mod.template_direct_request('dùng mẫu tab 1 để dựng theo kích thước khối')
 check(result['id']==id && result['fit']=='selection')
 check(mod.template_direct_request('dựng tab theo mẫu TAB-1 nguyên mẫu')['fit']=='exact')
 check(mod.template_direct_request('có thể dựng tab theo mẫu tab 1 không?').nil?)
 check(mod.template_direct_request('dựng tab theo mẫu tab 1 và khoan lỗ mới').nil?)
end
# mock root-space translation; validate recursive traversal retains parent-chain coordinates
module Geom
  class Transformation
    attr_reader :v
    def initialize(v=[0,0,0]);@v=v;end
    def *(o);Transformation.new(@v.zip(o.v).map{|a,b|a+b});end
  end
end
Point=Struct.new(:to_a)
Bounds=Struct.new(:min,:max)
Defn=Struct.new(:entities,:bounds)
class Node
 attr_reader :definition,:transformation,:leaf,:unique
 def initialize(defn,pos,leaf);@definition=defn;@transformation=Geom::Transformation.new(pos);@leaf=leaf;@unique=false;end
 def locked?;false;end
 def hidden?;false;end
 def make_unique;@unique=true;end
end
mod.define_singleton_method(:group?){|e|e.is_a?(Node)}
mod.define_singleton_method(:rigid_frame?){|e|true}
mod.define_singleton_method(:template_axis_frame?){|tr|true}
mod.define_singleton_method(:template_box?){|e,_world|e.leaf}
mod.define_singleton_method(:mm){|v|v.round(2)}
mod.define_singleton_method(:template_world_bounds) do |e,w|
 b=e.definition.bounds;Bounds.new(Point.new(b.min.to_a.zip(w.v).map{|a,c|a+c}),Point.new(b.max.to_a.zip(w.v).map{|a,c|a+c}))
end
box=Defn.new([],Bounds.new(Point.new([0,0,0]),Point.new([17,400,350])))
a=Node.new(box,[0,0,0],true);b=Node.new(box,[466,0,0],true)
drawer=Node.new(Defn.new([a,b],nil),[17,0,0],false)
root=Defn.new([drawer],Bounds.new(Point.new([0,0,0]),Point.new([500,450,350])))
rects=mod.template_rectangles(root,true)
check(rects.length==2 && drawer.unique && a.unique && b.unique)
check(rects[0]['lo']==[17,0,0] && rects[1]['hi']==[500,400,350])
rows=[{'lo'=>[0,0,0],'hi'=>[17,450,350]},{'lo'=>[483,0,0],'hi'=>[500,450,350]},{'lo'=>[29,0,0],'hi'=>[471,450,17]}]
out=mod.template_adapt_plan(rows,[500,450,350],[800,433,350])
check((out[1]['hi'][0]-out[1]['lo'][0]-17).abs<1e-6)
check((out[2]['lo'][0]-out[0]['hi'][0]-12).abs<1e-6)
check((out[1]['hi'][0]-800).abs<1e-6 && (out[1]['hi'][1]-433).abs<1e-6)
puts 'PASS: production updater, literal directory enumeration, Vietnamese commands, nested board traversal and 800x433x350 adaptation math'

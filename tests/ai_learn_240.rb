require 'json'
require 'digest'
require 'fileutils'
require 'tmpdir'
load ARGV.fetch(0)
m=ART81::AiAssistant
def check(v); raise 'assertion failed' unless v; end
# Width 500, 17 mm sides, 12 mm clearance, 17mm interior board.
rects=[
 {'lo'=>[0.0,0.0,0.0],'hi'=>[17.0,400.0,500.0]},
 {'lo'=>[483.0,0.0,0.0],'hi'=>[500.0,400.0,500.0]},
 {'lo'=>[29.0,0.0,0.0],'hi'=>[471.0,400.0,17.0]}
]
out=m.template_adapt_plan(rects,[500.0,400.0,500.0],[650.0,450.0,600.0])
check((out[0]['hi'][0]-17).abs<1e-6)
check((out[1]['hi'][0]-650).abs<1e-6)
check((out[1]['hi'][0]-out[1]['lo'][0]-17).abs<1e-6)
check((out[2]['lo'][0]-out[0]['hi'][0]-12).abs<1e-6)
check((out[1]['lo'][0]-out[2]['hi'][0]-12).abs<1e-6)
check((out[2]['hi'][2]-out[2]['lo'][2]-17).abs<1e-6)
begin
 m.template_adapt_plan(rects,[500.0,400.0,500.0],[30.0,400.0,500.0])
 raise 'unexpected success'
rescue RuntimeError=>e
 check(e.message!='unexpected success')
end
Dir.mktmpdir do |dir|
 m.define_singleton_method(:template_dir){dir}
 id='012345abcdef'
 FileUtils.mkdir_p(File.join(dir,id))
 File.write(File.join(dir,id,'model.skp'),'fixture')
 File.write(File.join(dir,id,'meta.json'),JSON.generate({'id'=>id,'name'=>'TAB-01','size'=>[500,400,500],'created'=>'2027-01-02','adaptable'=>true}))
 check(m.template_catalog.first['id']==id)
 check(m.template_find(id)['name']=='TAB-01')
 begin
   m.template_find('../outside')
   raise 'unexpected success'
 rescue RuntimeError=>e
   check(e.message!='unexpected success')
 end
end
puts 'Template adaptation, discovery and path validation pass'

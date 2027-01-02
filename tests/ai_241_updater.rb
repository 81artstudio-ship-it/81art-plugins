# Run actual production updater code, with a minimal SketchUp version/path mock.
require 'json'
require 'digest'
require 'fileutils'
require 'tmpdir'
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
p=manifest.find { |e|e['id']=='ai_assistant' }
raise 'version' unless p['version']=='2.4.1' && ART81::OnlineUpdates.newer?(p['version'],'2.0.4')
raise 'checksum' unless File.size(p['filename'])==p['size'] && Digest::SHA256.file(p['filename']).hexdigest==p['sha256']
loader=p['loader']
old=ART81::Tools.archive_payload('81ART_AI_Assistant_v2.4.0.rbz')
begin
  ART81::Tools.check_package_contract(old,loader)
  raise 'Regression: original broken package wrongly accepted'
rescue RuntimeError=>e
  raise unless e.message.include?('Danh sách mã không khớp nội dung gói')
end
payload=ART81::Tools.archive_payload(p['filename'])
contract=ART81::Tools.check_package_contract(payload,loader)
raise 'contract version' unless contract['version']==p['version']
old_contract=JSON.parse(old.fetch('art81_ai_assistant/art81_contract.json'))
raise 'reload compatibility' unless contract['reload']==old_contract['reload']
src=payload.fetch('art81_ai_assistant/main.rb')
raise 'PIN or template missing' unless src.include?('PIN_DIGEST=') && src.include?("when 'template_learn'") && src.include?("when 'template_use'")
mod=Module.new
mod.module_eval('extend self')
mod.module_eval(src[src.index('    def template_dir')...src.index('    def schema')])
rects=[{'lo'=>[0.0,0.0,0.0],'hi'=>[17.0,400.0,500.0]},{'lo'=>[483.0,0.0,0.0],'hi'=>[500.0,400.0,500.0]},{'lo'=>[29.0,0.0,0.0],'hi'=>[471.0,400.0,17.0]}]
out=mod.template_adapt_plan(rects,[500.0,400.0,500.0],[650.0,450.0,600.0])
raise 'board thickness' unless (out[1]['hi'][0]-out[1]['lo'][0]-17).abs<1e-6
raise 'clearance' unless (out[2]['lo'][0]-out[0]['hi'][0]-12).abs<1e-6
puts 'PASS: real 1.8.36 updater rejects old package, accepts new CRC/Ruby/contract, manifest, reload and template math'

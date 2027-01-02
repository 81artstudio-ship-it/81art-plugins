require 'tmpdir'
require 'digest'
require 'json'
root=File.expand_path(ARGV[0])
require File.join(root,'art81_cabinet/templates')
require File.join(root,'art81_cabinet/library')
module ART81
  module Runtime
    def self.ensure_available!(*);true;end
  end
end
# Native API doubles for filesystem lifecycle only; they do not prove geometry.
module Sketchup
  class << self
    attr_accessor :active_model
    def prefs;@prefs||={};end
    def read_default(a,b,c);prefs.fetch([a,b],c);end
    def write_default(a,b,c);prefs[[a,b]]=c;end
  end
end
class Numeric
  def to_mm;self;end
end
Box=Struct.new(:width,:height,:depth)
Definition=Struct.new(:bounds,:entities) do
  def valid?;true;end
end
class Model
  attr_reader :aborts
  def initialize;@aborts=0;end
  def active_path;nil;end
  def start_operation(*);true;end
  def abort_operation;@aborts+=1;end
  def definitions;self;end
  def load(*);Definition.new(Box.new(1000,600,720),[]);end
end
Sketchup.active_model=Model.new
e=ART81::CabinetTemplates
def e.template_rectangles(*);[{},{}];end
def check(x,msg);raise msg unless x;end
Dir.mktmpdir do |dir|
 ENV['APPDATA']=File.join(dir,'original')
 builtin=e.library_default
 check(e.template_entries.size==1,'default not in shared catalog')
 check(e.library_default==builtin,'default duplicate')
 path=File.join(dir,'sample.skp');File.binwrite(path,'s'*200)
 row=e.library_import(path,'TAB 1','Tab','Test','Material A')
 check(e.library_import(path,'duplicate')['id']==row['id'],'dedup')
 check(e.template_entries.length==2,'catalog count')
 check(e.template_direct_request('dựng tab 1')['id']==row['id'],'named match')
 e.library_edit(row['id'],'TAB 2','Tab','New')
 check(e.template_find(row['id'])['name']=='TAB 2','edit')
 e.library_set_default(row['id']);check(e.library_default==row['id'],'selected default')
 e.library_reset_default;check(e.library_default==builtin,'reset')
 exported=e.library_export(dir)
 folder=exported[:message].split(' tới ',2).last
 check(File.file?(File.join(folder,'library.json')),'export manifest')
 ENV['APPDATA']=File.join(dir,'new-computer')
 e.library_import_folder(folder)
 check(e.template_entries.length==2,'import folder count')
 check(e.template_entries.any?{|r|r['root_material']=='Material A'},'metadata preserved')
 e.library_import_folder(folder);check(e.template_entries.length==2,'repeat import duplicate')
 id=e.template_entries.find{|r|r['name']=='TAB 2'}['id'];e.library_remove(id)
 check(e.template_entries.size==1,'remove')
 check(Dir.children(File.join(e.template_dir,'.trash')).length==1,'trash recovery')
 check(Sketchup.active_model.aborts>=4,'temporary import operations abort')
end
def row(lo,hi);{'lo'=>lo,'hi'=>hi,'features'=>[[],[],[]]};end
rows=[row([0,0,0],[17,600,720]),row([983,0,0],[1000,600,720]),row([17,0,0],[983,600,17]),row([491.5,0,17],[508.5,600,703]),row([17,0,703],[983,80,720]),row([17,520,703],[983,600,720]),row([8,574,8],[992,583,712])]
maps=e.template_maps(e.template_rail_features(rows),[1000,600,720],[1500,650,800])
dims=rows.map{|r| e.template_map_point(r['hi'],maps).zip(e.template_map_point(r['lo'],maps)).map{|x,y|x-y}}
check([dims[0][0],dims[1][0],dims[2][2],dims[3][0],dims[4][2]].all?{|x|(x-17).abs<0.01},'17mm')
check((dims[6][1]-9).abs<0.01,'9mm')
check((dims[4][1]-80).abs<0.01 && (dims[5][1]-80).abs<0.01,'rails')
drawer=File.read(ARGV[1]);ai=File.read(ARGV[2]);cabinet=File.read(File.join(root,'art81_cabinet/main.rb'))
check(!drawer.include?('CabinetTemplates') && !drawer.include?('CabinetStandards') && drawer.include?("library_service('fit',id,front,source)"),'drawer ownership')
check(!ai.include?('CabinetTemplates') && !ai.include?('AI_Templates') && ai.include?("cabinet.library.catalog.v1"),'AI ownership')
check(cabinet.include?("ART81::Runtime.with_task('art81.cabinet')"),'owner lease')
puts 'PASS shared storage, default, import/export, edit, recovery, duplicate prevention, rail/board thickness, ownership boundaries'

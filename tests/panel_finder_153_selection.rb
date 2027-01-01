require 'json'
module Sketchup
 class << self; attr_accessor :active_model; end
 Layer=Struct.new(:visible?)
 class Entity
  @@id=0
  attr_accessor :material,:hidden,:locked,:layer,:label
  def initialize(material=nil); @material=material; @layer=Layer.new(true); @@id+=1; @id=@@id; end
  def persistent_id;@id;end
  def valid?;true;end
  def hidden?;!!hidden;end
  def locked?;!!locked;end
 end
 class Face<Entity;attr_accessor :back_material;end
 class Definition
  attr_accessor :entities,:instances
  def initialize(entities);@entities=entities;@instances=[];end
 end
 class ComponentInstance<Entity
  attr_accessor :definition
  def initialize(d,m=nil);super(m);@definition=d;d.instances<<self;end
  def transformation;[1,2,3];end
  def make_unique
   old=@definition
   children=old.entities.map do |e|
    n=e.is_a?(Face) ? Face.new(e.material) : ComponentInstance.new(e.definition,e.material)
    n.back_material=e.back_material if e.is_a?(Face)
    n.label=e.label;n.layer=e.layer;n.locked=e.locked;n.hidden=e.hidden;n
   end
   old.instances.delete(self);@definition=Definition.new(children);@definition.instances<<self
  end
 end
 class Group<ComponentInstance;end
end
Mat=Struct.new(:name,:texture) do
 def valid?;true;end
end
class Materials<Array
 def [](x);x.is_a?(String) ? find{|m|m.name==x} : super;end
 def current;first;end
end
class Model
 attr_accessor :selection,:materials,:active_path,:committed,:aborted,:started
 def initialize;@selection=[];@active_path=nil;@materials=Materials.new;end
 def start_operation(*);@started=true;true;end
 def commit_operation;@committed=true;end
 def abort_operation;@aborted=true;end
 def active_view;self;end
 def invalidate;end
end
MB_YESNO=1; IDYES=6
module UI
 class << self;attr_accessor :answer;end
 self.answer=IDYES
 def self.messagebox(*);answer;end
end
module ART81
 module PanelFinderIntegrated
  extend self
  LIMIT=20000
  def container?(e);e.is_a?(Sketchup::ComponentInstance);end
  def abf_label?(e);!!e.label;end
  def emit(fn,data);@last=[fn,data];end
  def clear_state;@selection_material_scan=nil;end
  def last;@last;end
 end
end
source=File.read(ARGV.fetch(0))
a=source.index('    def selection_material_protected?')
b=source.index('    # Only dismantle assembly wrappers.',a)
raise 'source block missing' unless a&&b
ART81::PanelFinderIntegrated.module_eval(source[a...b])
def assert(v,msg); raise msg unless v;end
p=ART81::PanelFinderIntegrated
model=Model.new;Sketchup.active_model=model
old=Mat.new('Oak',true);target=Mat.new('MDF White',nil);model.materials.concat([old,target])
face=Sketchup::Face.new(old);face.back_material=old
label=Sketchup::Group.new(Sketchup::Definition.new([Sketchup::Face.new(old)]),old);label.label=true
inner=Sketchup::ComponentInstance.new(Sketchup::Definition.new([face,label]),old)
outer_def=Sketchup::Definition.new([inner])
chosen=Sketchup::Group.new(outer_def,old);outside=Sketchup::Group.new(outer_def,old)
locked_face=Sketchup::Face.new(old);locked_face.hidden=true
locked=Sketchup::Group.new(Sketchup::Definition.new([locked_face]),old)
plain=Sketchup::Face.new(old)
model.selection=[chosen,locked,plain]
p.scan_selection_materials
data=p.last[1]
assert(data[:roots]==2&&data[:faces]==2&&data[:containers]==2&&data[:labels]==1&&data[:skipped]==1,'scan counts')
assert(data[:preferred]=='Oak','preferred')
UI.answer=0;p.apply_selection_material('MDF White');assert(!model.started,'cancel does not mutate')
UI.answer=IDYES;model.selection=[chosen]
begin;p.apply_selection_material('MDF White');raise 'stale selection accepted';rescue RuntimeError=>e;raise unless e.message.include?('Vùng chọn đã thay đổi');end
model.selection=[chosen,locked,plain];p.apply_selection_material('MDF White')
assert(model.committed,'commit')
assert(chosen.definition!=outside.definition,'outer isolated')
new_inner=chosen.definition.entities.first
assert(new_inner.definition!=inner.definition,'nested isolated')
new_face,new_label=new_inner.definition.entities
assert([chosen,new_inner,new_face,plain].all?{|e|e.material==target},'material assigned')
assert(new_face.back_material==target&&plain.back_material==target,'back material')
assert(face.material==old&&outside.material==old&&inner.material==old,'other shared instance untouched')
assert(new_label.material==old&&locked.material==old&&locked_face.material==old,'label/hidden preserved')
assert(p.last[0]=='selectionMaterialDone','completion')
model.active_path=[chosen]
begin;p.scan_selection_materials;raise 'edit context accepted';rescue RuntimeError=>e;raise unless e.message.include?('Thoát chế độ');end
puts 'PASS selection scan, target choice, cancellation, stale selection rejection, nested isolation, both face sides, ABF/hidden preservation, edit context guard'

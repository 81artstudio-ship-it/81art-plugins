require 'json'
class Numeric; def mm; self/25.4; end; end
module Sketchup
  class Group; def locked?;false;end; def hidden?;false;end;end
  class ComponentInstance;end
  class << self;attr_accessor :active_model;end
end
module Geom
  class Transformation;def self.translation(p);p;end;end
end
module ART81
 module AiAssistant;extend self;end
 module PanelFinderIntegrated
  extend self
  def hinge_container?(e);e.is_a?(Sketchup::Group);end
  def hinge_record(path);{height:700.0,width:400.0,thickness:17.0,name:'Cánh'};end
  def ray_record(path);{depth:470.0,height:120.0,thickness:17.0,inferred:false,name:'Hông'};end
 end
 module DrawerBox
  def self.source_frame(m,s);[[500.mm,450.mm,150.mm],:frame];end
  def self.build_box(m,mode,dims,frame,source);[mode,dims,source];end
 end
end
def piece(s,a,b);i=s.index(a);j=s.index(b,i);raise 'missing' unless i&&j;s[i...j];end
def rejects;begin;yield;rescue StandardError;return;end;raise 'expected rejection';end
ai=ART81::AiAssistant;s=File.read(ARGV[0]);p=ART81::PanelFinderIntegrated
ai.module_eval(piece(s,'    AGENT_TOOLS=','    def agent_tool_available?'))
ai.module_eval(piece(s,'    def number(plan,','    def valid_plan(raw)'))
ai.module_eval(piece(s,'    def validate_agent_drawer','    def agent_vector('))
p.module_eval(piece(File.read(ARGV[1]),'    AGENT_HINGE_TYPES=','    def clear_state'))
ART81::DrawerBox.module_eval(piece(File.read(ARGV[2]),'    def self.run_agent(options)','    # Align an existing board'))
Model=Struct.new(:selection,:active_path,:bounds)
Bounds=Struct.new(:valid?)
g=Sketchup::Group.new
Sketchup.active_model=Model.new([g,g],[],Bounds.new(false))
# Selection stubs reuse the same instance; actual SketchUp selection is unique.
opts=ai.validate_agent_hardware('hardware.hinge',{'type'=>'Lề A','mode'=>'Giảm chấn','qty'=>nil})
str=p.agent_hardware('hinge',opts);raise str unless str.include?('Lề A – Giảm chấn: 4 cái')
str=p.agent_hardware('ray',ai.validate_agent_hardware('hardware.ray',{'type'=>'Ray bi 3 tầng giảm chấn','qty'=>2}));raise str unless str.include?('450 mm: 4 bộ/cặp')
str=p.agent_hardware('ray',{'type'=>'Ray bánh xe','length'=>500});raise str unless str.include?('2 tấm chưa chốt')
rejects{ai.validate_agent_hardware('hardware.ray',{'qty'=>1.5})}
rejects{p.agent_hardware('hinge',{'type'=>'fake'})}
Sketchup.active_model=Model.new([g],[],Bounds.new(false))
res=ART81::DrawerBox.run_agent({'mode'=>'drawer'});raise 'wrong selected dimensions' unless res[0]==:drawer && res[2]==g
rejects{ART81::DrawerBox.run_agent({'mode'=>'drawer','width'=>500,'depth'=>450,'height'=>150})}
Sketchup.active_model=Model.new([],nil,Bounds.new(false))
res=ART81::DrawerBox.run_agent(ai.validate_agent_drawer({'mode'=>'cabinet','width'=>800,'depth'=>600,'height'=>1000}));raise 'new dims' unless res[0]==:cabinet && res[1].map{|x|(x*25.4).round}==[800,600,1000] && res[2].nil?
rejects{ai.validate_agent_drawer({'mode'=>'cabinet','width'=>800})}
puts 'PASS hinge/ray estimates, pending sizes, selected and new native drawer dispatch'

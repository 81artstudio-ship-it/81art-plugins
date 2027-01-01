module Geom
  Point=Struct.new(:x,:y,:z)
  Axis=Struct.new(:length,:z)
  class Transformation
    attr_reader :sx,:sy,:sz
    def initialize(x=1,y=1,z=1);@sx=x;@sy=y;@sz=z;end
    def *(t);Transformation.new(sx*t.sx,sy*t.sy,sz*t.sz);end
    def xaxis;Axis.new(sx.abs,0);end
    def yaxis;Axis.new(sy.abs,0);end
    def zaxis;Axis.new(sz.abs,sz);end
  end
  class BoundingBox
    def initialize;@p=[];end
    def add(p);@p<<p;end
    def valid?;!@p.empty?;end
    def dim(k);a=@p.map(&k);a.max-a.min;end
    def width;dim(:x);end
    def height;dim(:y);end
    def depth;dim(:z);end
  end
end
module Sketchup
  class << self;attr_accessor :active_model,:status_text;end
  V=Struct.new(:position)
  Layer=Struct.new(:visible?)
  Def=Struct.new(:name,:entities,:bounds)
  class Face
    attr_reader :vertices
    def initialize(points);@vertices=points.map{|p|V.new(p)};end
    def valid?;true;end
  end
  class Group
    @@seq=0
    attr_accessor :name,:definition,:transformation
    def initialize(n,d,t=Geom::Transformation.new);@name=n;@definition=d;@transformation=t;@@seq+=1;@id=@@seq;end
    def persistent_id;@id;end
    def valid?;true;end
    def hidden?;false;end
    def layer;Layer.new(true);end
  end
end
Model=Struct.new(:selection,:active_path)
Pick=Struct.new(:paths,:best_picked) do
 def do_pick(*);end
 def count;paths.length;end
 def path_at(i);paths[i];end
end
View=Struct.new(:pick_helper)
module ART81
 module PanelFinderIntegrated
  extend self
  def container?(e);e.is_a?(Sketchup::Group);end
  def abf_label?(e);e.name=='_abf_label';end
  def label(e);e.name;end
  def names(e);[e.name,e.definition.name];end
  def basis(t);[t.xaxis,t.yaxis,t.zaxis];end
  def emit(fn,d);@last=d;end
  def last;@last;end
 end
end
source=File.read(ARGV.fetch(0));a=source.index('    def hinge_container?');b=source.index('    def clear_state',a);raise 'missing' unless a&&b
p=ART81::PanelFinderIntegrated;p.module_eval(source[a...b])
def pt(x,y,z);Geom::Point.new(x/25.4,y/25.4,z/25.4);end
face=Sketchup::Face.new([pt(0,0,0),pt(450,0,0),pt(450,18,800),pt(0,18,800)])
d=Sketchup::Def.new('door',[face])
a=Sketchup::Group.new('Door A',d);b=Sketchup::Group.new('Door B',d,Geom::Transformation.new(1,1,2))
wr=Sketchup::Group.new('Cabinet',Sketchup::Def.new('Cabinet',[a,b]))
m=Model.new([a,b],[]);Sketchup.active_model=m
p.hinge_add_selection
raise 'count or orientation' unless p.last[:rows].map{|r|r[:height]}.sort==[800.0,1600.0]&&p.last[:rows].all?{|r|r[:width]==450.0&&r[:thickness]==18.0}
p.hinge_clear
v=View.new(Pick.new([[wr,a,face]],wr))
p.hinge_pick(v,0,0);raise 'pick nested' unless p.last[:rows].length==1&&p.last[:rows][0][:id]==[wr,a].map(&:persistent_id).join('.')
p.hinge_pick(v,0,0);raise 'toggle' unless p.last[:rows].empty?
v=View.new(Pick.new([[wr,b,face]],wr));p.hinge_pick(v,0,0);raise 'second door' unless p.last[:rows].first[:height]==1600.0
puts 'PASS selected door dimensions, scale, nested physical path, click toggle'


# one mounting panel per drawer, measured along physical horizontal axis.
sideface=Sketchup::Face.new([pt(0,0,0),pt(450,0,0),pt(450,18,120),pt(0,18,120)])
side=Sketchup::Def.new('Side',[sideface])
left=Sketchup::Group.new('Hông',side)
right=Sketchup::Group.new('Hông 2',side,Geom::Transformation.new(1.1,1,1))
cab=Sketchup::Group.new('Thùng',Sketchup::Def.new('Thùng',[left,right]))
m.selection=[left,right,cab]
p.ray_add_selection
raise 'panel count or dimensions' unless p.last[:rows].size==2&&p.last[:rows].map{|r|r[:depth]}.sort==[450.0,495.0]&&p.last[:rows].all?{|r|r[:height]==120.0&&r[:thickness]==18.0}
p.ray_clear
vr=View.new(Pick.new([[cab,left,sideface]],cab))
p.ray_pick(vr,0,0);raise 'nested panel click' unless p.last[:rows].size==1&&p.last[:rows][0][:id]==[cab,left].map(&:persistent_id).join('.')
p.ray_pick(vr,0,0);raise 'panel click toggle' unless p.last[:rows].empty?
m.selection=[cab]
begin
 p.ray_add_selection
 raise 'whole drawer should not be selected'
rescue RuntimeError=>e
 raise unless e.message.include?('không chọn cả thùng')
end
puts 'PASS mounting panel depth, scaled component, nested physical path, click toggle, assembly rejection'

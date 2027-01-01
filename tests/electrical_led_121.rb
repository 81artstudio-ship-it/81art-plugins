require 'json'
module Geom
  Point=Struct.new(:x,:y,:z) do
    def transform(t);Point.new(x*t.sx,y*t.sy,z*t.sz);end
    def distance(o);Math.sqrt((x-o.x)**2+(y-o.y)**2+(z-o.z)**2);end
  end
  Axis=Struct.new(:length)
  Transform=Struct.new(:sx,:sy,:sz) do
    def *(t);Transform.new(sx*t.sx,sy*t.sy,sz*t.sz);end
    def xaxis;Axis.new(sx.abs);end
    def yaxis;Axis.new(sy.abs);end
    def zaxis;Axis.new(sz.abs);end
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
  V=Struct.new(:position)
  Edge=Struct.new(:start,:end,:curve)
  Loop=Struct.new(:edges)
  Layer=Struct.new(:name,:visible?)
  Def=Struct.new(:name,:entities)
  class Face
    attr_reader :vertices
    def initialize(points,curve=nil);@vertices=points.map{|p| V.new(p)};@curve=curve;end
    def valid?;true;end
    def area(t);100*t.sx*t.sy;end
    def outer_loop;Loop.new(@vertices.each_with_index.map{|v,i|Edge.new(v,@vertices[(i+1)%@vertices.size],@curve)});end
  end
  class ComponentInstance
    attr_accessor :name,:definition,:transformation,:hidden
    def initialize(n,d,t);@name=n;@definition=d;@transformation=t;end
    def valid?;true;end
    def hidden?;!!@hidden;end
    def layer;Layer.new('Untagged',true);end
    def get_attribute(*);false;end
  end
  class Group<ComponentInstance;end
end
Model=Struct.new(:selection,:edit_transform)
load ARGV.fetch(0)
def pt(x,y,z);Geom::Point.new(x/25.4,y/25.4,z/25.4);end
def tr(x=1,y=1,z=1);Geom::Transform.new(x,y,z);end
face=Sketchup::Face.new([pt(0,0,0),pt(600,0,0),pt(600,300,0),pt(0,300,0)])
back=Sketchup::Face.new([pt(0,0,18),pt(600,0,18),pt(600,300,18),pt(0,300,18)])
d=Sketchup::Def.new('Board',[face,back]);a=Sketchup::Group.new('A',d,tr);b=Sketchup::Group.new('B',d,tr(2,1,1))
label=Sketchup::Group.new('_abf_label',d,tr)
wrapper=Sketchup::Group.new('Cabinet',Sketchup::Def.new('Cabinet',[a,b,label]),tr)
m=Model.new([wrapper],tr)
r=ART81::Electrical::LED.scan(m)
raise 'board count' unless r[:rows].size==2
raise 'board dimensions' unless r[:rows].map{|x|x[:long]}.sort==[600.0,1200.0]
raise 'thickness or perimeter' unless r[:rows][0][:thickness]==18.0&&r[:rows][0][:perimeter]==1800.0
m.selection=[a];m.edit_transform=tr(2,1,1)
raise 'edit context scale' unless ART81::Electrical::LED.scan(m)[:rows][0][:long]==1200.0
raise 'thickness filter' unless ART81::Electrical::LED.scan(m,10)[:rows].empty?
puts 'PASS selected groups, nested boards, physical instances, scale, ABF exclusion, thickness filter'

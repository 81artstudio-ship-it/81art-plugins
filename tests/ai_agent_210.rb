require 'json'
module Sketchup
  class Face
    def valid?; true; end
    def hidden?; false; end
  end
  class << self; attr_accessor :active_model; end
end
module ART81
  module Runtime
    def self.plugins; {'art81.tile'=>{version:'1.5.13'}}; end
    def self.integrated?(*);true;end
    def self.version_at_least?(*);true;end
  end
  module AiAssistant
    extend self
  end
  module Tile
    extend self
    attr_reader :received
    def selected_targets
      Sketchup.active_model.selection.map { |f| {face:f,anchor: :old} }
    end
    def clear_preview;end
    def create(data);@received=data;'created';end
    def state(*);end
  end
end
ai=ART81::AiAssistant
s=File.read(ARGV[0]);t=File.read(ARGV[1])
def slice(s,a,b);i=s.index(a);j=s.index(b,i);raise 'missing' unless i&&j;s[i...j];end
ai.module_eval(slice(s,'    def number(plan,','    def valid_plan(raw)'))
ai.module_eval(slice(s,'    def validate_agent_tile(raw)','    def agent_vector('))
ART81::Tile.module_eval(slice(t,'    def create_from_agent(raw)','    def preview(raw)'))
load ARGV[2]
def rejects
  begin
    yield
  rescue StandardError
    return true
  end
  raise 'expected rejection'
end
v=ai.validate_agent_tile({'length'=>600,'width'=>300,'gap'=>2,'pattern'=>'brick','reverse'=>false})
raise 'bad normalized payload' unless v['width']==300 && v['reverse']==false
rejects { ai.validate_agent_tile({'length'=>600,'width'=>0}) }
rejects { ai.validate_agent_tile({'length'=>600,'width'=>300,'path'=>'evil'}) }
rejects { ai.validate_agent_tile({'length'=>600,'width'=>300,'pattern'=>'eval'}) }
Model=Struct.new(:selection)
Sketchup.active_model=Model.new([Sketchup::Face.new])
tile=ART81::Tile
raise 'bad result' unless tile.create_from_agent(v)=='created'
raise 'not actual tile settings' unless tile.received['length']==600 && tile.received['width']==300 && tile.received['pattern']=='brick' && tile.received['size_mode']=='custom' && tile.received['thickness']==9
raise 'stale anchor' if tile.instance_variable_get(:@targets)[0].key?(:anchor)
rejects { tile.create_from_agent({'length'=>600,'width'=>300,'x'=>'bad'}) }
rejects { tile.create_from_agent({'length'=>600,'width'=>300,'gap'=>Float::NAN}) }
Sketchup.active_model=Model.new([Object.new])
rejects { tile.create_from_agent(v) }
Sketchup.active_model=Model.new([])
rejects { tile.create_from_agent(v) }
puts 'PASS: typed parameters, native settings, current face, no stale anchor, invalid target and options rejected'

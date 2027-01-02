require File.expand_path(ARGV.fetch(1))
source=File.read(ARGV.fetch(0))
module ART81
  module DrawerBox;end
end
start=source.index('    def self.lower_rail_features')
finish=source.index('    def self.lower_engine',start)
ART81::DrawerBox.module_eval(source[start...finish])
e=ART81::CabinetTemplates
def row(lo,hi)
  {'lo'=>lo,'hi'=>hi,'features'=>[[],[],[]]}
end
# Synthetic 1000x600x720 cabinet with central divider and 80mm upper rail.
rows=[row([0,0,0],[17,600,720]),row([983,0,0],[1000,600,720]),
 row([17,0,0],[983,600,17]),row([491.5,0,17],[508.5,600,703]),
 row([17,0,703],[983,80,720]),row([17,520,703],[983,600,720]),
 row([8,574,8],[992,583,712])]
cal=ART81::DrawerBox.lower_rail_features(rows)
raise 'edited source' unless rows[4]['features'][1].empty?
maps=e.template_maps(cal,[1000,600,720],[1500,650,800])
mapped=rows.map{|r|[e.template_map_point(r['lo'],maps),e.template_map_point(r['hi'],maps)]}
dims=mapped.map{|a,b|b.zip(a).map{|x,y|x-y}}
raise 'rail profile' unless (dims[4][1]-80).abs<0.01 && (dims[5][1]-80).abs<0.01
raise '17mm stock' unless [dims[0][0],dims[1][0],dims[2][2],dims[3][0],dims[4][2]].all?{|x|(x-17).abs<0.01}
raise '9mm back' unless (dims[6][1]-9).abs<0.01
raise 'center divider' unless ((mapped[3][0][0]+mapped[3][1][0])/2-750).abs<0.01
raise 'overall' unless (mapped[1][1][0]-1500).abs<0.01 && (mapped[1][1][1]-650).abs<0.01 && (mapped[1][1][2]-800).abs<0.01
begin
 e.template_maps(cal,[1000,600,720],[100,100,100])
 raise 'invalid accepted'
rescue RuntimeError => ex
 raise if ex.message=='invalid accepted'
end
raise 'menu missing' unless source.include?('UI::Command.new(LOWER_TITLE)') && source.include?('ART81::DrawerBox.run(@mode, face)')
raise 'undo missing' unless source.include?('model.abort_operation if started')
puts 'PASS: 17/9 mm stock, 80 mm rails, central divider, outer dimensions, impossible size rejected, menu dispatch'

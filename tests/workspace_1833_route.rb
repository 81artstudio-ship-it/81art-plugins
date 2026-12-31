require 'json'
require 'digest'
root=ARGV.fetch(0)
module Sketchup
 class << self; attr_accessor :version,:platform,:status_text; end
 self.version='23.1.340'; self.platform=:platform_win
end
module UI
 def self.start_timer(*,&b); (@callbacks||=[]) << b; end
 def self.flush; callbacks=@callbacks||[]; @callbacks=[]; callbacks.each(&:call); end
 def self.messagebox(*); end
end
module ART81
 module Runtime
   def self.maintenance?;false;end
   def self.restart_required?;false;end
 end
 module Preferences
   def self.write_list(_,k,v);Tools.preferences[k]=v;true;end
 end
 module Tools
   extend self
   PREF='test'
   def preferences; @preferences||={};end
   def list_preference(k,d);preferences.fetch(k,d);end
   def graphical_workspace_host?;[22,23].include?(Sketchup.version.to_i);end
   def show_workspace_graphical;@mode=:graphic;true;end
   def show_dock_ribbon;@mode=:old;true;end
   def shutdown_dock_ribbon;@mode=:native;end
   def workspace_write(k,v);preferences[k]=v;end
   def discover_tools;end
   def pin_stop;@pin_active=false;end
   def mode;@mode;end
 end
end
require File.join(root,'art81_tools/native_ribbon')
require File.join(root,'art81_tools/native_preview')
n=ART81::NativeRibbon;t=ART81::Tools
def check(ok,msg);raise msg unless ok;end
check(n.compatible_build?('5.15.5'),'2023 approved')
check(!n.compatible_build?('6.8.3')&&!n.compatible_build?('5.15.4'),'2023 mismatch')
Sketchup.version='22.0.316';check(!n.compatible_build?('5.15.5'),'2022 must not load Qt')
Sketchup.version='26.0';check(!n.compatible_build?('5.15.5')&&n.compatible_build?('6.8.3')&&n.compatible_build?('6.9.1'),'2026 preserved')
n::BUILDS.each{|v,(path,sha)|check(Digest::SHA256.file(path).hexdigest==sha,"DLL SHA #{v}")}
class << n
 attr_accessor :mock_version,:mock_ok,:attempts
 def host_qt_version;mock_version;end
 def start_preview;self.attempts=(attempts||0)+1;@attached=mock_ok;!!@attached;end
 def stop;@attached=false;end
 def last_error;'simulated attach failure';end
end
Sketchup.version='23.1.340';n.mock_version='5.15.5';n.mock_ok=true
check(t.open_ribbon_launcher&&t.mode==:native,'2023 launch native')
check(t.native_preview_enabled?&&t.preferences['native_preview_pending_23']==['yes'],'startup marker')
UI.flush;check(t.preferences['native_preview_pending_23']==[],'marker clear')
n.stop;check(t.restore_native_preview&&n.active?,'restore after accepted run');UI.flush;n.stop
n.mock_ok=false;check(!t.open_ribbon_launcher&&t.mode==:graphic,'failure fallback')
attempts=n.attempts;check(t.open_ribbon_launcher&&n.attempts==attempts,'no automatic retry after failure')
n.mock_ok=true;check(t.explicit_native_preview&&n.active?,'explicit retry');UI.flush;n.stop
t.preferences['native_preview_pending_23']=['yes'];check(!t.open_ribbon_launcher&&!n.active?&&t.mode==:graphic,'crash marker guard')
Sketchup.version='22.0.316';check(t.open_ribbon_launcher&&t.mode==:graphic,'2022 graphical')
puts 'PASS native route, version guards, DLL checksums, crash marker, fallback, explicit retry'

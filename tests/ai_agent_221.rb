module ART81
 module AiAssistant
  extend self
  attr_reader :events,:applied
  def send_ui(e,p);(@events||=[])<<[e,p];end
  def apply;@applied=(@applied||0)+1;end
 end
end
s=File.read(ARGV[0]);a=s.index('    def dispatch_validated_plan');b=s.index('    def release_job',a)
raise 'missing dispatcher' unless a&&b
x=ART81::AiAssistant;x.module_eval(s[a...b])
x.dispatch_validated_plan({'action'=>'answer'})
raise 'read-only action applied' unless x.applied.nil? && x.events.last[0]=='plan'
%w[rename move copy rotate_z create_box create_cabinet compose open_tool run_tool].each{|a|x.dispatch_validated_plan({'action'=>a})}
raise 'missing dispatch' unless x.applied==9
raise 'sent approval for mutation' unless x.events.count{|e|e[0]=='plan'}==1
puts 'PASS all supported actionable commands dispatched without approval; answer remains read-only'

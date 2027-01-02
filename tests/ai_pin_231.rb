require 'digest'
source=File.read(ARGV.fetch(0))
pin=source[/    PIN_DIGEST=.*?(?=    def ready)/m]
raise 'missing PIN gate' unless pin
pin=pin.sub(/PIN_DIGEST=['"][0-9a-f]{64}['"]/, "PIN_DIGEST='#{Digest::SHA256.hexdigest('81ART-AI-PIN-v1:314')}'")
m=Module.new
m.module_eval('extend self; def send_ui(event,data); @last=[event,data]; end; def ready; @ready=(@ready||0)+1; end')
m.module_eval(pin)
def check(value); raise 'assertion failed' unless value; end
check(!m.pin_unlocked?)
begin
  m.require_pin!
  raise 'guard failed'
rescue RuntimeError=>e
  check(e.message.include?('Mở khóa'))
end
5.times {m.pin_unlock('000');check(!m.pin_unlocked?)}
m.pin_unlock('314')
check(!m.pin_unlocked?)
m.instance_variable_set(:@pin_lock_until,0)
m.pin_unlock('314')
check(m.pin_unlocked?)
check(m.instance_variable_get(:@ready)==1)
m.require_pin!
m.instance_variable_set(:@pin_unlocked,false)
check(!m.pin_unlocked?)
puts 'PIN gate and cooldown pass'

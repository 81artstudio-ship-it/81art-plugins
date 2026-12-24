# encoding: UTF-8
# Development adapter — not loaded by the shipping 81ART Tools core.
# Caller must start on SketchUp main UI thread and use a build verified against the exact host ABI.
require 'json'
require 'digest'
module ART81
  module NativeRibbon
    extend self
    MAX_CATALOG=2*1024*1024
    MAX_EVENT=4096
    def start(binary, expected_sha256)
      raise 'Native Ribbon development adapter: Windows SketchUp 2026 only.' unless Sketchup.platform==:platform_win && Sketchup.version.to_i==26
      raise 'Already active.' if @timer
      raise 'A verified DLL checksum is required.' unless expected_sha256.to_s.match?(/\A[0-9a-f]{64}\z/) && File.file?(binary) && Digest::SHA256.file(binary).hexdigest==expected_sha256
      require 'fiddle'
      handle=Fiddle.dlopen(File.realpath(binary))
      @library=handle # Keep loaded for as long as the Qt objects or callbacks can exist.
      p=Fiddle::TYPE_VOIDP;i=Fiddle::TYPE_INT
      @attach=Fiddle::Function.new(handle['art81_ribbon_attach'],[],i)
      @catalog=Fiddle::Function.new(handle['art81_ribbon_set_catalog'],[p,i],i)
      @poll=Fiddle::Function.new(handle['art81_ribbon_poll'],[p,i],i)
      @detach=Fiddle::Function.new(handle['art81_ribbon_detach'],[],i)
      @status=Fiddle::Function.new(handle['art81_ribbon_status'],[p,i],i)
      raise "Native attach failed: #{status}" unless @attach.call==1
      @attached=true
      refresh
      @timer=UI.start_timer(0.15,true){tick}
      true
    rescue LoadError, StandardError=>error
      stop
      warn "81ART Native Ribbon: #{error.message}"
      false
    end
    def status
      return 'bridge unavailable' unless @status
      buf=Fiddle::Pointer.malloc(MAX_EVENT,Fiddle::RUBY_FREE)
      n=@status.call(buf,MAX_EVENT)
      n>0 ? buf[0,n].force_encoding('UTF-8').scrub : 'bridge status unavailable'
    end
    def refresh
      payload=JSON.generate(ART81::Tools.ribbon_payload)
      raise 'Native Ribbon catalog too large.' if payload.bytesize>MAX_CATALOG
      raise "Native catalog failed: #{status}" unless @catalog.call(payload,payload.bytesize)==1
    end
    def dispatch(event)
      return unless event.is_a?(Hash)
      kind=event['action']; id=event['id'].to_s
      case kind
      when 'invoke','favorite'
        # Existing catalog is authoritative. Existing invoke_ribbon validates Runtime and UI flags.
        unless id.match?(/\A(?:art81|builtin)\.[a-z0-9_.]+\z/) && ART81::Tools.ribbon_rows.any?{|r| r[:id]==id}
          return
        end
        kind=='invoke' ? ART81::Tools.invoke_ribbon(id) : ART81::Tools.toggle_ribbon_favorite(id)
      when 'tab'
        ART81::Tools.save_ribbon_tab(id)
      when 'manage'
        ART81::Tools.manage_tools
      when 'refresh'
        ART81::Tools.discover_tools
      else
        return
      end
      refresh
    end
    def tick
      return unless @attached
      buf=Fiddle::Pointer.malloc(MAX_EVENT,Fiddle::RUBY_FREE)
      20.times do
        n=@poll.call(buf,MAX_EVENT)
        break if n==0
        raise 'Native Ribbon event transport closed.' unless n.between?(1,MAX_EVENT-1)
        dispatch(JSON.parse(buf[0,n]))
      end
    rescue StandardError=>error
      warn "81ART Native Ribbon: #{error.message}"
      stop
    end
    def stop
      UI.stop_timer(@timer) if @timer
      @timer=nil
      @detach.call if @attached && @detach
      @attached=false
      # Never unload a Qt bridge while its QObject deletion or queued signals may still be pending.
      true
    rescue StandardError=>error
      @attached=false
      warn "81ART Native Ribbon stop: #{error.message}"
      false
    end
  end
end

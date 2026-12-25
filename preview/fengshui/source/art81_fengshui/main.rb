# encoding: UTF-8
require 'sketchup.rb'
require 'json'
runtime = Sketchup.find_support_file('art81_tools/runtime.rb', 'Plugins')
raise LoadError, 'Cần 81ART Tools 1.8.22.' unless runtime
require runtime
ART81::Runtime.require_core!('1.8.22')
module ART81
  module FengShui
    extend self
    VERSION = '0.1.0'.freeze
    ID = 'art81.fengshui'.freeze
    # A tool only picks locations; no geometry is created until Place.
    class PointPicker
      def initialize(owner, mode, model, center)
        @owner, @mode, @model, @center = owner, mode, model, center
        @input = Sketchup::InputPoint.new
        @first = nil
      end
      def activate
        Sketchup.status_text = @mode == 'house' ? '81ART: Bấm điểm trong nhà, rồi điểm phía trước mặt tiền.' : '81ART: Bấm điểm trên mặt bằng. Esc để hủy.'
      end
      def onMouseMove(flags,x,y,view)
        @input.pick(view,x,y)
        view.tooltip = @input.tooltip if @input.valid?
        view.invalidate
      end
      def draw(view)
        @input.draw(view) if @input.valid?
        a = @first || (@mode == 'north' || @mode == 'target' ? @center : nil)
        if a && @input.valid?
          view.drawing_color = 'orange'
          view.line_width = 2
          view.draw(GL_LINES,[a,@input.position])
        end
      end
      def onLButtonDown(flags,x,y,view)
        return unless Sketchup.active_model.equal?(@model) && @model.active_path.nil?
        @input.pick(view,x,y)
        return unless @input.valid?
        p = @input.position.clone
        if @mode == 'house' && !@first
          @first = p
          Sketchup.status_text = '81ART: Chọn điểm phía mặt tiền, theo hướng từ trong ra ngoài.'
          return
        end
        @owner.accept_point(self,@mode,p,@first)
      rescue StandardError => e
        UI.messagebox('81ART: '+e.message)
      end
      def onCancel(reason,view)
        @model.select_tool(nil) if reason == 0
      end
      def deactivate(view)
        @owner.picker_closed(self)
        view.invalidate
      end
    end
    def open
      if @dialog && @dialog.visible?
        @dialog.bring_to_front
        return
      end
      @model, @center, @picker = Sketchup.active_model, nil, nil
      dialog = UI::HtmlDialog.new(dialog_title: '81ART Phong Thủy · Bản thử nghiệm', preferences_key: '81art.fengshui.v1', scrollable: true, resizable: true, width: 840, height: 810, min_width: 520, min_height: 460, style: UI::HtmlDialog::STYLE_DIALOG)
      @dialog = dialog
      dialog.set_file(File.join(__dir__,'index.html'))
      dialog.add_action_callback('pick') { |_ctx,mode| with_feedback { pick(mode) } }
      dialog.add_action_callback('place') { |_ctx,payload| with_feedback { place(payload) } }
      dialog.add_action_callback('export') { |_ctx,svg| with_feedback { export_svg(svg) } }
      dialog.set_on_closed { stop_picker; @dialog = nil if @dialog.equal?(dialog) }
      dialog.show
    end
    def with_feedback
      ART81::Runtime.ensure_available!(ID)
      yield
    rescue StandardError => e
      UI.messagebox('81ART: '+e.message)
    end
    def current_model!
      m = Sketchup.active_model
      raise 'Model đã thay đổi. Đóng và mở lại Phong Thủy.' unless m.equal?(@model)
      raise 'Thoát chế độ chỉnh Group/Component trước khi thao tác.' unless m.active_path.nil?
      m
    end
    def pick(mode)
      raise 'Cách chọn không hợp lệ.' unless %w[center north house target].include?(mode)
      m = current_model!
      raise 'Chọn tâm nhà trước.' if %w[north target].include?(mode) && !@center
      stop_picker
      @picker = PointPicker.new(self,mode,m,@center)
      m.select_tool(@picker)
    end
    def picker_closed(tool)
      @picker = nil if @picker.equal?(tool)
    end
    def stop_picker
      if @picker && @model && Sketchup.active_model.equal?(@model)
        @model.select_tool(nil)
      end
      @picker = nil
    end
    def accept_point(tool,mode,p,first)
      return unless @picker.equal?(tool)
      m = current_model!
      case mode
      when 'center'
        @center = p
        payload = {mode: mode, point: [p.x.to_f,p.y.to_f,p.z.to_f]}
      else
        base = mode == 'house' ? first : @center
        dx,dy = p.x-base.x,p.y-base.y
        raise 'Hai điểm phải khác nhau theo mặt bằng.' if Math.hypot(dx,dy)<0.001
        payload = {mode: mode, dx: dx.to_f, dy: dy.to_f}
      end
      m.select_tool(nil)
      @dialog.execute_script("window.receivePick(#{JSON.generate(payload)})") if @dialog && @dialog.visible?
    end
    def number(data,key,min,max)
      v = Float(data.fetch(key))
      raise "#{key}: ngoài khoảng cho phép." unless v.finite? && v.between?(min,max)
      v
    end
    def place(payload)
      m = current_model!
      raise 'Chọn tâm nhà trước.' unless @center
      raise 'Dữ liệu không hợp lệ.' unless payload.is_a?(String) && payload.bytesize < 10000
      d = JSON.parse(payload)
      radius = number(d,'diameter',200,500000)/2.0/25.4
      north = number(d,'north',0,360)
      house = number(d,'house',0,360)
      sectors = d.fetch('sectors')
      allowed = ['Sinh Khí','Thiên Y','Phúc Đức','Phục Vị','Họa Hại','Ngũ Quỷ','Lục Sát','Tuyệt Mệnh']
      raise 'Dữ liệu cung không hợp lệ.' unless sectors.is_a?(Array) && sectors.sort == allowed.sort
      # World XY, 2 mm above chosen plane to avoid z-fighting with floors.
      c = Geom::Point3d.new(@center.x,@center.y,@center.z+2.0/25.4)
      point = lambda do |bearing,r|
        a = (bearing+north)*Math::PI/180.0
        Geom::Point3d.new(r*Math.sin(a),r*Math.cos(a),0)
      end
      started = m.start_operation('81ART • Đặt la bàn Bát Trạch',true)
      raise 'Không bắt đầu được thao tác.' unless started
      begin
        g = m.entities.add_group
        g.name = '81ART • La bàn Bát Trạch (tham khảo)'
        g.transformation = Geom::Transformation.translation(c.to_a)
        e = g.entities
        [1.0,0.81,0.43].each do |factor|
          pts = (0...144).map { |i| point.call(i*2.5,radius*factor) }
          e.add_edges(pts+[pts.first])
        end
        24.times { |i| e.add_line(point.call(i*15-7.5,radius*0.81),point.call(i*15-7.5,radius)) }
        dirs = ['Bắc','Đông Bắc','Đông','Đông Nam','Nam','Tây Nam','Tây','Tây Bắc']
        mountains = ['Tý','Quý','Sửu','Cấn','Dần','Giáp','Mão','Ất','Thìn','Tốn','Tỵ','Bính','Ngọ','Đinh','Mùi','Khôn','Thân','Canh','Dậu','Tân','Tuất','Càn','Hợi','Nhâm']
        8.times do |i|
          e.add_line(point.call(i*45-22.5,0),point.call(i*45-22.5,radius*0.81))
          e.add_text("#{dirs[i]} · #{sectors[i]}",point.call(i*45,radius*0.57))
        end
        24.times { |i| e.add_text(mountains[i],point.call(i*15,radius*0.91)) }
        e.add_line(point.call(house,0),point.call(house,radius*1.09))
        e.add_text('Hướng nhà '+format('%.1f°',house),point.call(house,radius*1.09))
        g.set_attribute(ID,'north',north)
        g.set_attribute(ID,'house',house)
        g.set_attribute(ID,'data',JSON.generate(d))
        m.commit_operation
      rescue StandardError
        m.abort_operation
        raise
      end
      m.active_view.invalidate
    end
    def export_svg(svg)
      raise 'Dữ liệu xuất không hợp lệ.' unless svg.is_a?(String) && svg.bytesize < 100000 && svg.start_with?('<svg ')
      path = UI.savepanel('Lưu la bàn Bát Trạch',nil,'81ART_Bat_Trach.svg')
      return unless path
      path += '.svg' unless File.extname(path).downcase == '.svg'
      File.binwrite(path,svg)
      UI.messagebox('Đã lưu đồ hình SVG.')
    end
    def shutdown
      stop_picker
      @dialog.close if @dialog
      @dialog = nil
    end
    ART81::Runtime.integrate(self,ID,version:VERSION,entries:[:open,:pick,:accept_point,:export_svg],mutations:[:place],shutdown:[:shutdown])
    unless file_loaded?(__FILE__)
      command = UI::Command.new('81ART Phong Thủy') { ART81::FengShui.open }
      command.instance_variable_set(:@art81_tool_id,ID)
      command.tooltip = '81ART Phong Thủy • Bát Trạch và 24 sơn (bản thử)'
      command.small_icon = command.large_icon = File.join(__dir__,'compass.svg')
      UI.menu('Extensions').add_item(command)
      UI.start_timer(0.5,false) do
        if defined?(ART81::Tools) && ART81::Tools.respond_to?(:register_tool)
          ART81::Tools.register_tool(ID,command)
          ART81::Tools.register_update_target('art81_fengshui.rb',['art81_fengshui/main.rb']) if ART81::Tools.respond_to?(:register_update_target)
        end
      end
      file_loaded(__FILE__)
    end
  end
end

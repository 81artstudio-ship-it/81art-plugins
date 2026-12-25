# encoding: UTF-8
require 'sketchup.rb'
require 'extensions.rb'
runtime = Sketchup.find_support_file('art81_tools/runtime.rb', 'Plugins')
raise LoadError, 'Cần 81ART Tools 1.8.22 và mở lại SketchUp.' unless runtime
require runtime
ART81::Runtime.require_core!('1.8.22')
module ART81
  module FengShui
    unless file_loaded?(__FILE__)
      extension = SketchupExtension.new('81ART Phong Thủy', 'art81_fengshui/main')
      extension.creator = '81ART Studio'
      extension.version = '0.1.0'
      extension.description = 'Bản thử nghiệm: tra cứu Bát Trạch, 24 sơn và đặt la bàn vào mặt bằng.'
      Sketchup.register_extension(extension, true)
      file_loaded(__FILE__)
    end
  end
end

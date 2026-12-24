# encoding: UTF-8
require_relative '../ruby/native_ribbon'
module ART81
 module Tools
  extend self
  def ribbon_rows;[{id:'builtin.library'}];end
  def invoke_ribbon(id);($events||=[])<<['invoke',id];end
  def toggle_ribbon_favorite(id);($events||=[])<<['favorite',id];end
  def save_ribbon_tab(id);($events||=[])<<['tab',id];end
  def manage_tools;($events||=[])<<['manage'];end
  def discover_tools;($events||=[])<<['refresh'];end
 end
 module NativeRibbon
  def refresh;($events||=[])<<['catalog'];end
 end
end
$events=[];r=ART81::NativeRibbon
r.dispatch({'action'=>'invoke','id'=>'builtin.library'});r.dispatch({'action'=>'favorite','id'=>'builtin.library'});r.dispatch({'action'=>'invoke','id'=>'builtin.invalid'});r.dispatch({'action'=>'invoke','id'=>'eval(1)'});r.dispatch({'action'=>'eval','id'=>'builtin.library'});r.dispatch({'action'=>'manage'});r.dispatch({'action'=>'tab','id'=>'library'});r.dispatch({'action'=>'refresh'})
raise $events.inspect unless $events==[['invoke','builtin.library'],['catalog'],['favorite','builtin.library'],['catalog'],['manage'],['catalog'],['tab','library'],['catalog'],['refresh'],['catalog']]
'PASS: Ruby adapter compiles, whitelisted catalog IDs/actions dispatch, rejects unknown command/invalid id and refreshes.'
puts 'PASS'

# Ruby's dig on the cases in ruby-dig-comparison.md, one line per case: the
# result, or the exception's class and message. Section numbers follow that
# file's table. Runs on Ruby 2.6 and later; Data's cases need Ruby 3.2.
#
#   ruby docs/ruby-dig-cases.rb
#   docker run --rm -i ruby:latest ruby - < docs/ruby-dig-cases.rb

require 'ostruct'

def show(label)
  r = yield
  puts "#{label.ljust(52)} => #{r.inspect}"
rescue Exception => e
  puts "#{label.ljust(52)} !! #{e.class}: #{e.message}"
end

S = Struct.new(:a, :b)
class WithDig;  def dig(*a); [:dug, a]; end; end
class Ghost
  def method_missing(n, *a); n == :dig ? [:mm, a] : super; end
  def respond_to_missing?(n, p = false); n == :dig || super; end
end
class GhostNoRespond
  def method_missing(n, *a); n == :dig ? [:mm, a] : super; end
end

puts RUBY_DESCRIPTION
# 1 Stopping
show('{a: nil}.dig(:a, :b)')          { {a: nil}.dig(:a, :b) }
show('{a: false}.dig(:a, :b)')        { {a: false}.dig(:a, :b) }
show('{a: 0}.dig(:a, :b)')            { {a: 0}.dig(:a, :b) }
show('{a: ""}.dig(:a, :b)')           { {a: ""}.dig(:a, :b) }
show('{a: false}.dig(:a)')            { {a: false}.dig(:a) }
show('{}.dig(:x, :y)  (missing key)') { {}.dig(:x, :y) }
# 2 Can't dig
show('{a: 1}.dig(:a, :b)')            { {a: 1}.dig(:a, :b) }
show('{a: "s"}.dig(:a, 0)')           { {a: "s"}.dig(:a, 0) }
show('{a: Object.new}.dig(:a, :b)')   { {a: Object.new}.dig(:a, :b) }
show('{a: :sym}.dig(:a, :b)')         { {a: :sym}.dig(:a, :b) }
# 3 Default
show('Hash.new(:d).dig(:x)')          { Hash.new(:d).dig(:x) }
show('Hash.new({y: 1}).dig(:x, :y)')  { Hash.new({y: 1}).dig(:x, :y) }
show('Hash.new{|h,k| k}.dig(:x)')     { Hash.new { |h, k| k }.dig(:x) }
show('{a: Hash.new(5)}.dig(:a, :zz)') { {a: Hash.new(5)}.dig(:a, :zz) }
show('{"1"=>:s}.dig(1)  (no key coercion)') { {"1" => :s}.dig(1) }
# 4 Methods / protocol
show('{a: WithDig.new}.dig(:a, :b, :c)') { {a: WithDig.new}.dig(:a, :b, :c) }
show('{a: Ghost.new}.dig(:a, :b)  (respond_to_missing?)') { {a: Ghost.new}.dig(:a, :b) }
show('{a: GhostNoRespond.new}.dig(:a, :b)') { {a: GhostNoRespond.new}.dig(:a, :b) }
show('{a: "str"}.dig(:a, :length)  (no method call)') { {a: "str"}.dig(:a, :length) }
show('{a: [1,2]}.dig(:a, :first)')    { {a: [1, 2]}.dig(:a, :first) }
show('[[1]].dig(0, :first)')          { [[1]].dig(0, :first) }
# 5 Arrays
show('[1,2,3].dig(-1)')               { [1, 2, 3].dig(-1) }
show('[1,2,3].dig(-4)')               { [1, 2, 3].dig(-4) }
show('[1,2,3].dig(5)')                { [1, 2, 3].dig(5) }
show('[1,2,3].dig("1")')              { [1, 2, 3].dig("1") }
show('[1,2,3].dig(1.9)')              { [1, 2, 3].dig(1.9) }
show('[1,2,3].dig(-1.5)')             { [1, 2, 3].dig(-1.5) }
show('[1,2,3].dig(:a)')               { [1, 2, 3].dig(:a) }
show('[1,2,3].dig(nil)')              { [1, 2, 3].dig(nil) }
show('[1,2,3].dig(1..2)')             { [1, 2, 3].dig(1..2) }
show('[1,2,3].dig(2**70)')            { [1, 2, 3].dig(2**70) }
show('[[1]].dig(0, "0")  (part-way)') { [[1]].dig(0, "0") }
show('[nil].dig(0, "x")  (bad step after stop)') { [nil].dig(0, "x") }
show('{a: nil}.dig(:a, Object.new)')  { {a: nil}.dig(:a, Object.new) }
# 6 Struct
s = S.new(S.new({k: 1}, nil), :two)
show('S.dig(:a, :a, :k)')             { s.dig(:a, :a, :k) }
show('S.dig("b")')                    { s.dig("b") }
show('S.dig(1)')                      { s.dig(1) }
show('S.dig(-1)')                     { s.dig(-1) }
show('S.dig(9)')                      { s.dig(9) }
show('S.dig(:nope)')                  { s.dig(:nope) }
show('S.dig("nope")')                 { s.dig("nope") }
show('S.dig(1.5)')                    { s.dig(1.5) }
show('S.dig(:a, :b, :x)  (nil member)') { s.dig(:a, :b, :x) }
show('s[:nope]  (contrast)')          { s[:nope] }
if defined?(Data) && Data.respond_to?(:define)
  D = Data.define(:x)
  show('Data#dig exists?')            { D.new(x: 1).respond_to?(:dig) }
  show('{a: D.new(x: 1)}.dig(:a, :x)') { {a: D.new(x: 1)}.dig(:a, :x) }
end
if defined?(OpenStruct)
  o = OpenStruct.new(a: {b: 1})
  show('OpenStruct.dig(:a, :b)')      { o.dig(:a, :b) }
  show('OpenStruct.dig("a", :b)')     { o.dig("a", :b) }
  show('OpenStruct.dig(1)')           { o.dig(1) }
  show('OpenStruct.dig(:nope, :b)')   { o.dig(:nope, :b) }
end
# 7 Arity
show('{a: 1}.dig()')                  { {a: 1}.dig() }
show('[].dig()')                      { [].dig() }
show('S.new.dig()')                   { S.new.dig() }
show('{a: 1}.dig(*[])')               { {a: 1}.dig(*[]) }
# 8 Return value
show('{a: [false]}.dig(:a, 0)')       { {a: [false]}.dig(:a, 0) }
show('{a: [nil]}.dig(:a, 0)')         { {a: [nil]}.dig(:a, 0) }
# 9 Other
show('frozen {a: {b: 1}}.dig(:a, :b)') { {a: {b: 1}.freeze}.freeze.dig(:a, :b) }
show('nil.dig(:a)')                   { nil.dig(:a) }
show('Kernel#dig?')                   { Object.new.respond_to?(:dig) }
class SubH < Hash; def dig(*a); [:subdig, a]; end; end
show('{a: SubH.new}.dig(:a, :b)  (overridden dig)') { {a: SubH.new}.dig(:a, :b) }
class SubH2 < Hash; def [](k); :custom_brackets; end; end
show('{a: SubH2.new}.dig(:a, :b)  (overridden [])') { {a: SubH2.new}.dig(:a, :b) }
show('SubH2.new.dig(:b)  (receiver overridden [])') { SubH2.new.dig(:b) }
show('{a: {b: 1}}.dig(:a, b: 2)  (kwargs)') { {a: {b: 1}}.dig(:a, b: 2) }
show('{{b: 2}=>1}.dig({b: 2})  (hash as key)') { { {b: 2} => 1 }.dig({b: 2}) }
show('JSON-like {"a"=>{"b"=>1}}.dig(:a)') { {"a" => {"b" => 1}}.dig(:a) }

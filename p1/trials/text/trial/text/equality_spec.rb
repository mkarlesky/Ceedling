# Step 5. bundle exec rspec trial/text/equality_spec.rb
# `wrong` is the right file by another spelling, as a fault in intake would give it. Each example in
# the first group passes, so the matcher it uses can't see that fault.
require 'spec_helper'
require 'ceedling/paths/path_list'

# Every spelling of each value, and never `==` on the value itself
RSpec::Matchers.define :be_spelled do |*expected|
  spell = ->(ref) { expected.first.is_a?( Hash ) ? expected.first.keys.to_h { |name| [name, ref.public_send( name )] } : ref.to_s }
  match { |actual| @actual = (actual.respond_to?( :each ) ? actual.to_a : [actual]).map( &spell ); @actual == expected }
  failure_message { "expected the spellings #{expected.inspect}\n                 got #{@actual.inspect}" }
end

describe 'a spelling under ==' do
  before { WorkingDir.remember( '/ws/app' ) }
  after  { WorkingDir.forget; PathRef.reset }

  let(:right) { PathRef.of( 'src/a.c' ) }
  let(:wrong) { PathRef.of( './src/../src//a.c' ) }

  context 'goes unseen by' do
    it('eq')                   { expect( wrong ).to eq( right ) }
    it('eql')                  { expect( wrong ).to eql( right ) }
    it('an Array')             { expect( [wrong] ).to eq( [right] ) }
    it('contain_exactly')      { expect( [wrong] ).to contain_exactly( right ) }
    it('match_array')          { expect( [wrong] ).to match_array( [right] ) }
    it('include')              { expect( [wrong] ).to include( right ) }
    it('a Hash key')           { expect( { wrong => 1 } ).to eq( { right => 1 } ) }
    it('a Struct')             { expect( Struct.new( :f ).new( wrong ).to_a ).to eq( [right] ) }
    it('have_attributes')      { expect( Struct.new( :f ).new( wrong ) ).to have_attributes( f: right ) }
    it('uniq')                 { expect( [wrong, right].uniq.size ).to eq( 1 ) }
    it('PathList and Array')   { expect( PathList.new( ['./src//a.c'] ) ).to eq( ['src/a.c'] ) }
    it('a mock argument') do
      tool = double( 'tool' )
      expect( tool ).to receive( :run ).with( right )
      tool.run( wrong )
    end
  end

  context 'is seen by' do
    it('the written text')     { expect( wrong.written ).to_not eq( right.written ) }
    it('to_a of a PathList')   { expect( PathList.new( ['./src//a.c'] ).to_a ).to_not eq( ['src/a.c'] ) }
    it('be_spelled')           { expect( PathList.new( ['./src//a.c'] ) ).to_not be_spelled( 'src/a.c' ) }
    it('be_spelled by name')   { expect( wrong ).to_not be_spelled( { written: 'src/a.c', relative: 'src/a.c' } ) }
    it('be_spelled, the right one') { expect( right ).to be_spelled( { written: 'src/a.c', absolute: '/ws/app/src/a.c', relative: 'src/a.c', key: '/ws/app/src/a.c' } ) }
  end
end

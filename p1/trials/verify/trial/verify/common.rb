# The reviewer's harness, and a task that is a shell command: ['sh', 'cat build/…']
require_relative '../review/harness'
H = Harness
module Harness
  class << self
    alias plain_run run
    def run(ced, dir, args, env)
      return plain_run( ced, dir, args, env ) unless args.first == 'sh'

      out, status = Open3.capture2e( 'sh', '-c', args[1], chdir: dir )
      return out.lines.map { |l| "SEEN #{l}" }.join, status.exitstatus
    end
  end
end
AB   = H.mod( 'a' ).merge( H.mod( 'b' ) ).freeze
MAIN = { 'src/main.c' => "int main(void){return 0;}\n" }.freeze
REL  = { project: { release_build: true } }.freeze
def cfg(*more) = more.reduce( {} ) { |a, b| H.merge( a, b ) }
SHOW = /SEEN|EXCEPTION|ERROR|WARNING|PASSED:|FAILED:|TESTED:|error:|undefined|multiple|Running |Found no|cannot|can't|Compiling|Linking|Exception|Could not/

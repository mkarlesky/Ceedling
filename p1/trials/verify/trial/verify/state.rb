# Runs one project directory and gives what a build did: exit codes, tool command lines, messages, results and files
require_relative 'common'
module State
  # The time, the place and the order of threads are no difference
  def self.clean(text, ced, dir)
    text.gsub( /\e\[[\d;]*m/, '' ).gsub( %r{(?:\.\./)+#{Regexp.escape( ced.sub( %r{\A/tmp/}, '' ) )}}, '<ced>' ).gsub( ced, '<ced>' ).gsub( dir, '<project>' ).gsub( /\d+(\.\d+)? (milliseconds|seconds|ms|minutes)/, 'N' ).gsub( /\d{4}-\d\d-\d\d[T ]?[\d:. +Z-]*/, 'DATE' ).gsub( /0x\h+/, 'ADDR' ).gsub( %r{/d\d{8}-\d+-\w+/}, '/TMPDIR/' )
  end

  # A directory named twice by -I is searched once, at its first place. The plan names that
  def self.once(line)
    seen = {}
    return line.gsub( /-I"([^"]*)" / ) { |flag| seen[$1] ? '' : (seen[$1] = true; flag) }
  end

  def self.run(ced, dir, args, env = {})
    out, code = H.plain_run( ced, dir, args + ['--verbosity=5'], env )
    lines     = clean( out, ced, dir ).lines.map( &:strip )
    tree      = Dir.glob( 'build/**/*', base: dir ).select { |f| File.file?( File.join( dir, f ) ) }.reject { |f| f =~ %r{/cache/|/logs?/|preprocess/|/vendor/|\.log\z} }.sort
    results   = Dir.glob( 'build/**/*.{pass,fail,pass.yml,fail.yml}', base: dir ).sort.to_h { |f| [f, File.read( File.join( dir, f ) )[/^.*(?:total|counts).*?(?=:time|\z)/m].to_s.gsub( /\d+\.\d+/, 'N' )[0, 200]] }
    return { code: code, commands: lines.grep( /\A`/ ).map { |l| once( l ) }.sort, ran: lines.grep( /\ARunning / ).sort.uniq, messages: lines.grep( /EXCEPTION|ERROR|WARNING|SEEN|FAIL|error:|Found no/ ), tree: tree, results: results, out: lines }
  end

  def self.diff(a, b, keys = %i[code commands ran messages tree results])
    return keys.reject { |k| a[k] == b[k] }.to_h { |k| a[k].is_a?( Integer ) ? [k, [a[k], b[k]]] : [k, { gone: (a[k].to_a - b[k].to_a).first( 6 ), new: (b[k].to_a - a[k].to_a).first( 6 ) }] }
  end
end

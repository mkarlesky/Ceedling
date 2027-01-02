What `LinkedFiles#headers` was replaced with for the second run of `01_walk_matrix.rb`, in a copy of the prototype:

```ruby
def headers(file)
  content = @file_wrapper.read_binary( file )
  texts   = []
  QuotedIncludes.respell( content ) { |path| texts << [path, nil]; path }   # gives each #include, #import, #embed and __has_include path
  texts << [nil, '(a macro or include_next)'] if QuotedIncludes.unquoted?( content )
  return texts
end
```

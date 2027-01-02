| Operation | PathList today | PathList that fills | proxy for a PathList | Array today | Array that fills | proxy for an Array |
| --- | --- | --- | --- | --- | --- | --- |
| each | ["src/a.c", "src/b.c"] | same | same | ["src/a.c", "src/b.c"] | same | same |
| map | ["SRC/A.C", "SRC/B.C"] | same | same | ["SRC/A.C", "SRC/B.C"] | same | same |
| list + [c] | ["src/a.c", "src/b.c", "c"] | same | same | ["src/a.c", "src/b.c", "c"] | same | same |
| [c] + list | ["c", "src/a.c", "src/b.c"] | same | same | ["c", "src/a.c", "src/b.c"] | **["c"]** | same |
| list - [a] | ["src/b.c"] | same | same | ["src/b.c"] | same | same |
| [a, c] - list | ["c"] | same | same | ["c"] | **["src/a.c", "c"]** | same |
| list == plain | true | same | same | true | same | same |
| plain == list | true | same | **NoMethodError: protected method `places' called for an instance of PathList** | true | **false** | same |
| Array == list | true | same | same | true | **false** | same |
| PathList.new( list ) | ["src/a.c", "src/b.c"] | same | **NoMethodError: protected method `places' called for an instance of PathList** | ["src/a.c", "src/b.c"] | same | same |
| PathList + list | ["c", "src/a.c", "src/b.c"] | same | **NoMethodError: protected method `places' called for an instance of PathList** | ["c", "src/a.c", "src/b.c"] | same | same |
| is_a?( PathList ) | true | same | same | false | same | same |
| PathList === list | true | same | **false** | false | same | same |
| is_a?( Array ) | false | same | same | true | same | same |
| Array === list (case) | false | same | same | true | same | **false** |
| respond_to?( :to_ary ) | true | same | same | true | same | same |
| splat | ["src/a.c", "src/b.c"] | same | same | ["src/a.c", "src/b.c"] | **[]** | same |
| splat as arguments | ["src/a.c", "src/b.c"] | same | same | ["src/a.c", "src/b.c"] | **[]** | same |
| first, second = list | ["src/a.c", "src/b.c"] | same | same | ["src/a.c", "src/b.c"] | **[nil, nil]** | same |
| Array( list ) | ["src/a.c", "src/b.c"] | same | same | ["src/a.c", "src/b.c"] | same | same |
| [list].flatten | ["src/a.c", "src/b.c"] | same | same | ["src/a.c", "src/b.c"] | **[]** | same |
| [].concat( list ) | ["src/a.c", "src/b.c"] | same | same | ["src/a.c", "src/b.c"] | **[]** | same |
| [c].zip( list ) | [["c", "src/a.c"]] | same | same | [["c", "src/a.c"]] | **[["c", nil]]** | same |
| [c].product( list ) | [["c", "src/a.c"], ["c", "src/b.c"]] | same | same | [["c", "src/a.c"], ["c", "src/b.c"]] | **[]** | same |
| [c] | list | ["c", "src/a.c", "src/b.c"] | same | same | ["c", "src/a.c", "src/b.c"] | **["c"]** | same |
| join | "src/a.c,src/b.c" | same | same | "src/a.c,src/b.c" | same | same |
| [list].join | "src/a.c,src/b.c" | same | same | "src/a.c,src/b.c" | **""** | same |
| to_s | "src/a.c src/b.c" | same | same | "[\"src/a.c\", \"src/b.c\"]" | same | same |
| interpolation | "src/a.c src/b.c" | same | same | "[\"src/a.c\", \"src/b.c\"]" | same | same |
| inspect | "#<PathList [\"src/a.c\", \"src/b.c\"]>" | same | same | "[\"src/a.c\", \"src/b.c\"]" | same | same |
| ext | ["src/a.o", "src/b.o"] | same | same | NoMethodError: undefined method `ext' for an instance of Array | **NoMethodError: undefined method `ext' for an instance of FillingArray** | same |
| to_yaml | "--- !ruby/object:PathList\nplaces:\n  \"$P/src/a.c\": src/a.c\n  \"$P/src/b.c\": src/b.c\npaths:\n- src/a.c\n- src/b.c\n" | same | same | "---\n- src/a.c\n- src/b.c\n" | **"--- !ruby/array:FillingArray\ninternal:\n- src/a.c\n- src/b.c\nivars:\n  :@source: !ruby/object:Source\n    make: !ruby/object:Proc {}\n    delay: 0\n    fills: 1\n    lock: !ruby/object:Monitor {}\n    list:\n    - src/a.c\n    - src/b.c\n  :@filled: true\n"** | same |
| { x: list }.to_yaml | "---\n:x: !ruby/object:PathList\n  places:\n    \"$P/src/a.c\": src/a.c\n    \"$P/src/b.c\": src/b.c\n  paths:\n  - src/a.c\n  - src/b.c\n" | same | same | "---\n:x:\n- src/a.c\n- src/b.c\n" | **"---\n:x: !ruby/array:FillingArray\n  internal:\n  - src/a.c\n  - src/b.c\n  ivars:\n    :@source: !ruby/object:Source\n      make: !ruby/object:Proc {}\n      delay: 0\n      fills: 1\n      lock: !ruby/object:Monitor {}\n      list:\n      - src/a.c\n      - src/b.c\n    :@filled: true\n"** | same |
| Marshal round trip | ["src/a.c", "src/b.c"] | same | **TypeError: no _dump_data is defined for class Proc** | ["src/a.c", "src/b.c"] | **TypeError: no _dump_data is defined for class Proc** | **TypeError: no _dump_data is defined for class Proc** |
| dup, then << | ["src/a.c", "src/b.c", "c"] | same | same | ["src/a.c", "src/b.c", "c"] | same | same |
| clone is frozen | true | same | same | true | **false** | same |
| hash key, both ways | [1, 1] | same | **NoMethodError: protected method `places' called for an instance of PathList** | [1, 1] | same | **[nil, 1]** |
| frozen? | true | same | same | true | **false** | same |
| << after the point | FrozenError: can't modify frozen PathList | **FrozenError: refused** | **FrozenError: refused** | FrozenError: can't modify frozen Array: ["src/a.c", "src/b.c"] | **["src/a.c", "src/b.c", "c"]** | **FrozenError: refused** |
| class | "PathList" | **"LazyCollection::List"** | same | "Array" | **"FillingArray"** | same |
| sort.first | "src/a.c" | same | same | "src/a.c" | same | same |
| CollectionIndexes.of | ["src/a.c", "src/b.c"] | same | same | ["src/a.c", "src/b.c"] | same | same |
| JSON / to_a.length | 2 | same | same | 2 | same | same |
| File.exist?( *list ) | false | same | same | false | same | same |
| two threads, one fill | [2], 1 fill | same | same | [2], 1 fill | **[2, 0], 1 fill** | same |

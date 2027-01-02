#!/bin/bash
# inline.sh   Two inline YAML mixins whose texts differ in letter case alone. The later one is meant to win.
. $(dirname $0)/lib.sh
cd $W; base q; tst q '#include "a.h"' 'a()'; cd q
A=$'=:cmock:\n  :mock_prefix: M_\n  :includes: ["a/b.h"]'; B=${A/M_/m_}
t() { l=$1 tree=$2; echo "$l: $(cee $tree dumpconfig --stdout --no-app --mixin "$A" --mixin "$B" 2>&1 | grep -oE '^  :mock_prefix: .*')"; }
t "before" $BEFORE
PATHREF_FOLD=all t "after, folding disk, inline kept apart" $AFTER
PATHREF_INLINE=path PATHREF_FOLD=all t "after, folding disk, inline keyed as a path" $AFTER

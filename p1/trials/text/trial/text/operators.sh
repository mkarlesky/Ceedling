#!/bin/bash
# operators.sh   The operator check: each text as a :paths ↳ :source and :include directory, and as the project root
. $(dirname $0)/lib.sh
entry() { n=$1 t=$2; d=op$n; base $W/$d "'$t'" "src,'$t'"; mkdir -p "$W/$d/$t"; echo '#define who() "found"' > "$W/$d/$t/who.h"; echo 'int extra(void){return 1;}' > "$W/$d/$t/who.c"; tst $W/$d '#include "who.h"' 'who()'; LINES_OF=2 CUT=260 both $d test:all | sed "s/^/$(printf '%s' "$t" | sed 's/[&/\]/\\&/g') | /"; }
root() { n=$1 t=$2; mkdir -p "$W/r$n"; base "$W/r$n/p"; tst "$W/r$n/p" '#include "a.h"' 'a()'; for v in before after; do tr=$BEFORE; [ $v = after ] && tr=$AFTER; mkdir -p "$W/r$n/$v$t"; cp -a "$W/r$n/p/." "$W/r$n/$v$t"; cd "$W/r$n/$v$t"; out=$(cee $tr test:all 2>&1); echo "root $t | $v | $? | $(echo "$out" | grep -oE 'INFO: [a-z]+' | head -1) | $(echo "$out" | grep -E 'holds|ERROR|EXCEPTION' | head -2 | sed "s#$W/##g" | tr '\n' ' ' | cut -c1-230)"; done; }
export -f entry root
{ i=0; for t in 'a$HOME' 'a$b' 'a$' 'a$1' 'a$(b)' 'a`b' 'a`b`c' 'a"b' 'a%b%' 'a%2Fb' "o'neil" 'my dir' 'a\b' 'a!b' 'a&b' 'a;b'; do i=$((i+1)); printf 'entry %s %q\n' $i "$t"; done; i=0; for t in 'a$b' 'a\b' 'a"b' 'a$'; do i=$((i+1)); printf 'root %s %q\n' $i "$t"; done; } | tr '\n' '\0' | xargs -0 -P ${JOBS:-3} -I{} bash -c '{}' | sort

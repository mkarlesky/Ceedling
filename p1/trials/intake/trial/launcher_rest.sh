#!/bin/bash
# launcher_rest.sh <base tree> <prototype tree> <work dir>   Step 10, the rest: WHICH_CEEDLING, `:which_ceedling` and the mixin load paths.
B=$1; N=$2; W=$3; mkdir -p $W; export LC_ALL=C.UTF-8
one() { B=$1; N=$2; W=$3; kind=$4; p=$5; r="| \`$kind\` | \`$p\` "; for v in b n; do T=$B; [ $v = n ] && T=$N; d=$(mktemp -d $W/XXXXXX); mkdir -p $d/{home,cfg,vendor,real/sub,real/vendor,mixins,'~root'}; cd $d
 ln -s $T vendor/ceedling; ln -s $T home/ceedling; ln -s $T '~root/ceedling'; ln -s $T real/vendor/ceedling; ln -s $T real/vendor/only; ln -s vendor vlnk; ln -s real/sub lnk; ln -s mixins mlnk; mkdir -p real/mixins
 for m in mixins:IN home:HOME '~root':TILDE real/mixins:REAL; do printf ":defines:\n  :test: [MIX_${m#*:}]\n" > "${m%:*}/extra.yml"; done
 w=''; e=A=1; l=''; case $kind in WHICH_CEEDLING) e="WHICH_CEEDLING=$p";; :which_ceedling) w="  :which_ceedling: '$p'";; *) l=":mixins:
  :enabled: [extra]
  :load_paths: [$p]";; esac
 printf '%s\n' ":project:" "  :build_root: build" "$w" "$l" > project.yml
 if [ -z "$l" ]; then o=$(env HOME=$d/home BUNDLE_GEMFILE=$T/Gemfile "$e" timeout 60 ruby -rbundler/setup $T/bin/ceedling version 2>&1); x=$(echo "$o" | grep -E "ERROR|EXCEPTION|Launcher|App|=>" | head -4 | sed "s#$d/##g; s#$T#<tree>#g" | tr '\n' ';' | cut -c1-200)
 else o=$(env HOME=$d/home BUNDLE_GEMFILE=$T/Gemfile timeout 60 ruby -rbundler/setup $T/bin/ceedling dumpconfig out.yml 2>&1); x=$(grep -ohE "MIX_[A-Z]+" out.yml 2>/dev/null | sort | uniq -c | awk '{print $2" x"$1}' | tr '\n' ' '); [ -z "$x" ] && x=$(echo "$o" | grep -E "ERROR|EXCEPTION" | head -2 | sed "s#$d/##g" | tr '\n' ' ' | cut -c1-160); fi
 r="$r| $x "; done; echo "$r|"; }
export -f one
{ for k in WHICH_CEEDLING :which_ceedling; do for p in vendor/ceedling lnk/../vendor/only ./vendor/ceedling vendor/ceedling/ vlnk/ceedling '~/ceedling' '~root/ceedling' '~nosuch/ceedling' 'lnk/../vendor/ceedling' 'vendor\ceedling'; do printf '%s\0%s\0' "$k" "$p"; done; done
 for p in "mixins" "./mixins/" "mlnk" "mixins, mlnk" "'~/'" "'~root'" "'lnk/../mixins'" "'.\\mixins'"; do printf '%s\0%s\0' ":load_paths" "$p"; done; } | xargs -0 -P3 -n2 bash -c 'one '"$B $N $W"' "$0" "$1"' | sort

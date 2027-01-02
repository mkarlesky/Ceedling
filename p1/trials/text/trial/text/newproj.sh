#!/bin/bash
# newproj.sh   `~user` and `~` as the DEST of `new` and `example`, PATH of `upgrade` and FILE of `migrate`
. $(dirname $0)/lib.sh
home=$(eval echo "~root")
for v in before after; do t=$BEFORE; [ $v = after ] && t=$AFTER; mkdir -p $W/n.$v; cd $W/n.$v
 say() { echo "$1 | $v | exit $2 | home: $(ls -d $home/p1trial_* 2>/dev/null | xargs -r -n1 basename | tr '\n' ' ')| here: $(ls -d '~'*/* 2>/dev/null | tr '\n' ' ')| $(grep -E 'ERROR|EXCEPTION|already|created at' $W/n.log | head -2 | sed "s#$W/##g" | tr '\n' ' ' | cut -c1-170)"; }
 gone() { rm -rf $home/p1trial_new; }
 cee $t new '~root/p1trial_new' > $W/n.log 2>&1; say 'new ~root/x' $?
 [ -d $home/p1trial_new ] && echo '# mine' > $home/p1trial_new/project.yml
 cee $t new '~root/p1trial_new' > $W/n.log 2>&1; say 'new ~root/x again' $?; [ -d $home/p1trial_new ] && echo "   its project.yml still mine: $(grep -c '# mine' $home/p1trial_new/project.yml)"; gone
 cee $t new '~nobodyhere/p1trial_new' > $W/n.log 2>&1; say 'new ~nobodyhere/x' $?
 cee $t new '~/p1trial_new' > $W/n.log 2>&1; say 'new ~/x' $?; gone
 cee $t example temp_sensor '~root/p1trial_new' > $W/n.log 2>&1; say 'example ~root/x' $?; gone
done

#!/bin/bash
# launcher.sh [case...]   Step 3. Each option in each spelling. HOME and the home of one real user
# (root) stand in for `~` and `~user`, since no other account may be made here.
. $(dirname $0)/lib.sh
told() { tst $1 '#define STR(x) #x
#define XSTR(x) STR(x)
#ifndef PICK
#define PICK none
#endif' 'XSTR(PICK)'; }
mix() { mkdir -p $(dirname $1); printf ':cmock:\n  :mock_prefix: pick_%s\n' $2 > $1; }   # a scalar, so the last one merged wins
list() { mkdir -p $(dirname $1); printf ':flags:\n  :test:\n    :compile:\n      - -DN_%s\n' $2 > $1; }
# run <label> <dir> <args...>   One line for each version; `dump` prints the merged flags
run() { local l=$1 d=$2; shift 2; for v in before after; do t=$BEFORE; [ $v = after ] && t=$AFTER
  rm -rf $W/$d.$v; cp -a $W/$d $W/$d.$v; cd $W/$d.$v; args=("${@//@W/$W/$d.$v}")
  out=$(cee $t "${args[@]}" 2>&1 < /dev/null); e=$?; echo "$out" > $W/$l.$v.log
  echo "$l | $v | exit $e | $(echo "$out" | grep -ohE 'INFO: [A-Za-z_]+' | sort -u | tr '\n' ' ')$(echo "$out" | grep -oE -- '-DN_[a-z]+|pick_[a-z]+' | tr '\n' ' ')| $(echo "$out" | grep -hE 'ERROR|EXCEPTION|WARNING' | head -1 | sed "s#$W/##g" | cut -c1-190) $(echo "$out" | grep -hE "${SHOW:-^$}" | head -3 | sed "s#$W/##g" | tr '\n' ' ')"; done; }
p() { base $1; told $1; }
one() { k=$1; cd $W; d=$k; p $d; case $k in
 # --- --project and CEEDLING_PROJECT_FILE
 project*) cp $d/project.yml $d/alt.yml; printf ':defines:\n  :test:\n    - PICK=alt\n' >> $d/alt.yml; mkdir -p $d/sub "$d/~root"; cp $d/alt.yml $d/sub/alt.yml; sed 's/PICK=alt/PICK=literal/' $d/alt.yml > "$d/~root/literal.yml"
   ln -s sub $d/dl; ln -s alt.yml $d/fl.yml; cp $d/alt.yml ~root/p1trial_alt.yml
   case $k in
    project_tilde) run $k $d test:all '--project=~/p1trial_alt.yml';;  project_user) run $k $d test:all '--project=~root/p1trial_alt.yml';;
    project_userlit) run $k $d test:all '--project=~root/literal.yml';;  project_nouser) mkdir $d/~nobodyhere; cp $d/alt.yml $d/~nobodyhere/; run $k $d test:all '--project=~nobodyhere/alt.yml';;
    project_dot) run $k $d test:all --project=./alt.yml;; project_slash) run $k $d test:all --project=alt.yml/;; project_dirlink) run $k $d test:all --project=dl/alt.yml;;
    project_filelink) run $k $d test:all --project=fl.yml;; project_back) run $k $d test:all '--project=sub\alt.yml';;
    project_env_user) export CEEDLING_PROJECT_FILE='~root/p1trial_alt.yml'; run $k $d test:all;; esac;;
 # --- --mixin: two spellings of one file, and where the repeat lands
 mixin_*) list $d/m/a.yml a; list $d/m/b.yml b; mix $d/m/x.yml x; mix $d/m/y.yml y; ln -s m $d/dl; ln -s a.yml $d/m/fl.yml; ln -s x.yml $d/m/fx.yml; list ~root/p1trial_mix.yml home
   D="dumpconfig --stdout"; case $k in
    mixin_tilde) run $k $d test:all '--mixin=~/p1trial_mix.yml' -v obnoxious;;
    mixin_user) run $k $d dumpconfig out.yml --mixin='~root/p1trial_mix.yml';;
    mixin_dot2) SHOW=' - .-DN|-DN' run $k $d dumpconfig --stdout --mixin=m/a.yml --mixin=./m/a.yml;;
    mixin_dir2) run $k $d dumpconfig --stdout --mixin=m/a.yml --mixin=dl/a.yml;;
    mixin_file2) run $k $d dumpconfig --stdout --mixin=m/a.yml --mixin=m/fl.yml;;
    mixin_file2real) export PATHREF_MIXIN=real; run $k $d dumpconfig --stdout --mixin=m/a.yml --mixin=m/fl.yml;;
    mixin_order_same) run $k $d dumpconfig --stdout --mixin=m/x.yml --mixin=m/y.yml --mixin=m/x.yml;;
    mixin_order_dot) run $k $d dumpconfig --stdout --mixin=m/x.yml --mixin=m/y.yml --mixin=./m/x.yml;;
    mixin_order_dir) run $k $d dumpconfig --stdout --mixin=m/x.yml --mixin=m/y.yml --mixin=dl/x.yml;;
    mixin_order_filereal) export PATHREF_MIXIN=real; run $k $d dumpconfig --stdout --mixin=m/x.yml --mixin=m/y.yml --mixin=m/fx.yml;;
    mixin_slash) run $k $d dumpconfig --stdout --mixin=m/a.yml/;;
    mixin_env_link) export CEEDLING_MIXIN_1=m/x.yml CEEDLING_MIXIN_2=m/y.yml CEEDLING_MIXIN_3=dl/x.yml; run $k $d dumpconfig --stdout;;
    mixin_env_nouser) export CEEDLING_MIXIN_1='~nobodyhere/x.yml'; run $k $d dumpconfig --stdout;;
    mixin_cfg_link) printf ':mixins:\n  :enabled: [m/x.yml]\n' >> $d/project.yml; run $k $d dumpconfig --stdout --mixin=m/y.yml --mixin=dl/x.yml;;
    mixin_cfg_over) printf ':mixins:\n  :enabled: [dl/x.yml, m/y.yml]\n' >> $d/project.yml; run $k $d dumpconfig --stdout --mixin=m/x.yml;;
    mixin_inline) run $k $d dumpconfig --stdout '--mixin==:flags: {":test": {":compile": ["-DN_a/./x"]}}' '--mixin==:flags: {":test": {":compile": ["-DN_a/x"]}}';;
    mixin_lp_nouser) printf ':mixins:\n  :load_paths: ["~nobodyhere/mix"]\n  :enabled: [x]\n' >> $d/project.yml; mkdir -p "$d/~nobodyhere/mix"; cp $d/m/x.yml "$d/~nobodyhere/mix/"; run $k $d dumpconfig --stdout;;
    mixin_lp_link) printf ':mixins:\n  :load_paths: [m, dl, m/]\n  :enabled: [x]\n' >> $d/project.yml; run $k $d dumpconfig --stdout;;
   esac;;
 # --- --logfile, :which_ceedling, dumpconfig's file
 log_*) ln -s sub $d/dl; mkdir $d/sub; case $k in
    log_tilde) run $k $d test:all '--logfile=~/p1trial.log';; log_user) run $k $d test:all '--logfile=~root/p1trial_user.log';; log_nouser) run $k $d test:all '--logfile=~nobodyhere/x.log';;
    log_dirlink) run $k $d test:all --logfile=dl/x.log;; log_slash) run $k $d test:all --logfile=sub/x.log/;; esac
    for v in before after; do echo "  $k $v made: $(cd $W/$d.$v; find . -name '*.log' -not -path './build/*' | tr '\n' ' '; ls -d '~'* 2>/dev/null) $(ls ~/p1trial*.log 2>/dev/null)"; rm -f ~/p1trial.log ~/p1trial_user.log; done;;
 which_*) for v in before after; do t=$BEFORE; [ $v = after ] && t=$AFTER; ln -sfn $t $W/inst.$v; done; export SHOW='Launching|handing|Handing|running, launched'
    case $k in which_link) ln -s ../inst $d/unused;
      for v in before after; do t=$BEFORE; [ $v = after ] && t=$AFTER; cp -a $d $d.$v; cd $W/$d.$v; export WHICH_CEEDLING=$W/inst.$v; out=$(cee $t version 2>&1); echo "$k | $v | exit $? | $(echo "$out" | grep -iE 'hand|launch|error|exception' | head -2 | sed "s#$W/##g" | tr '\n' ' ')"; cd $W; done;;
     which_user) for v in before after; do t=$BEFORE; [ $v = after ] && t=$AFTER; ln -sfn $t ~root/p1trial_inst; cp -a $d $d.$v; cd $W/$d.$v; out=$(WHICH_CEEDLING='~root/p1trial_inst' cee $t version 2>&1); echo "$k | $v | exit $? | $(echo "$out" | grep -iE 'hand|launch|error|exception' | head -2)"; out=$(WHICH_CEEDLING='~/p1trial_inst' cee $t version 2>&1); echo "which_tilde | $v | exit $? | $(echo "$out" | grep -iE 'hand|launch|error|exception' | head -2)"; rm -f ~root/p1trial_inst; cd $W; done;; esac;;
 dump_*) ln -s sub $d/dl; mkdir $d/sub; case $k in dump_user) run $k $d dumpconfig '~nobodyhere.yml';; dump_link) run $k $d dumpconfig dl/o.yml;; esac; for v in before after; do echo "  $k $v made: $(cd $W/$d.$v; ls -d '~'* sub/* 2>/dev/null | tr '\n' ' ')"; done;;
 esac; }
export -f one told mix list run p
all=$(grep -oE '^ +(project|mixin|log|which|dump)_[a-z0-9_]+\)|[; ](project|mixin|log|which|dump)_[a-z0-9_]+\)' $0 | tr -d ' ;)' | sort -u)
printf '%s\n' ${@:-$all} | xargs -P ${JOBS:-3} -I{} bash -c 'one {} 2>&1' | sort
rm -f ~root/p1trial_alt.yml ~root/p1trial_mix.yml

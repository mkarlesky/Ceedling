#!/bin/bash
# launcher.sh <base tree> <prototype tree> <work dir>   Step 10: each launcher option by each spelling, on both versions.
B=$1; N=$2; W=$3; rm -rf $W; mkdir -p $W; export LC_ALL=C.UTF-8
make() { d=$1; mkdir -p $d/{test,src,real/sub,cfg,mix,home,'~root','~nosuch'}; cd $d; ln -s real/sub lnk; ln -s cfg cfglnk; 
printf '#include "unity.h"\nvoid setUp(void){} void tearDown(void){}\nvoid test_it(void){TEST_PASS();}\n' > test/test_it.c
for w in plain:cfg real:real text:. tilde:home user:'~root' nosuch:'~nosuch'; do printf ":project:\n  :build_root: build_${w%%:*}\n:paths:\n  :test: ['test']\n  :source: ['src']\n  :include: ['src']\n" > "${w#*:}/p.yml"; done
for w in A:mix B:home C:'~root' D:'~nosuch' E:real F:.; do printf ":defines:\n  :test: [MIX_${w%%:*}]\n" > "${w#*:}/m.yml"; done
ln -s mix/m.yml mlink.yml; ln -s mix mixlnk; }
make $W/b; make $W/n
ask() { # ask <label> <grep> <env> args...
 l=$1; g=$2; e=$3; shift 3; r="| $l "
 for v in b n; do T=$B; [ $v = n ] && T=$N; cd $W/$v
 o=$(env HOME=$W/$v/home BUNDLE_GEMFILE=$T/Gemfile $e timeout 60 ruby -rbundler/setup $T/bin/ceedling "$@" 2>&1); x=$(echo "$o" | grep -oE "$g" | sed "s#$W/$v/##; s#$W/$v##" | head -2 | tr '\n' ' ')
 [ -z "$x" ] && x=$(echo "$o" | grep -E "EXCEPTION|ERROR" | head -1 | sed "s#$W/$v/##g" | cut -c1-110); r="$r| ${x:-nothing} "; done; echo "$r|"; }
mixes() { # how often each mixin's define reaches the merged configuration
 l=$1; e=$2; shift 2; r="| $l "; for v in b n; do T=$B; [ $v = n ] && T=$N; cd $W/$v; f=$W/$v.$RANDOM.yml
 o=$(env HOME=$W/$v/home BUNDLE_GEMFILE=$T/Gemfile $e timeout 60 ruby -rbundler/setup $T/bin/ceedling dumpconfig $f --project=cfg/p.yml "$@" 2>&1)
 x=$(sed -n '/^:defines/,/^:[a-c,e-z]/p' $f 2>/dev/null | grep -oE "MIX_[A-F]" | sort | uniq -c | awk '{print $2" x"$1}' | tr '\n' ' '); [ -z "$x" ] && x=$(echo "$o" | grep -E "EXCEPTION|ERROR" | head -1 | sed "s#$W/$v/##g" | cut -c1-110); r="$r| ${x:-nothing} "; done; echo "$r|"; }
echo "| Option | Before | After |"; echo "| --- | --- | --- |"
U='Using: .*'
for p in cfg/p.yml ./cfg/p.yml cfg//p.yml cfg/p.yml/ cfglnk/p.yml '~/p.yml' '~root/p.yml' '~nosuch/p.yml' 'lnk/../p.yml' 'cfg\p.yml'; do
 ask "\`--project=$p\`" "$U" A=1 version --project="$p" & ask "\`--project=$p\` run" "$U" A=1 files:test --project="$p" & ask "\`CEEDLING_PROJECT_FILE=$p\`" "$U" "CEEDLING_PROJECT_FILE=$p" files:test & wait; done | grep -v '| nothing | nothing'
for m in '~/m.yml' '~root/m.yml' '~nosuch/m.yml' 'lnk/../m.yml'; do mixes "\`--mixin=$m\`" A=1 --mixin="$m"; done
mixes '`--mixin=mix/m.yml --mixin=./mix/m.yml`' A=1 --mixin=mix/m.yml --mixin=./mix/m.yml &
mixes '`--mixin=mix/m.yml --mixin=mixlnk/m.yml` (linked directory)' A=1 --mixin=mix/m.yml --mixin=mixlnk/m.yml & wait
mixes '`--mixin=mix/m.yml --mixin=mlink.yml` (linked file)' A=1 --mixin=mix/m.yml --mixin=mlink.yml &
mixes '`--mixin=mix/m.yml`, `CEEDLING_MIXIN_1=mixlnk/m.yml`' CEEDLING_MIXIN_1=mixlnk/m.yml --mixin=mix/m.yml & wait
for p in log/a.log '~/a.log' '~root/a.log' '~nosuch/a.log' 'lnk/../a.log' log/a.log/; do for v in b n; do T=$B; [ $v = n ] && T=$N; cd $W/$v; rm -f $(find . -name a.log); env HOME=$W/$v/home BUNDLE_GEMFILE=$T/Gemfile ruby -rbundler/setup $T/bin/ceedling files:test --project=cfg/p.yml --logfile="$p" > o.txt 2>&1; eval "$v=\$(find . -name a.log | tr '\n' ' '; find /root -maxdepth 1 -name a.log -newer $W/b/o.txt; grep -E 'EXCEPTION|ERROR' o.txt | cut -c1-90)"; done; echo "| \`--logfile=$p\` | ${b:-nothing} | ${n:-nothing} |"; done

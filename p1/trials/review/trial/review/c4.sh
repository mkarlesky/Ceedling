#!/bin/bash
# `~name` in the launcher, before P1. A throwaway account holds the files: CED=<checkout> bash c4.sh <account>
CED=${CED:-$BASE}; WHO=$1; H=$(eval echo "~$WHO"); D=$(mktemp -d); cd "$D"
printf -- '---\n:extension:\n  :executable: .bob\n' > "$H/m.yml"
printf -- ":project:\n  :build_root: build\n:paths:\n  :test: [test/**]\n  :source: [src/**]\n" > project.yml; mkdir -p src test
run() { echo "== ceedling $*"; ruby "$CED/bin/ceedling" "$@" 2>&1 | sed "s#$H#<home>#g; s#$D#<cwd>#g" | grep -iE 'error|exception|cannot|created|exist|--force' ; }
run dumpconfig "--mixin=~$WHO/m.yml" out.yml extension
run new "~$WHO/x"; echo "# mine" > "$H/x/project.yml"
run new "~$WHO/x"; echo "first line of project.yml now: $(head -1 "$H/x/project.yml")"
rm -rf "$D" "$H/m.yml" "$H/x"

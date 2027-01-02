# Source this. OLD and NEW are checkouts of the two trees, WORK an empty directory for projects.
#   project <name>         makes a project skeleton and changes into it
#   go <label> <command…>  runs the current project on both trees, twice each, from clean copies
: "${OLD:?}" "${NEW:?}" "${WORK:?}"
export BUNDLE_GEMFILE="$OLD/Gemfile" LANG=C.UTF-8 NO_COLOR=1
project() {
  rm -rf "$WORK/$1"; mkdir -p "$WORK/$1"/{src,test,inc}; cd "$WORK/$1" || exit 1; P=$1
  cat > project.yml <<'Y'
:project:
  :build_root: build
  :use_mocks: TRUE
  :use_test_preprocessor: :none
  :release_build: TRUE
  :which_ceedling: gem
:cmock:
  :mock_prefix: mock_
:paths:
  :test: ['test/**']
  :source: ['src/**']
  :include: ['inc/**', 'src/**']
:plugins:
  :enabled: [report_tests_pretty_stdout]
Y
}
show='TESTED:|PASSED:|FAILED:|ERROR|WARNING|EXCEPTION|duplicate|undefined|multiple|Compiling|leaves out|lack code|same file|symbolic|Found no|NOTICE|more than one|:FAIL|Expected|Nothing|finds a diff'
go() {
  local label=$1; shift
  for tree in OLD NEW; do
    ( rm -rf "$WORK/run-$P-$tree"; cp -a "$WORK/$P" "$WORK/run-$P-$tree"; cd "$WORK/run-$P-$tree" || exit 1
      for n in 1 2; do timeout 180 bundle exec ruby "${!tree}/bin/ceedling" "$@" > out.$n 2>&1; echo "exit $?" > exit.$n; done ) &
  done
  wait
  for tree in OLD NEW; do for n in 1 2; do
    echo "== $label | $tree run $n | $* | $(cat "$WORK/run-$P-$tree/exit.$n")"
    [ -n "$QUIET2" ] && [ $n = 2 ] || grep -E "${SHOW:-$show}" "$WORK/run-$P-$tree/out.$n" | cut -c1-${WIDTH:-230} | head -${LINES_MAX:-14}
  done; done
}

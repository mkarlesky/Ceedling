#!/bin/sh
# Stands in for gcc in a trial build. Logs each command to $LOOKUP_COMMANDS, and compiles
# Unity and CMock once for all the projects, since no project changes them.
printf '%s\n' "$*" >> "$LOOKUP_COMMANDS"
src= out= dep= prev=
for arg; do
  case "$prev" in -c) src=$arg ;; -o) out=$arg ;; -MF) dep=$arg ;; esac
  prev=$arg
done
case "$src" in
  */unity.c|*/cmock.c)
    kept="$LOOKUP_CACHE/${src##*/}"
    if [ -f "$kept.d" ]; then cp "$kept.o" "$out" && cp "$kept.d" "$dep"; exit 0; fi
    "$LOOKUP_GCC" "$@" || exit $?
    cp "$out" "$kept.$$.o" && mv "$kept.$$.o" "$kept.o" && cp "$dep" "$kept.$$.d" && mv "$kept.$$.d" "$kept.d"
    exit 0 ;;
esac
exec "$LOOKUP_GCC" "$@"

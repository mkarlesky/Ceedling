#!/bin/bash
# Mixins that are links, on one checkout: CED=<checkout> bash c3.sh
CED=${CED:-$BASE}; D=$(mktemp -d); cd "$D"; mkdir -p src test mix shared/cfg vendor
printf -- '---\n:extension:\n  :executable: .dev\n' > mix/dev.yml
printf -- '---\n:extension:\n  :executable: .strict\n' > mix/strict.yml
ln -s dev.yml mix/site.yml
printf -- '---\n:extension:\n  :executable: .vendor\n' > vendor/p.yml
printf -- '---\n:extension:\n  :executable: .shared\n' > shared/p.yml
ln -s ../shared/cfg vendor/cfg
show() { echo "== $1"; shift; rm -f out.yml; ruby "$CED/bin/ceedling" dumpconfig "$@" out.yml extension executable 2>&1 | grep -iE 'merg|error|exception|cannot'; cat out.yml 2>/dev/null | grep -v '^---$'; }
for third in mix/site.yml ./mix/dev.yml; do
  printf -- ":project:\n  :build_root: build\n:paths:\n  :test: [test/**]\n  :source: [src/**]\n:mixins:\n  :enabled: [mix/dev.yml, mix/strict.yml, $third]\n" > project.yml
  show "project file: dev, strict, $third"
done
printf -- ":project:\n  :build_root: build\n:paths:\n  :test: [test/**]\n  :source: [src/**]\n" > project.yml
CEEDLING_MIXIN_1=mix/dev.yml CEEDLING_MIXIN_2=mix/strict.yml CEEDLING_MIXIN_3=mix/site.yml show "environment: dev, strict, the link to dev"
CEEDLING_MIXIN_1=mix/dev.yml CEEDLING_MIXIN_2=mix/strict.yml CEEDLING_MIXIN_3=./mix/dev.yml show "environment: dev, strict, ./mix/dev.yml"
show "--mixin: dev, strict, the link to dev" --mixin=mix/dev.yml --mixin=mix/strict.yml --mixin=mix/site.yml
show "--mixin: dev, strict, ./mix/dev.yml" --mixin=mix/dev.yml --mixin=mix/strict.yml --mixin=./mix/dev.yml
show "--mixin: dev, strict, mix/dev.yml" --mixin=mix/dev.yml --mixin=mix/strict.yml --mixin=mix/dev.yml
show "--mixin=vendor/cfg/../p.yml, where vendor/cfg links to shared/cfg" --mixin=vendor/cfg/../p.yml
cp project.yml vendor/q.yml; (cat project.yml; cat shared/p.yml | tail -n +2) > shared/q.yml; (cat project.yml; cat vendor/p.yml | tail -n +2) > vendor/q.yml
show "--project=vendor/cfg/../q.yml" --project=vendor/cfg/../q.yml
echo "cat vendor/cfg/../q.yml: $(tail -1 vendor/cfg/../q.yml)"
rm -rf "$D"

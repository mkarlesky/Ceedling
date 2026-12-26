# Trial projects for Partials

Small whole projects that show what a change to Ceedling's Partials does to a real build. This branch is `master` plus this directory. None of it is merged.

| Path | Holds |
| --- | --- |
| `projects/` | 235 projects. `note:` says what each one tries |
| `run.rb` | Builds each project, in every order or variant, on two checkouts |
| `compare.rb` | Says which projects stop, which compile or read another file, and which are fixed |
| `prototype/partials-final.patch` | A throwaway prototype, `lib/` only. It applies to b424726d, one merge before today's master |
| `messages4.rb` | Guidance texts, rendered by the formatter. `ruby trial/messages4.rb <checkout>` |

```
mkdir -p ~/shims/gcc13 ~/shims/gcc14 ~/shims/clang
ln -s "$(command -v gcc)" ~/shims/gcc13/gcc; ln -s "$(command -v gcc-14)" ~/shims/gcc14/gcc; ln -s "$(command -v clang)" ~/shims/clang/gcc
export TRIAL_SHIMS=~/shims RUBYOPT=-EUTF-8 BUNDLE_GEMFILE=<checkout>/Gemfile
bundle exec ruby trial/run.rb -c master=<master checkout> -c branch=<your checkout> -j <processors> -o /tmp/out trial/projects/*.yml > /tmp/out.txt 2>&1
ruby trial/compare.rb /tmp/out/results.json
```

Two projects stop by the plan's own design, `t_link_by_name` and `w_link_option` (`as_is`), which are the same case.

# AGENTS.md

Data::Dig: `dig` and `dig_m` walk a chain of methods, hash keys and array
indexes, stopping at the first `undef`. Released on CPAN as `Data-Dig`; the
repository is `tmhall/perl-Data-Dig`. The code is `lib/Data/Dig.pm`;
`lib/Data/Dig/FromRuby.pod` says where `dig` differs from Ruby's and why.

## Tests and lint

```
prove -lr t
prove -lr xt
tools/tidy-check
tools/critic-check
```

CI runs all four, and also checks that the branch and each commit name an
issue (`issue-<n>-<name>`, `Issue #<n> ...`), and that no such issue has
shipped in an earlier release: more work on one that has goes in a new issue.
`xt` needs Test::CodeAudit and CPAN::Changes. The lint versions are pinned:
install them with
`cpanm Perl::Tidy@$(tools/tidy-check --version) $(tools/critic-check --pins)`.
CI tests every stable Perl from 5.8 to the latest on each push. `xt` runs on
the latest only, with `AUTHOR_TESTING=1`, which makes a missing module fail
rather than skip. A test run that passes but writes to stderr fails CI. CI
also runs `make distcheck` and `make disttest`.

## Pitfalls

- **Perl 5.8.1 and up.** No `//`, `say` or `use parent`; `@ISA` is set in a
  `BEGIN` block. `local $@` and a `die` can lose the error before 5.14, so a
  step's error is rethrown only after the block that localizes `$@` ends.
  `Makefile.PL` gives MakeMaker before 6.68 meta-spec 1.4, since meta-spec 2
  drops every prerequisite from its MYMETA; keep it.
- **`dig` and `dig_m` `goto &_dig_generic`**, so the last step runs in the
  caller's context. Keep it a `goto`.
- **Data::Dig::XS**, in `tmhall/perl-Data-Dig-XS`, replaces `dig` and `dig_m`
  when it is installed, and hands the steps it doesn't take to `_dig_generic`. A
  change to `_dig_generic`'s parameters or their meaning needs a new
  `_HANDOVER_VERSION`, in both. Tests use `Local::StandInXS` in its place.
- **Perl's own error messages vary by version.** Tests take the expected
  message from the running Perl, by doing the same thing in an `eval`, rather
  than spelling it out (#53).
- **Shared cases live in `t/30-walk.pl`.** `t/30-walk-dig.t` and
  `t/30-walk-dig_m.t` exec it with the function's name, so both meet every
  case. `Local::TestData` in `t/lib` builds the test data and writes it as
  Perl, so test names show what goes in.
- **`xt/self-audit.t`** requires `use strict`, `use warnings` and a
  `tests => N` plan (no `done_testing`) in every test file, fails a test that
  calls a `Data::Dig::_` sub, and keeps `t/lib` helpers under `Local::`.
- **`Changes`**: each pull request adds lines under the one `Not Released`
  entry, whose version is `$VERSION`, under a category heading. The first
  pull request after a release bumps `$VERSION` and opens that entry.
  `xt/changes.t` checks the version and the headings.
- **`MANIFEST` is kept by hand.** A new file goes in `MANIFEST` or
  `MANIFEST.SKIP`, or the `distcheck` step fails.
- **`docs/`** doesn't ship. Its `README.md` introduces each file, so a new file
  gets a line there. `use-cases.md` says what `dig` and `dig_m` are for.
  `edge-cases.md` lists each unusual case, why it does what it does, and the
  test that covers it: a change to one, or a test for one, updates its row.
  Cases in both are numbered for good, so never renumber one. The rest is the
  research on Ruby's `dig` (#4); `ruby-dig-cases.pl` runs its cases against
  `lib/` in this checkout.
- **`README.md`** repeats the POD's description and SYNOPSIS by hand; change
  them together.

## Settled decisions

Don't propose changing these.

- Only `undef` stops the walk, at the start too; a step on a `0` or `''` throws
  (#10).
- No step is taken on a string, other than a class name that `dig_m` starts
  from, and a method step never names a package, as in `Other::name`: the steps
  or the data could then choose the code that runs (#166).
- No step checks `can` first, so `AUTOLOAD` methods work (#1).
- A value's own `dig` is not called to finish the walk, as Ruby's is (#40).
- A CODE reference is not a step; it croaks before the walk starts (#9).
- Nothing is exported by default. Exporter::Tiny does the importing, so a
  caller can rename `dig`; a misspelled tag dies (#38).
- `dig` and `dig_m` leave the caller's `$@` as it was (#17).

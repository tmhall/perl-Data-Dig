# AGENTS.md

Data::Dig: `dig` and `dig_m` walk a chain of methods, hash keys and array
indexes, stopping at the first `undef`. Released on CPAN as `Data-Dig`, so far
as the trial 0.025_01; the repository is `tmhall/perl-Data-Dig`, private until
the first stable release (#59). The code is `lib/Data/Dig.pm`;
`lib/Data/Dig/FromRuby.pod` says where `dig` differs from Ruby's and why.

## Tests and lint

```
prove -l t
prove -l xt
tools/tidy-check
tools/critic-check
```

CI runs all four, and also checks that the branch and each commit name an
issue (`issue-<n>-<name>`, `Issue #<n> ...`). `xt` needs Test::CodeAudit and
CPAN::Changes. The lint versions are pinned: install them with
`cpanm Perl::Tidy@$(tools/tidy-check --version) $(tools/critic-check --pins)`.
CI tests Perl 5.8 and the latest on each push, and every release in between
once the merge-when-green label is on. `xt` runs on the latest only, with
`AUTHOR_TESTING=1`, which makes a missing module fail rather than skip. A test
run that passes but writes to stderr fails CI. CI also runs `make distcheck`
and `make disttest`.

## Pitfalls

- **Perl 5.8.1 and up.** No `//`, `say` or `use parent`; `@ISA` is set in a
  `BEGIN` block. `local $@` and a `die` can lose the error before 5.14, so a
  step's error is rethrown only after the block that localizes `$@` ends.
  `Makefile.PL` keeps META at meta-spec 1.4 for old MakeMaker; keep it.
- **`dig` and `dig_m` `goto &_dig_generic`**, so the last step runs in the
  caller's context. Keep it a `goto`.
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
- **`Changes`**: since the trial, each pull request adds lines under the one
  `Not Released` entry, whose version is `$VERSION`, under a category heading.
  `xt/changes.t` checks both.
- **`MANIFEST` is kept by hand.** A new file goes in `MANIFEST` or
  `MANIFEST.SKIP`, or the `distcheck` step fails.
- **`docs/`** is the research on Ruby's `dig` (#4) and doesn't ship.
  `docs/ruby-dig-cases.pl` runs the cases against `lib/` in this checkout.
- **`README.md`** repeats the POD's description and SYNOPSIS by hand; change
  them together.

## Settled decisions

Don't propose changing these.

- Only `undef` stops the walk, at the start too; a `0` or `''` is walked and
  throws, as the plain chain would (#10).
- No step checks `can` first, so `AUTOLOAD` methods work (#1).
- A value's own `dig` is not called to finish the walk, as Ruby's is (#40).
- A CODE reference is not a step; it croaks before the walk starts (#9).
- Nothing is exported by default. Exporter::Tiny does the importing, so a
  caller can rename `dig`; a misspelled tag dies (#38).
- `dig` and `dig_m` leave the caller's `$@` as it was (#17).

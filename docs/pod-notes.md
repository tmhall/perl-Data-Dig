# Notes on the POD

What proves each claim in the POD of `lib/Data/Dig.pm`, and the wording that was chosen on purpose, so that a review doesn't repeat a check or undo a choice. This is for people working on Data::Dig, and is kept out of the CPAN distribution. The `Data::Dig::Alternatives` and `Data::Dig::FromRuby` pages aren't covered.

## Claims

In the order of the POD's sections. A section that isn't here claims nothing.

- **Proof** is a test file, with the subtest where that helps, or a check done by hand. `t/30-walk.pl` runs for both `dig` and `dig_m`.
- **Checked against** and **Recheck when** are for checks done by hand. A test needs neither, since it fails when its claim stops being true. CI runs `t/` on every Perl with the pure-Perl version, and `xt/` on the latest.
- **By hand** means that the claim or example was run with `PERL_DATA_DIG_BACKEND` set to `PP`, and to `XS` where the XS version is named.

| Section | Claim | Proof | Checked against | Recheck when |
|---|---|---|---|---|
| SYNOPSIS | `dig` takes each kind of step as the plain Perl beside it does, and `dig_m` only methods and indexes | `t/20-dig.t`, `t/10-dig_m.t` | | |
| SYNOPSIS | The first example gives the city, or `'unknown'`; the last one, which mixes the kinds of step, gives the color | By hand, both examples as written | 1.001 before its release (e34936e), pure Perl on 5.8.3 to 5.44.0, XS 0.900 on 5.8.9, 5.20.0, 5.34.1 and 5.44.0 | An example changes |
| DESCRIPTION | The walk returns the last step's result, or nothing if it meets `undef` on the way | `t/30-walk.pl` | | |
| DESCRIPTION | A misspelled method still dies | `t/30-walk.pl`, "when a step throws" | | |
| FUNCTIONS | Each works as a method once imported into a class | `t/30-walk.pl`, "$object->..." | | |
| FUNCTIONS | A step on an object can call any of its methods | `t/30-walk.pl`: nothing is checked first, so even `AUTOLOAD` methods are called | | |
| FUNCTIONS | Nothing is exported by default; by name, `:all` and `-as` work | `t/50-import.t` | | |
| dig | What a step is taken on decides whether it is a method call, a key or an index | `t/20-dig.t` | | |
| dig | Walking never autovivifies | `t/20-dig.t`, the two "never autovivifies" subtests | | |
| dig_m | The step alone decides, for array references, array-based objects and objects that overload `@{}`; a plain hash croaks | `t/10-dig_m.t` | | |
| dig_m | `$start` may be a class name | `t/10-dig_m.t`, "other step, ...) returns" | | |
| Stopping | What a stop returns in each context, an `undef` last step, and no steps | `t/30-walk.pl` | | |
| Stopping | `0` and `''` don't stop the walk, and the next step throws | `t/10-dig_m.t` and `t/20-dig.t`, "false value, ...) throws" | | |
| Context | Steps before the last run in scalar context, and the last in the caller's | `t/30-walk.pl`, "in each context" | | |
| Context | Without `scalar`, an order with no customer gives `( city => 'zip' )` | By hand, the example with and without `scalar` | As the SYNOPSIS examples | The example, or what a stop returns, changes |
| Exceptions | `AUTOLOAD` methods work | `t/30-walk.pl`, "when a step throws" | | |
| Exceptions | An error from the step itself names the step and its number, from the caller's line; one from inside a method is untouched | `t/30-walk.pl`, "when a step throws" and "when a method croaks or carps" | | |
| Exceptions | The example's message, word for word | By hand. On Perl 5.12.5 and older, there is no period at the end | As the SYNOPSIS examples | The example, or the wording of `_dig_generic`'s croak, changes |
| METHODS | `backend` returns `PP` or `XS`, whichever is in use | `t/60-backend.t` | | |
| FASTER WALKS WITH XS | Data::Dig::XS is a separate distribution that needs a C compiler | Its `Makefile.PL` and `XS.xs`, read | XS 0.900 | Never, short of a redesign |
| FASTER WALKS WITH XS | About 5 times as fast for a chain of plain accessors | By hand, three accessors with Benchmark: 5.1 times on 5.44.0, 5.5 on 5.34.1 and 6.3 on 5.8.9, and about the same for `dig_m` | 1.001 before its release (e34936e) and XS 0.900, on one Mac | The walk in `_dig_generic` changes, or Data::Dig::XS has a new release |
| FASTER WALKS WITH XS | Data::Dig uses XS unasked, falls back to pure Perl if it can't, and says why when `PERL_DATA_DIG_BACKEND` is `XS` | `t/60-backend.t`, which stands in for Data::Dig::XS | | |
| FASTER WALKS WITH XS | Both versions return the same results, and calling code doesn't change | By hand: all of `t/` with the real Data::Dig::XS and `PERL_DATA_DIG_BACKEND=XS`. It passes, and skips a method that runs `last`, `next` or `redo`, which dies in XS | 1.001 before its release (e34936e) and XS 0.900, on 5.8.9, 5.20.0, 5.34.1 and 5.44.0 | `_dig_generic` or `_HANDOVER_VERSION` changes, or Data::Dig::XS has a new release |
| ENVIRONMENT | All of it, including that the variable is read once, as Data::Dig loads | `t/60-backend.t` | | |
| CAVEATS | All three, for the pure-Perl version | `xt/caveats.t` | | |
| CAVEATS | The XS version differs, as its own CAVEATS say | By hand: all three differ, except that a missing method still runs the handler twice, as the walk is handed back | 1.001 before its release (e34936e) and XS 0.900, on the same Perls | `_dig_generic` changes, or Data::Dig::XS has a new release |
| SEE ALSO | Syntax::Infix::OptionalChain adds a `?->` operator, for Perl 5.38 and later | Its POD and prerequisites, read | 1.00 | It has a new release |
| SEE ALSO | Try::Chain runs the plain chain in a block and breaks at `undef` | Its POD, read | 0.005 | It has a new release |
| SEE ALSO | Data::Dig::Alternatives says what each does with a mistake, and Data::Dig::FromRuby where `dig` differs from Ruby's, and why | Both pages, read | 1.001 before its release (e34936e) | Either page changes |
| SUPPORT to LICENSE | The links work | By hand, each opened | 2026-12-30 | The repository moves |

## Choices

Wording, and things left out, that a later edit could easily undo. None of it is fixed for good, but a change is Miller's call.

### Wording

- **The SYNOPSIS opens with a line of use and no comment above it**, ending in `|| 'unknown'`. It is `||` and not `//` because Data::Dig supports Perl 5.8 ([#148](https://github.com/tmhall/perl-Data-Dig/issues/148)). The guarded chain comes below it, as a comment, to show what `dig` replaces ([#152](https://github.com/tmhall/perl-Data-Dig/issues/152)).
- **The `dig` and `dig_m` examples match line for line**, including `dig_m( $hashref, 'key' )`, which dies: it shows where the two differ most (#148).
- **"What *each step* is"**, not "a step", in the SYNOPSIS. Its examples take one step each, which would hide that a walk can have several (#148).
- **DESCRIPTION ends with "A mistake in the code ... still dies".** It is the reason to choose `dig` over the alternatives (#152).
- **The warning about untrusted steps is in FUNCTIONS**, beside the words "may come from data", not in CAVEATS ([#129](https://github.com/tmhall/perl-Data-Dig/issues/129)).
- **`$start` means only the starting value.** What a later step is taken on is "the result of the step before" (#152).
- **Bold is only in the lists under `dig` and `dig_m`**, on the kind of value or step a reader looks for (#152).
- **`dig_m` ends with when to use it**, not with how strict it is next to `dig` (#152).
- **Stopping explains `(undef)`**, since it is why "before the last step" matters ([#66](https://github.com/tmhall/perl-Data-Dig/issues/66)). It compares with `&&` by name, as no section explains the guarded chain any more (#152).
- **Two short sentences stay**, since nothing else says what they do: "With no steps, `$start` is returned" and "exception objects included". Both were cut once and put back ([#48](https://github.com/tmhall/perl-Data-Dig/issues/48)).
- **Exceptions divides errors by where they come from**, the step itself or the code it runs. "Nothing is trapped" was false, as every walk runs in an `eval`, and "Perl's own errors" wasn't the rule (#66).
- **"The XS version" and "the pure-Perl version"**, the same names as in Data::Dig::XS's POD ([#144](https://github.com/tmhall/perl-Data-Dig/issues/144)).
- **Methods written in C are in CAVEATS**, not Exceptions, since only the pure-Perl version prefixes their messages (#152).
- **Stopping, Context and Exceptions are under FUNCTIONS**, with no heading such as BEHAVIOR SHARED BY BOTH, and METHODS comes after them, beside the XS section (#152).
- **Each section names `dig` or `dig_m` before it says "the walk"**, so it reads on its own for someone who followed a link ([#85](https://github.com/tmhall/perl-Data-Dig/issues/85)).
- **SEE ALSO opens each paragraph with the link to our own page**, and puts Perl before Ruby. It says that Data::Dig::Alternatives covers what each does with a mistake, not when to use each (#152).

### Left out

- **From DESCRIPTION:** the guarded chain, what plain Perl does at `undef`, how `dig` and `dig_m` differ, and the minimum Perl. The SYNOPSIS, the functions' own sections and `README.md` have them (#152).
- **From the SYNOPSIS:** calling `dig` as a method. FUNCTIONS has it ([#131](https://github.com/tmhall/perl-Data-Dig/issues/131)).
- **A `=head3` for each argument.** `dig( $start, @steps )` describes itself (#48).
- **Errors for a mistake in the call:** an `undef` or reference step, and a misspelled import tag. The message says enough (#48).
- **The steps that `dig` and `dig_m` refuse:** one on a string, and a method step that names a package. The messages explain them ([#166](https://github.com/tmhall/perl-Data-Dig/issues/166)).
- **Reasons for the design,** such as why `0` doesn't stop the walk (#48).
- **How the XS version differs.** Only people who install it are affected, so Data::Dig::XS's CAVEATS has the list ([#118](https://github.com/tmhall/perl-Data-Dig/issues/118), #144).
- **What the `caller` caveat leads to:** a step can't call a method that checks `caller` to be private (#129).
- **Data::Diver,** from SEE ALSO. It calls no methods and was last released in 2005 ([#24](https://github.com/tmhall/perl-Data-Dig/issues/24)).
- **The differences from Ruby.** They are long and matter only to Ruby users, so they have a page of their own ([#41](https://github.com/tmhall/perl-Data-Dig/issues/41)).

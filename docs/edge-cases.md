# Edge cases of `dig` and `dig_m`

Each unusual case, what happens, and why, so that anyone can check that it is what we want. This is for people working on Data::Dig, and is kept out of the CPAN distribution. The module's POD is the authority, and [use-cases.md](use-cases.md) covers ordinary use.

- **Both functions do the same** unless a row says otherwise, and so do pure Perl and Data::Dig::XS.
- **"Stops"** means that the walk ends there and returns nothing: `()` in list context, `undef` in scalar context.
- **Dies** messages are cut short. Perl's own wording varies by version.
- **Test** names the file in `t/` that covers the case. `30` is `30-walk.pl`, which runs for both functions, `10` is `10-dig_m.t`, `20` is `20-dig.t`, `40` is `40-callers-eval-error.t` and `80` is `80-security.t`. `caveats` is `caveats.t` in `xt/`. **None** means that nothing would fail if the behavior changed. Those cases, and the ones tested only in part, were looked at in [#136](https://github.com/tmhall/perl-Data-Dig/issues/136) and don't need a test: most are Perl's own behavior, or unlikely to come up.

Each case has a number: its section's letter, then its place, such as A4 for the fourth under Arrays. A number is permanent: a new case goes at the end of its section, and a removed one leaves a gap.

In the examples, `$order` is an object, and `$list` is `[ 10, 20, 30 ]`.

## Sections

| | Section | Covers |
|---|---|---|
| S | [Stopping](#stopping) | What ends a walk, and what comes back |
| L | [The list of steps](#the-list-of-steps) | `undef` and reference steps, and a variable inside `qw` |
| H | [Hashes](#hashes) | Keys, missing keys, tied hashes |
| A | [Arrays](#arrays) | Negative, out-of-range and malformed indexes |
| V | [Values that aren't a hash, an array or an object](#values-that-arent-a-hash-an-array-or-an-object) | Strings, numbers and other references |
| M | [What a method does](#what-a-method-does) | Context, errors, `last`, `AUTOLOAD`, `caller` |
| C | [The caller's side](#the-callers-side) | How `dig` is called, and `$@` |

## Stopping

| | Case | Result | Why | Test |
|---|---|---|---|---|
| S1 | The start is `undef` | Stops | It is the check that the function replaces | 30 |
| S2 | The start is `0` or `''` | Dies: `can't dig into a string or number` in `dig`, `Can't ...` in `dig_m` | Only `undef` stops ([#10](https://github.com/tmhall/perl-Data-Dig/issues/10)) | 10, 20 |
| S3 | A step before the last gives `0` or `''` | Dies at the next step: `can't dig into a string or number` | The same | 10, 20 |
| S4 | The last step gives `0` or `''` | Returns it | It is the answer | 30 |
| S5 | The last step gives `undef` | Returns `undef`: `(undef)` in list context, not `()` | It is that step's result, not a stop | 30 |
| S6 | The last step is a method that runs a bare `return` | `()` in list context, `undef` in scalar | It is what the method returned | 30, scalar only |
| S7 | No steps | Returns the start, or nothing if it is `undef` | Steps may come from data, and an empty path means "here" | 30 |

## The list of steps

`undef` and reference steps (L1 to L4) are checked before the walk, so a bad list fails every time, not only when the data is complete.

| | Case | Result | Why | Test |
|---|---|---|---|---|
| L1 | A step is `undef` | Dies: `step 2 is undef`, before any method is called | A broken list is a bug | 30 |
| L2 | A step is a reference | Dies: `step 2 is a reference, ...`, before any method is called | Leaves room for a new kind of step ([#1](https://github.com/tmhall/perl-Data-Dig/issues/1), [#9](https://github.com/tmhall/perl-Data-Dig/issues/9)) | 30 |
| L3 | A step is a reference, and the start is `undef` | Dies the same way | The list is broken whatever the data holds | 30 |
| L4 | A step is an object that overloads `""` | Dies as a reference | It is one | None |
| L5 | A variable inside `qw`, as in `qw($item id)` | Dies: `Can't locate object method "$item"` | `qw` doesn't fill in variables. On a hash, `dig` looks for a key named `$item`, and finds nothing | None |

## Hashes

| | Case | Result | Why | Test |
|---|---|---|---|---|
| H1 | An integer step on a hash | `dig` reads the key, `dig_m` dies: `Not an ARRAY reference` | `dig` goes by the value, `dig_m` by the step | 20, 10 |
| H2 | An empty string as a key | `dig` reads the key `''` | It is a legal key | None |
| H3 | A key is missing, or holds `undef` | Stops, or gives `undef` on the last step | There is no way to tell them apart, as in Ruby | 20 |
| H4 | A missing key part-way | The hash isn't changed | Reading must never autovivify | 20 |
| H5 | A hash-based object with that key but no such method | Dies: `Can't locate object method` | Objects are used only through their methods | 20 |
| H6 | A plain hash in `dig_m` | Dies: `Can't call method ... on unblessed reference` | It is what `dig_m` is for | 10 |
| H7 | A tied hash | `dig` reads it through its `FETCH`, so a tied default applies | As `$hash->{key}` does | None |

## Arrays

| | Case | Result | Why | Test |
|---|---|---|---|---|
| A1 | A negative index | Counts from the end | As in Perl | 10, 20 |
| A2 | An index past the end | Stops, or gives `undef` on the last step | As a missing key | 10, 20 |
| A3 | A negative index past the start, as in `dig( $list, -4 )` | The same | The same | None |
| A4 | `'01'`, `'-0'` | Read as 1 and 0 | They are integers | None |
| A5 | `'+1'`, `' 1'`, `'1 '`, `"1\n"`, `'1.0'`, `'1e0'`, `'0x1'`, `''` | Die | They aren't integers as written, though Perl would read an element for each. The number `1.0` is, as Perl writes it `1` | 10, 20 |
| A6 | `1.5` | Dies: `not an array index` in `dig`; a missing method in `dig_m` | Perl would quietly read index 1 | 20; `dig_m`: None |
| A7 | A word, as in `dig( $list, 'first' )` | Dies the same way | Perl would quietly read index 0 | 20, 10 |
| A8 | An index too large for Perl's integers, as in `dig( $list, '99999999999999999999' )` | Whatever `$list->[$index]` gives: it can wrap around to a real element, here `30` | It is an index, so it goes to Perl as it is, and a tied array may answer for any index ([#133](https://github.com/tmhall/perl-Data-Dig/issues/133)) | None needed: it is Perl's own, and varies by version |
| A9 | An array-based object, or one that overloads `@{}` | `dig_m` reads the index. `dig` calls a method named `1`, and dies | `dig` never looks inside an object | 10; `dig`: None |
| A10 | An index past the end part-way, as in `dig( $list, 5, 'name' )` | The array isn't changed | Reading must never autovivify | 20 |

## Values that aren't a hash, an array or an object

| | Case | Result | Why | Test |
|---|---|---|---|---|
| V1 | A string, as the start or part-way | Dies: `can't dig into a string or number`. Only `dig_m` takes one, as the start: it is a class name, and the first step a class method | It may be text from decoded data or a user, and a step on that must never run code. Starting from a class is [use case 11](use-cases.md#11-start-from-a-class); there is none for a class part-way ([#166](https://github.com/tmhall/perl-Data-Dig/issues/166)) | 20, 10 |
| V2 | A number part-way, as in `dig( { id => 1 }, qw(id name) )` | Dies at `name` | There is nothing to read | 20; `dig_m`: 10, for `0` |
| V3 | A reference to code or a scalar | Dies: `can't dig into an unblessed CODE reference` in `dig` | There is nothing to read, and code is never run | 20 |

## What a method does

| | Case | Result | Why | Test |
|---|---|---|---|---|
| M1 | It returns a list, as the last step | The whole list in list context, or what it gives in scalar context | The last step runs in the caller's context | 30 |
| M2 | It returns a list, before the last step | Called in scalar context | The next step needs one value | 30 |
| M3 | It runs `last`, `next` or `redo` | Acts on the caller's loop. With XS, dies | See [below](#m3-a-method-that-runs-last-next-or-redo) | 30, not XS |
| M4 | It dies with a string or an object | Rethrown untouched | The error is the method's own | 30 |
| M5 | It croaks or carps | Blames the line that called `dig` | As from a direct call ([#108](https://github.com/tmhall/perl-Data-Dig/issues/108)) | 30 |
| M6 | It calls a method that is missing, inside itself | Rethrown untouched, naming the method's own line | Only the step's own error gets the step's number | None |
| M7 | It doesn't exist | Dies: `step 1, 'nope': Can't locate object method`, from the caller's line | It is a bug, not a missing value | 30 |
| M8 | It is handled by `AUTOLOAD` | Called | Nothing checks `can` first ([#1](https://github.com/tmhall/perl-Data-Dig/issues/1)) | 30 |
| M9 | The object has its own `dig` method | Not used, except for a step named `dig` | Handing over the walk would hand over its rules ([#40](https://github.com/tmhall/perl-Data-Dig/issues/40)) | 30 |
| M10 | It calls `dig` itself | Works | The walks share nothing | None |
| M11 | It asks `caller` who called it | `Data::Dig`. With XS, the package that called `dig` | A limit of pure Perl; in the POD's CAVEATS | caveats |
| M12 | It dies, and there is a `$SIG{__DIE__}` handler | The handler runs twice. With XS, once | Pure Perl catches the error and throws it again; in the POD's CAVEATS | caveats |
| M13 | The step is `Other::name`, or `Other'name`, the old way to write it | Dies: `a step can't name a package`. On a hash, `dig` reads the key | Perl would call that sub, `CORE::readpipe` included, whatever the start is ([#166](https://github.com/tmhall/perl-Data-Dig/issues/166)) | 30, 10; `CORE::readpipe`: 80; the key: 20 |
| M14 | The step is `SUPER::name` | Dies the same way | It would look in the parents of `Data::Dig`, as Perl resolves `SUPER` where the call is compiled | None |

### M3. A method that runs `last`, `next` or `redo`

A method has no business doing this, but Perl allows it: the `last` leaves the method and acts on the nearest loop around the call.

```perl
sub quit { last }

for my $order (@orders) {
    my $city = dig( $order, qw(quit city) );    # leaves this loop, as $order->quit does
}
```

- **Pure Perl** does what a direct call does, with Perl's "Exiting" warnings if they are on. Before 0.030, the `last` ended the walk's own loop instead, and `dig` returned `undef` as if it had stopped ([#120](https://github.com/tmhall/perl-Data-Dig/issues/120)). The walk is now a `do` block, which Perl doesn't count as a loop.
- **Data::Dig::XS** dies: `Can't "last" outside a loop block`, or `Label not found` for a `last` with a label. A loud error is fine for code that shouldn't do this.
- **Either way**, the walk never returns a wrong value.

## The caller's side

| | Case | Result | Why | Test |
|---|---|---|---|---|
| C1 | A stop inside a hash or a list of arguments | Adds nothing, so what follows shifts. Use `scalar` | A stop is a bare `return` | 30, for `()` |
| C2 | `return dig(...)` | The last step runs in the context of whoever called that sub | As with any call after `return` | None |
| C3 | The caller has an error in `$@` | It is left as it was, unless the walk dies | A walk that works has no error to report ([#17](https://github.com/tmhall/perl-Data-Dig/issues/17)) | 40 |
| C4 | Called in void context | The last step runs in void context | The caller's context, again | 30 |
| C5 | Called as a method, `$order->dig(...)`, in a class that imports it | Works | The object is then the start | 30 |

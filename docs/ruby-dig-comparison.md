# Ruby's `dig` compared with `Data::Dig`

`dig` takes its name from Ruby's `dig`. This records what Ruby's `dig` does and where `Data::Dig` differs, so every difference is a choice made on purpose. It is research for reference, kept out of the CPAN distribution. It was written for [#4](https://github.com/tmhall/perl-Data-Dig/issues/4) in December 2026. The module's POD is the authority on what `Data::Dig` does now.

**Sources.** The rdoc for `Hash#dig`, `Array#dig` and `Struct#dig` in `hash.c`, `array.c` and `struct.c`, and `OpenStruct#dig` in `ruby/ostruct`; ruby/spec `core/{hash,array,struct}/dig_spec.rb` (there are no others); `rb_obj_dig` in `object.c` (master); and the feature requests [#11643](https://bugs.ruby-lang.org/issues/11643) (`Hash#dig`, `Array#dig`, Ruby 2.3) and [#11688](https://bugs.ruby-lang.org/issues/11688) (`Struct#dig`, `OpenStruct#dig`).

**Behavior.** 65 cases were run on Ruby **2.6.10** (macOS system Ruby) and **4.0.10** (the `ruby:latest` image). Every result and error class matches between the two versions. The only differences are quoting in messages (`` `long' `` became `'long'`) and `nil` now shown as `nil` rather than `nil:NilClass`. `Data` only exists on 4.0.

**`Data::Dig`** is version 0.019, run on Perl 5.34.1: [#1](https://github.com/tmhall/perl-Data-Dig/issues/1) as amended by [#10](https://github.com/tmhall/perl-Data-Dig/issues/10) (a false start now throws like a false value part-way along).

**Re-running the cases.** [`ruby-dig-cases.rb`](ruby-dig-cases.rb) and [`ruby-dig-cases.pl`](ruby-dig-cases.pl) print one line per case: the result, or the error. The Perl script uses `lib/` from this checkout, so it shows what the module does now.

```bash
ruby docs/ruby-dig-cases.rb
docker run --rm -i ruby:latest ruby - < docs/ruby-dig-cases.rb
perl docs/ruby-dig-cases.pl
```

## How `rb_obj_dig` works

`Hash#dig`, `Array#dig` and `Struct#dig` each check for at least one argument, take the first step with `rb_hash_aref`, `rb_ary_at` or `rb_struct_lookup`, and hand the rest to `rb_obj_dig`. That function loops over the remaining steps:

1. If the value is `nil`, it returns `nil`. Only `nil` stops the walk.
2. If the value is a Hash, Array or Struct whose `dig` is the built-in one, it takes the step directly, through `[]` semantics with the hash default, `at` or a member lookup, and goes on to the next step.
3. Anything else gets `value.dig(*remaining_steps)` through `rb_check_funcall`, and that result is returned as it is: **the walk is handed over and never resumed**. If there is no `dig`, Ruby raises `TypeError: <Class> does not have #dig method`. `method_missing` counts as having one, even without `respond_to_missing?`.

So a Ruby step is always a key, an index or a member name. No arbitrary method is ever called. An object joins in only by defining `dig` itself.

## The table

| # | Case | Ruby's spec | Ruby 2.6.10 / 4.0.10 | `Data::Dig` | Verdict |
|---|---|---|---|---|---|
| 1a | `nil` part-way: `{a: nil}.dig(:a, :b)` | "returns nil if any intermediate step is nil" | `nil` | `undef` part-way: stops, returns nothing | **Same** |
| 1b | `false` part-way: `{a: false}.dig(:a, :b)` | Silent | `TypeError: FalseClass does not have #dig method` (same for `0`, `""`) | Throws: `dig: step 2, 'b': Can't locate object method "b" via package "0"` (or `Can't call method "b" without a package or object reference` for `''`) | **Same** in effect: only nil/undef stops, and a false value is an error. [#10](https://github.com/tmhall/perl-Data-Dig/issues/10) made the start match too |
| 1c | False/`nil` start | No receiver: `nil.dig` is `NoMethodError` | `NoMethodError` | `undef` start returns nothing; `0`/`''` start throws | **Deliberately different**: a function needs to accept an absent start. That is the guard it replaces |
| 1d | Last step gives `false`: `{a: [false]}.dig(:a, 0)` | Silent | `false` | Returns `0`/`''`/whatever the step gave | **Same** |
| 2 | Value that can't be dug: `{a: 1}.dig(:a, :b)` | `TypeError` if "an intermediate element does not respond to #dig" | `TypeError: Integer does not have #dig method` | A string or number is a class name, so `Can't locate object method "b" via package "1"`. CODE, SCALAR and other unblessed refs croak `can't dig into an unblessed CODE reference` | **Deliberately different** message: Perl's own error, croaked from the caller's line, with the function, step number and step. Both throw at the same step |
| 3a | Missing key: `{}.dig(:x, :y)` | Returns `nil` | `nil` | Stops, returns nothing; no autovivification | **Same** |
| 3b | Hash default: `Hash.new(:d).dig(:x)` | "respects Hash's default" | `:d`; a default proc also works; `Hash.new({y: 1}).dig(:x, :y)` is `1` | Perl hashes have no default. A **tied** hash's `FETCH` is used, so a tied hash with a default gives it (`'default'`) | **Same** in spirit: both read the way `$h->{k}` / `h[k]` does. Worth one POD sentence about tied hashes |
| 3c | Hash subclass overriding `[]` | Silent | Ignored: the fast path calls `rb_hash_aref`, not `#[]` | Blessed hashes are never read by key; only their methods are called | **Different**, not worth more than a line |
| 4a | Arbitrary methods: `{a: "str"}.dig(:a, :length)` | Never calls methods | `TypeError: String does not have #dig method` | `dig` calls methods on objects and class names; that's its purpose | **Deliberately different**: the core of `Data::Dig` ([#1](https://github.com/tmhall/perl-Data-Dig/issues/1)) |
| 4b | The "define `dig` to join in" protocol: `{a: WithDig.new}.dig(:a, :b, :c)` | "calls #dig on the result of #[] with the remaining arguments" | `obj.dig(:b, :c)`, result returned as is | Calls `->b`, then `->c`, ignoring the object's own `dig` | **Deliberately different**: finding a `dig` needs `can`, which breaks `AUTOLOAD`, and handing over mid-walk puts the stop rule, context and errors in someone else's code ([#40](https://github.com/tmhall/perl-Data-Dig/issues/40), see below) |
| 4c | `method_missing` / `AUTOLOAD` | Silent | `method_missing` receives `:dig` with the remaining steps | `AUTOLOAD` receives each step's method; no `can` check ([#1](https://github.com/tmhall/perl-Data-Dig/issues/1)) | **Same** in spirit |
| 5a | Negative index: `[1,2,3].dig(-1)` | Spec digs `-1` | `3`; out of range (`-4`, `5`) is `nil` | `3`; out of range is `undef`, a stop | **Same** |
| 5b | Integer-like string: `[1,2,3].dig("1")` | Silent | `TypeError: no implicit conversion of String into Integer` | `2` (also `'01'`); the test is `/\A-?[0-9]+\z/` | **Deliberately different**: Perl has no string/number distinction, and steps often come from `qw()` or config |
| 5c | Float index: `[1,2,3].dig(1.9)` | Silent | `2`, truncated (`-1.5` gives `3`) | Croaks `not an array index` | **Deliberately different**: a fractional index is a bug, as `$a->[1.9]` reading index 1 quietly is |
| 5d | Non-integer step on an Array: `[1,2,3].dig(:first)` | "raises a TypeError for a non-numeric index" | `TypeError: no implicit conversion of Symbol into Integer` (also `nil`, a Range) | `dig` croaks `not an array index, and the value is an unblessed ARRAY reference`; `dig_m` calls the method | **Same** for `dig`. A Range step (a slice) has no counterpart |
| 5e | Huge index: `2**70` | Silent | `RangeError: bignum too big to convert into 'long'` | Croaks `not an array index` (the number stringifies as `1.18e+21`) | **Same** in effect |
| 6a | Struct member by name or index: `s.dig(:b)`, `s.dig("b")`, `s.dig(1)`, `s.dig(-1)` | Name (Symbol/String) or index | Works; a float index truncates | `dig_m`: an integer step indexes an array-based object; a name step calls the accessor | **Same** in spirit: `dig_m` covers array-based objects. `dig` never indexes an object, only calls methods (`dig(Rec, 1)` throws) |
| 6b | Missing Struct member: `s.dig(:nope)` | Silent | `nil`, although `s[:nope]` raises `NameError`. Index out of range is also `nil` | `dig_m(Rec, 'nope')` throws `Can't locate object method`; an index out of range stops with `undef` | **Deliberately different** for names: a missing method is a bug, not an absent value. Same for indexes |
| 6c | `Data#dig` (3.2+) | No such method | `Data` has no `dig`, so `{a: D.new(x: 1)}.dig(:a, :x)` is `TypeError: D does not have #dig method` | Value objects are just objects: their accessors are called | **Different**, and in our favor. (The issue listed `Data#dig`; it doesn't exist) |
| 6d | `OpenStruct#dig` | Name, then `@table.dig(rest)` | Symbol or String first step; `1` is `TypeError: 1 is not a symbol nor a string`, checked eagerly; a missing name gives `nil` | Accessor methods called; a missing one throws | **Deliberately different**, as 6b |
| 7 | No steps: `{a: 1}.dig()` | "raises an ArgumentError if no arguments provided" | `ArgumentError: wrong number of arguments (given 0, expected 1+)`, including `dig(*[])` | Returns the start, or nothing if it's `undef` | **Deliberately different**: steps are data (`dig($obj, @$steps)`, [#1](https://github.com/tmhall/perl-Data-Dig/issues/1)), and an empty path naturally means "here" |
| 8a | Stop's return value | `nil` | `nil` | Empty list in list context, `undef` in scalar | **Deliberately different**: Perl's bare `return`; the POD's Context section covers `scalar dig(...)` |
| 8b | Last step's context | n/a | One value | Caller's context, so a method returning a list returns the list | **Deliberately different**: Perl-only |
| 9a | Bad step after a stop: `[nil].dig(0, Object.new)` | Silent | `nil`: steps after a stop are never looked at | `dig: step 2 is undef` / `step 1 is a reference` croak **before** walking, even on an `undef` start | **Deliberately different**: a broken step list is a bug whatever the data holds; checking up front makes it fail every time, not only when the data is complete |
| 9b | Any object as a key: `{{b: 2}=>1}.dig({b: 2})` | Keys are any object | `1` | A reference step croaks (reserved for `[ method => @args ]`, [#1](https://github.com/tmhall/perl-Data-Dig/issues/1)) | **Deliberately different** |
| 9c | Symbol vs. String keys: `{"a"=>{...}}.dig(:a)` | n/a | `nil`, a common JSON pitfall | Keys are strings; no such trap | n/a, Perl-only |
| 9d | Frozen objects | Silent | Irrelevant: `dig` only reads | Read-only values likewise; no autovivification | **Same** |
| 9e | Keyword-looking args: `h.dig(:a, b: 2)` | Silent | The hash `{b: 2}` is taken as a positional key, giving `nil` | n/a | n/a |

## Decided: 4b

**4b** was the last open row: should `dig` honor the "define `dig` to take part" protocol, calling `$value->dig(@rest)` when a value part-way along has its own `dig` and returning its result?

- *For:* it is Ruby's extension point, and it lets a class decide how it is walked (for example a lazy-loading collection).
- *Against:* it needs a `can('dig')` check, which [#1](https://github.com/tmhall/perl-Data-Dig/issues/1) rejected because of `AUTOLOAD`, or it misfires on classes that merely have an unrelated `dig` method. It also hands the walk over mid-way, so context, the stop rule and the error messages would depend on someone else's code. And any class that imports `Data::Dig::dig` as a method already gets the same walk, so there is nothing to delegate to.

Decided **explicitly not** in [#40](https://github.com/tmhall/perl-Data-Dig/issues/40), to be documented in the differences section.

## Follow-ups

- Add a POD section ([#41](https://github.com/tmhall/perl-Data-Dig/issues/41)), "Differences from Ruby's `dig`", built from the rows marked *deliberately different* above, plus the tied-hash sentence from 3b.

# Data::Dig's development docs

Notes for people working on Data::Dig: what it is for, how it behaves in unusual cases, and the research behind it. They are kept out of the CPAN distribution. To use the module, read [its POD](../lib/Data/Dig.pm), which is the authority on what it does.

## What it does, and why

- [use-cases.md](use-cases.md): what `dig` and `dig_m` are for, with an example of each use, what to watch for, and what they aren't for.
- [edge-cases.md](edge-cases.md): each unusual case, what happens, why, and the test that covers it, if there is one.
- [pod-notes.md](pod-notes.md): what proves each claim in the POD of `lib/Data/Dig.pm`, and the wording and omissions chosen on purpose. Read it before changing the POD.

## Research on Ruby's `dig`

- [ruby-dig-comparison.md](ruby-dig-comparison.md): what Ruby's `dig` does, case by case, and where Data::Dig differs on purpose. Written in December 2026 and not kept up to date.
- [ruby-dig-cases.rb](ruby-dig-cases.rb) and [ruby-dig-cases.pl](ruby-dig-cases.pl): scripts that run those cases, in Ruby and with this checkout's Data::Dig.

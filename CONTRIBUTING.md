# Contributing

Every change starts from a GitHub issue, and every branch and commit names it.

## Branches

Name the branch `issue-<number>-<short-name>`, using lowercase letters, digits and hyphens:

```
issue-2-require-issue-references
```

The issue must exist and be open. If the work follows up on a closed issue, reopen it or open a new one.

## Commits

Start every commit subject with `Issue #<number> `, using the branch's issue number, followed by the summary:

```
Issue #2 Add the issue-reference check
```

`fixup!`, `squash!` and `amend!` prefixes are fine (`fixup! Issue #2 Add the issue-reference check`), so `git commit --fixup` and `git rebase --autosquash` work as usual. Merge commits are exempt.

## Pull requests

Start the description with `Closes #<number>` so the issue closes on merge; the pull request template does this for you. The `issue-reference` check fails a pull request whose branch or commits break the rules above, and warns when `Closes #<number>` is missing.

Once a pull request is reviewed, add the `merge-when-green` label to merge it when every other check passes. Pushing to the pull request removes the label, so new commits are reviewed before they merge.

## Building and testing

Run the tests from the repository root:

```bash
prove -l t
```

The `tests` check runs them on pull requests, on Perl 5.8 and the latest release, and once the `merge-when-green` label is added, on each release in between. On the latest it also checks the `MANIFEST` and runs the tests from the built tarball, so add new files to the `MANIFEST`.

## Formatting

Perl code is formatted with perltidy using the repository's `.perltidyrc`. Perl files are `*.pm`, `*.pl` and `*.t`; `*.PL` files and fixtures under `t/fixtures/` are left alone. perltidy's output changes between releases, so install the version CI uses, which `tools/tidy-check --version` prints:

```bash
cpanm Perl::Tidy@$(tools/tidy-check --version)
```

Tidy files in place from the repository root:

```bash
perltidy -b -bext=/ lib/Data/Dig.pm
```

`tools/tidy-check` lists every tracked Perl file that is not tidy. The `lint` check runs it on pull requests.

## Perl::Critic

Perl code must pass perlcritic with the repository's `.perlcriticrc`, on the same files as perltidy. New releases of Perl::Critic, or of the B::Keywords and PPI it uses, change its results, so install the versions CI uses, which `tools/critic-check --pins` prints:

```bash
cpanm $(tools/critic-check --pins)
```

`tools/critic-check` lists each violation with its file, line and policy. Fix the code, or change `.perlcriticrc` in the same pull request when a policy does not fit, with a comment saying why. The `lint` check runs it on pull requests.

## Local hooks

Catch mistakes before pushing by enabling the repository's hooks once per clone:

```bash
git config core.hooksPath .githooks
```

The `commit-msg` hook applies the same commit rules locally, taking the issue number from the branch name, including while rewording during a rebase.

The `pre-commit` hook runs `tools/tidy-check --staged` and `tools/critic-check --staged`, which check the staged contents of the Perl files being committed. When perltidy or perlcritic is not installed, it warns, skips that check and lets the commit through.

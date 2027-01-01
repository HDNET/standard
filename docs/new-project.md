# New PHP project

The defaults for a new Symfony or TYPO3 project. Deviate where the project needs it.

1. **Checks:** Install `hdnet/standard` and copy the scripts from the [README](../README.md). Start PHPStan at level `max`, a new project needs no baseline.
2. **Hooks:** Set up both Git hooks from the README.
3. **CI:** Run `composer code-check` and `composer test` on every pull request. Nothing else, so that a local run and the CI give the same result.
4. **Editor:** Copy `vendor/hdnet/standard/.editorconfig` into the project. It covers the files no tool formats, such as Fluid, Twig, TypoScript and YAML. Existing projects keep their own.
5. **Lock file:** Commit `composer.lock` in applications, ignore it in libraries.

## Tests

| Kind | Tool | Place |
| --- | --- | --- |
| Unit, integration | PHPUnit | `tests/Unit`, `tests/Integration` |
| Behaviour of an API | Behat | `features/`, contexts outside of `src/` |

- Use a database of its own for tests, never the one for development. In Symfony, set `dbname_suffix: '_test'` for `when@test` in the Doctrine config.
- Let [`dama/doctrine-test-bundle`](https://github.com/dmaicher/doctrine-test-bundle) roll back after each test. It supports PHPUnit and Behat.
- Create test data with [`zenstruck/foundry`](https://github.com/zenstruck/foundry) instead of shared fixtures.
- Never use real customer data.
- Add Infection only if the CI runs it.

## Optional

**Known vulnerabilities:** Run `composer audit` in the CI, once per week and on every pull request that changes `composer.lock`. Do not put it into `code-check`, or a new advisory blocks unrelated work.

**Secrets:** Scan for committed credentials with [`gitleaks`](https://github.com/gitleaks/gitleaks), in the CI and before a commit:

```sh
gitleaks git --redact                         # whole history, for the CI
gitleaks git --pre-commit --staged --redact   # before a commit
```

A secret that was pushed once has to be rotated, removing the commit is not enough.

**Architecture:** If the project has layers or modules, let a tool check their boundaries instead of every review:

- [`deptrac/deptrac`](https://github.com/deptrac/deptrac) describes the allowed dependencies between layers in YAML.
- [`phpat/phpat`](https://github.com/carlosas/phpat) writes the rules as PHP classes and runs inside PHPStan, so `code-check` covers it without another command.

Pick one. Start with the one rule that matters most, for example that the domain does not use the framework.

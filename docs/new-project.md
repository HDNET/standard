# New PHP project

The defaults for a new Symfony or TYPO3 project. Deviate where the project needs it and write an ADR (HSR-13).

1. **Checks:** Install `hdnet/standard` and copy the scripts from the [README](../README.md). Start PHPStan at level `max`, a new project needs no baseline.
2. **Hooks:** Set up both Git hooks from the README.
3. **CI:** Run `composer code-check` and `composer test` on every pull request. Nothing else, so that a local run and the CI give the same result.
4. **Lock file:** Commit `composer.lock` in applications, ignore it in libraries.
5. **Editor:** Add the `.editorconfig` from HSR-15, with an indent of 4 for `*.php`.
6. **README:** Write it according to HSR-9.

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

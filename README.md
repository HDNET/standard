# HDNET Standard

PHP-CS-Fixer, PHPStan (with the Doctrine, Mockery, PHPUnit and Symfony extensions), Rector and a check for undeclared dependencies in one package, so that every project gets the same versions and the same code style.

Starting a new project? Follow [docs/new-project.md](docs/new-project.md).

## Installation

```sh
composer config repositories.hdnet-standard vcs https://github.com/HDNET/standard
composer config allow-plugins.phpstan/extension-installer true
composer require --dev hdnet/standard
```

Add the packages of your framework:

| Framework | Package |
| --- | --- |
| TYPO3 | `saschaegerer/phpstan-typo3`, `ssch/typo3-rector`, `helmich/typo3-typoscript-lint` |
| Neos / Flow 8 | `kleisli/flow-phpstan` |

TYPO3 12 and older get PHPStan 1 and Rector 1, because `saschaegerer/phpstan-typo3` supports PHPStan 2 only from TYPO3 13 on.

## Scripts

Composer does not inherit scripts from packages, so copy the block into `composer.json`. `phpstan.neon` and `rector.php` stay in the project, because level, paths and baseline differ.

```json
"scripts": {
    "cs:check": "php-cs-fixer check --diff --config=vendor/hdnet/standard/php-cs-fixer.php",
    "cs:fix": "php-cs-fixer fix --config=vendor/hdnet/standard/php-cs-fixer.php",
    "phpstan": "phpstan analyse --memory-limit=1G",
    "rector:check": "rector process --dry-run",
    "deps:check": "composer-dependency-analyser",
    "code-check": ["@cs:check", "@phpstan", "@deps:check"],
    "code-fix": "@cs:fix"
}
```

Symfony, add `@lint` to `code-check`. None of it needs a database:

```json
"lint": [
    "@php bin/console lint:container",
    "@php bin/console lint:yaml config --parse-tags",
    "@php bin/console lint:twig templates",
    "@php bin/console doctrine:schema:validate --skip-sync"
]
```

TYPO3, add `@lint` to `code-check`. Use `--fail-on-warnings` once the warnings are gone:

```json
"lint": [
    "typoscript-lint",
    "xliff-lint packages"
]
```

`xliff-lint` belongs to this package, because `lint:xliff` of Symfony rejects the XLIFF 1.0 files of TYPO3 projects.

`deps:check` reports packages that the code uses but `composer.json` does not require, and packages nobody uses. Exceptions go into `composer-dependency-analyser.php`, see [its documentation](https://github.com/shipmonk-rnd/composer-dependency-analyser).

Add `.php-cs-fixer.cache` to `.gitignore`. Files ignored by Git are skipped by PHP-CS-Fixer. To exclude more, add a `.php-cs-fixer.dist.php` to the project and drop `--config`:

```php
<?php

$config = require __DIR__.'/vendor/hdnet/standard/php-cs-fixer.php';
$config->getFinder()->exclude('tests/fixtures');

return $config;
```

## Code style

The `@Symfony` rule set without its risky rules, which can change behaviour. Annotations that PHPStan needs are kept (`phpdoc_to_comment`, `no_superfluous_phpdoc_tags`).

## Git hooks

**Commit message:** `hooks/commit-msg` runs commitlint with [`@hdnet/commitlint-config`](https://github.com/HDNET/commitlint-config), the same config as in the frontend. Merge, revert and fixup commits are not checked. It needs Node on the host, but no `package.json`.

```sh
ln -sf ../../vendor/hdnet/standard/hooks/commit-msg .git/hooks/commit-msg
```

With husky, call `vendor/hdnet/standard/hooks/commit-msg "$1"` or commitlint itself.

**Code:** `captainhook.json` fixes and stages the staged PHP files with PHP-CS-Fixer, then runs PHPStan. It stops if a file is only partly staged. Require `captainhook/captainhook` and include it:

```json
{
    "config": {
        "includes": ["vendor/hdnet/standard/captainhook.json"]
    }
}
```

`captainhook install --only-enabled` leaves the `commit-msg` hook alone. Put `run` settings for Docker into the `config` of the project. CaptainHook cannot check the first commit of an empty repository.

Git ignores `.git/hooks` if `core.hooksPath` is set, for example by husky.

## Test

```sh
bash tests/smoke.sh
```

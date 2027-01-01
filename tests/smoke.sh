#!/usr/bin/env bash
# Installs the package into an empty project and expects every tool to report the planted mistakes.
set -euo pipefail

package=$(cd "$(dirname "$0")/.." && pwd)
name=$(php -r 'echo json_decode(file_get_contents($argv[1]))->name;' "$package/composer.json")
project=$(mktemp -d)
trap 'rm -rf "$project"' EXIT
cd "$project"

git init -q .
mkdir src ignored
printf '/vendor/\n/ignored/\n' > .gitignore
printf '<?php\nclass A { public function b(): int { return "x"; } public function c(): object { return new Symfony\\Component\\Console\\Application(); } }\n' | tee src/A.php > ignored/B.php
printf 'parameters:\n    level: 5\n    paths: [src]\n' > phpstan.neon
cat > composer.json <<JSON
{
    "repositories": [{"type": "path", "url": "$package", "options": {"symlink": false, "versions": {"$name": "1.0.0"}}}],
    "autoload": {"classmap": ["src"]},
    "require-dev": {"$name": "^1.0"},
    "config": {"allow-plugins": {"phpstan/extension-installer": true}}
}
JSON
"${COMPOSER_BINARY:-composer}" install --no-interaction --no-progress --quiet

fail() { echo "FAIL: $1"; exit 1; }

cs=$(vendor/bin/php-cs-fixer check --config="vendor/$name/php-cs-fixer.php" 2>&1) && fail 'PHP-CS-Fixer found nothing'
grep -q 'src/A.php' <<< "$cs" || fail "PHP-CS-Fixer: $cs"
grep -q 'ignored/B.php' <<< "$cs" && fail 'PHP-CS-Fixer checks ignored files'

cat > src/Annotations.php <<'PHP'
<?php
class Annotations
{
    /** @return mixed */
    public function a(array $x) { /** @var int $y */
        return $x[0]; }
}
PHP
vendor/bin/php-cs-fixer fix --quiet --config="vendor/$name/php-cs-fixer.php" src/Annotations.php
grep -qF '@return mixed' src/Annotations.php && grep -qF '/** @var int $y */' src/Annotations.php || fail 'PHP-CS-Fixer drops annotations PHPStan needs'
rm src/Annotations.php

stan=$(vendor/bin/phpstan analyse --no-progress --memory-limit=1G 2>&1) && fail 'PHPStan found nothing'
grep -q 'should return int but returns string' <<< "$stan" || fail "PHPStan: $stan"

for extension in doctrine mockery phpunit symfony; do
    grep -q "phpstan/phpstan-$extension" vendor/phpstan/extension-installer/src/GeneratedConfig.php || fail "phpstan-$extension is not registered"
done

deps=$(vendor/bin/composer-dependency-analyser 2>&1) && fail 'The dependency analyser found nothing'
grep -q 'symfony/console' <<< "$deps" || fail "Dependency analyser: $deps"

unit='<trans-unit id="a"><source>A</source></trans-unit>'
xlf() { echo "<xliff version=\"1.0\"><file source-language=\"en\"><body>$1</body></file></xliff>" > src/a.xlf; }
xlf "$unit"
vendor/bin/xliff-lint src > /dev/null || fail 'xliff-lint rejects a valid file'
xlf "$unit$unit"
vendor/bin/xliff-lint src > /dev/null && fail 'xliff-lint accepts a duplicate id'
echo '<xliff>' > src/a.xlf
vendor/bin/xliff-lint src > /dev/null && fail 'xliff-lint accepts broken XML'
rm src/a.xlf

if php -r 'exit(PHP_VERSION_ID >= 80000 ? 0 : 1);'; then
    "${COMPOSER_BINARY:-composer}" require --dev --no-interaction --quiet captainhook/captainhook
    echo "{\"config\": {\"includes\": [\"vendor/$name/captainhook.json\"]}}" > captainhook.json
    vendor/bin/captainhook install --force --only-enabled --quiet
    git config user.email test@example.org
    git config user.name Test
    # CaptainHook compares with HEAD and fails without one
    git commit --quiet --allow-empty --no-verify --message 'Initial'
    git add .gitignore && git commit --quiet --message 'No PHP' > /dev/null 2>&1 || fail 'CaptainHook blocks a commit without PHP files'
    printf '<?php\n\nfinal class Good\n{\npublic $a = "a";\n}\n' > src/A.php
    printf 'parameters:\n    level: 0\n    paths: [src]\n' > phpstan.neon
    git add src/A.php && echo '// later' >> src/A.php
    hook=$(git commit --message 'Partial' 2>&1) && fail 'CaptainHook commits a partly staged file'
    grep -q 'Only partly staged' <<< "$hook" || fail "CaptainHook: $hook"
    git add src/A.php && git commit --quiet --message 'Good' > /dev/null 2>&1 || fail 'CaptainHook does not fix the staged file'
    git show HEAD:src/A.php | grep -qF "public \$a = 'a';" || fail 'The fix is not part of the commit'
    printf '<?php\n\nfinal class Good\n{\n    public function a(): int\n    {\n        return b();\n    }\n}\n' > src/A.php
    git add src/A.php
    hook=$(git commit --message 'Bad' 2>&1) && fail 'CaptainHook ignores PHPStan'
    grep -q 'Function b not found' <<< "$hook" || fail "CaptainHook: $hook"
fi

vendor/bin/rector --version
echo "OK on PHP $(php -r 'echo PHP_VERSION;')"

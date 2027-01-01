<?php

declare(strict_types=1);

$projectDir = getcwd();

return (new PhpCsFixer\Config())
    ->setRules([
        '@Symfony' => true,
        // PHPStan reads these annotations, @Symfony would turn them into plain comments or remove them
        'no_superfluous_phpdoc_tags' => ['allow_hidden_params' => true, 'allow_mixed' => true, 'remove_inheritdoc' => true],
        'phpdoc_to_comment' => false,
    ])
    ->setParallelConfig(PhpCsFixer\Runner\Parallel\ParallelConfigFactory::detect())
    ->setCacheFile(sys_get_temp_dir().'/php-cs-fixer-'.md5($projectDir).'.cache')
    ->setFinder(
        (new PhpCsFixer\Finder())
            ->in($projectDir)
            ->ignoreVCSIgnored(true)
    );

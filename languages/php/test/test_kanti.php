<?php

declare(strict_types=1);

require_once __DIR__ . '/../src/Kanti.php';

use Kanti\Tts\Kanti;
use Kanti\Tts\KantiException;

function fnv1a(string $bytes, int $sum = 2166136261): int
{
    $len = strlen($bytes);
    for ($i = 0; $i < $len; $i++) {
        $sum = (($sum ^ ord($bytes[$i])) * 16777619) & 0xFFFFFFFF;
    }
    return $sum;
}

$libPath = $argv[1] ?? '../c/build/libkanti.dylib';
$sentPath = $argv[2] ?? '../test/sentences.txt';
$expPath = $argv[3] ?? '../test/expected.txt';

$kanti = new Kanti($libPath);

// Empty text error
try {
    $kanti->sayPcm("   \t\n");
    fwrite(STDERR, "FAIL: expected KantiException\n");
    exit(1);
} catch (KantiException $e) {
    if ($e->errorCode !== KantiException::ERR_EMPTY_TEXT) {
        fwrite(STDERR, "FAIL: wrong error code\n");
        exit(1);
    }
}

// Early abort
$abortCalls = 0;
try {
    $kanti->stream('Hello, welcome to Kanti.', function (string $chunk, int $count) use (&$abortCalls): bool {
        $abortCalls++;
        return false;
    });
    fwrite(STDERR, "FAIL: expected abort error\n");
    exit(1);
} catch (KantiException $e) {
    if ($e->errorCode !== KantiException::ERR_ABORTED || $abortCalls !== 1) {
        fwrite(STDERR, "FAIL: unexpected abort state\n");
        exit(1);
    }
}

$sentences = file($sentPath, FILE_IGNORE_NEW_LINES);
$expected = file($expPath, FILE_IGNORE_NEW_LINES);
if (count($sentences) !== 50 || count($expected) !== 50) {
    fwrite(STDERR, "FAIL: expected 50 lines\n");
    exit(1);
}

for ($i = 0; $i < 50; $i++) {
    $line = $sentences[$i];
    [$idx, $expN, $expH] = array_map('intval', preg_split('/\s+/', trim($expected[$i])));

    $pcm = $kanti->sayPcm($line);
    if (strlen($pcm) !== $expN * 2 || fnv1a($pcm) !== $expH) {
        fwrite(STDERR, "FAIL sayPcm line {$idx}\n");
        exit(1);
    }

    $sh = 2166136261;
    $sn = $kanti->stream($line, function (string $chunk) use (&$sh): bool {
        $sh = fnv1a($chunk, $sh);
        return true;
    });
    if ($sn !== $expN || $sh !== $expH) {
        fwrite(STDERR, "FAIL stream line {$idx}\n");
        exit(1);
    }

    $wav = $kanti->wav($line);
    if (strlen($wav) !== 44 + $expN * 2 || substr($wav, 0, 4) !== 'RIFF' || fnv1a(substr($wav, 44)) !== $expH) {
        fwrite(STDERR, "FAIL wav line {$idx}\n");
        exit(1);
    }
}

echo "kanti-php: 50 of 50 sentences match sample for sample (libkanti {$kanti->version()})\n";

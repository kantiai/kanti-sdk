<?php

declare(strict_types=1);

require_once __DIR__ . '/../src/Kanti.php';

use Kanti\Tts\Kanti;

$text = $argv[1] ?? 'Your coffee is ready.';
$out = $argv[2] ?? 'kanti.wav';
$kanti = new Kanti();
$kanti->wavToFile($text, $out);
echo "Wrote {$out} (kanti {$kanti->version()}, " . Kanti::SAMPLE_RATE . " Hz)\n";

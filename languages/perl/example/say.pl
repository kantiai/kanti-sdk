#!/usr/bin/env perl
use strict;
use warnings;
use FindBin;
use lib "$FindBin::Bin/../blib/lib", "$FindBin::Bin/../blib/arch";
use Kanti::TTS qw(wav_to_file version SAMPLE_RATE);

my $text = $ARGV[0] // 'Your coffee is ready.';
my $out  = $ARGV[1] // 'kanti.wav';
wav_to_file($text, $out);
printf "Wrote %s (kanti %s, %d Hz)\n", $out, version(), SAMPLE_RATE;

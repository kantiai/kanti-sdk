#!/usr/bin/env perl
use strict;
use warnings;
use Test::More;
use Kanti::TTS qw(say_pcm wav stream SAMPLE_RATE DEFAULT_SEED);

sub fnv1a {
    my ($bytes, $sum) = @_;
    $sum //= 2166136261;
    for my $b (unpack('C*', $bytes)) {
        $sum = (($sum ^ $b) * 16777619) & 0xFFFFFFFF;
    }
    return $sum;
}

is(SAMPLE_RATE, 24000, 'sample rate is 24000');
is(DEFAULT_SEED, 0x5EED1234, 'default seed matches');

# Empty text error check
eval { say_pcm("   "); };
like($@, qr/empty/i, 'empty text croaks');

# Early abort check
my $abort_chunks = 0;
eval {
    stream("Hello, welcome to Kanti.", sub {
        $abort_chunks++;
        return 0;
    });
};
like($@, qr/aborted/i, 'stream abort croaks');
is($abort_chunks, 1, 'abort stops after 1 chunk');

my $sent_path = '../test/sentences.txt';
my $exp_path  = '../test/expected.txt';
open my $fs, '<', $sent_path or die "open $sent_path: $!";
open my $fe, '<', $exp_path  or die "open $exp_path: $!";

my $count = 0;
while (my $line = <$fs>) {
    $line =~ s/\r?\n\z//;
    my $eline = <$fe>;
    defined $eline or die "short expected.txt";
    my ($idx, $exp_n, $exp_h) = split /\s+/, $eline;
    $count++;

    my $pcm = say_pcm($line);
    is(length($pcm), $exp_n * 2, "say_pcm len line $idx") or last;
    is(fnv1a($pcm), $exp_h, "say_pcm hash line $idx") or last;

    my $sh = 2166136261;
    my $sn = stream($line, sub {
        my ($chunk) = @_;
        $sh = fnv1a($chunk, $sh);
        return 1;
    });
    is($sn, $exp_n, "stream count line $idx") or last;
    is($sh, $exp_h, "stream hash line $idx") or last;

    my $w = wav($line);
    is(length($w), 44 + $exp_n * 2, "wav len line $idx") or last;
    is(fnv1a(substr($w, 44)), $exp_h, "wav hash line $idx") or last;
}

close $fs;
close $fe;
is($count, 50, '50 of 50 sentences verified');
done_testing();

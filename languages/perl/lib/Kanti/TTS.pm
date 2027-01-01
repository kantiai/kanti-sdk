package Kanti::TTS;

use strict;
use warnings;
use Carp qw(croak);
use Exporter 'import';

our $VERSION = '1.0.1';
our @EXPORT_OK = qw(say_pcm say wav wav_to_file stream version SAMPLE_RATE DEFAULT_SEED);

require XSLoader;
XSLoader::load('Kanti::TTS', $VERSION);

use constant SAMPLE_RATE  => 24000;
use constant DEFAULT_SEED => 0x5EED1234;

sub say_pcm {
    my ($text, $seed) = @_;
    croak "kanti(-2): text must not be empty" if !defined $text || $text =~ /^\s*\z/;
    return _say_pcm($text, defined $seed ? $seed : 0);
}

sub say {
    my ($text, $seed) = @_;
    my $pcm = say_pcm($text, $seed);
    return unpack('s<*', $pcm);
}

sub wav {
    my ($text, $seed) = @_;
    croak "kanti(-2): text must not be empty" if !defined $text || $text =~ /^\s*\z/;
    return _wav($text, defined $seed ? $seed : 0);
}

sub wav_to_file {
    my ($text, $path, $seed) = @_;
    croak "kanti(-2): text must not be empty" if !defined $text || $text =~ /^\s*\z/;
    return _wav_to_file($text, $path, defined $seed ? $seed : 0);
}

sub stream {
    my ($text, $cb, $seed) = @_;
    croak "kanti(-2): text must not be empty" if !defined $text || $text =~ /^\s*\z/;
    return _stream($text, $cb, defined $seed ? $seed : 0);
}

1;
__END__

=head1 NAME

Kanti::TTS - Kanti Tiny English text to speech in 251 KB, engine included

=head1 SYNOPSIS

    use Kanti::TTS qw(wav_to_file);
    wav_to_file("Your coffee is ready.", "kanti.wav");

=head1 LICENSE

Apache-2.0. Keep LICENSE, NOTICE, and CMUDICT-LICENSE with every distribution.

=cut

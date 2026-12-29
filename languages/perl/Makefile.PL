use strict;
use warnings;
use ExtUtils::MakeMaker;
use File::Spec;
use Cwd qw(abs_path);

my $here = abs_path('.');
my $c_inc = File::Spec->catdir($here, '..', 'c', 'include');
my $c_lib = File::Spec->catdir($here, '..', 'c', 'build');
my $local_a = File::Spec->catfile($c_lib, 'libkanti.a');

my %link_opts;
if (-f $local_a) {
    %link_opts = (
        INC      => "-I$c_inc",
        MYEXTLIB => $local_a,
        LIBS     => ['-lm -lpthread'],
    );
} else {
    my $pc_cflags = `pkg-config --cflags kanti 2>/dev/null` || '';
    my $pc_libs   = `pkg-config --libs kanti 2>/dev/null`   || '-lkanti -lm -lpthread';
    chomp($pc_cflags, $pc_libs);
    %link_opts = (
        INC  => $pc_cflags,
        LIBS => [$pc_libs],
    );
}

WriteMakefile(
    NAME          => 'Kanti::TTS',
    VERSION_FROM  => 'lib/Kanti/TTS.pm',
    ABSTRACT      => 'Kanti Tiny English text to speech in 254 KB, engine included',
    AUTHOR        => 'Kanti AI <desk@kantiai.com>',
    LICENSE       => 'apache_2_0',
    %link_opts,
    OBJECT        => 'TTS$(OBJ_EXT)',
    clean         => { FILES => 'TTS.c kanti.wav' },
);

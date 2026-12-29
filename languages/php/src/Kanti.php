<?php

declare(strict_types=1);

namespace Kanti\Tts;

use FFI;
use RuntimeException;

final class KantiException extends RuntimeException
{
    public const ERR_INVALID_ARG = -1;
    public const ERR_EMPTY_TEXT = -2;
    public const ERR_UNSPEAKABLE = -3;
    public const ERR_OOM = -4;
    public const ERR_ABORTED = -5;
    public const ERR_IO = -6;
    public const ERR_INTERNAL = -7;

    public function __construct(public readonly int $errorCode, string $message)
    {
        parent::__construct($message, $errorCode);
    }
}

final class Kanti
{
    public const SAMPLE_RATE = 24000;
    public const DEFAULT_SEED = 0x5EED1234;
    public const HOP = 192;

    private const CDEF = <<<'C'
        typedef int (*kanti_stream_cb)(const int16_t *pcm, size_t count, void *user);
        const char *kanti_version(void);
        int kanti_abi_version(void);
        int kanti_sample_rate(void);
        uint32_t kanti_default_seed(void);
        const char *kanti_strerror(int err);
        int kanti_init(void);
        int kanti_stream(const char *text, uint32_t seed, kanti_stream_cb cb, void *user);
        int kanti_say(const char *text, uint32_t seed, int16_t **out_pcm, size_t *out_len);
        int kanti_wav(const char *text, uint32_t seed, uint8_t **out_wav, size_t *out_len);
        int kanti_wav_to_file(const char *text, uint32_t seed, const char *path);
        void kanti_free(void *ptr);
    C;

    private FFI $ffi;

    public function __construct(?string $libraryPath = null)
    {
        $path = $libraryPath ?? getenv('KANTI_LIB') ?: $this->defaultLibraryPath();
        $this->ffi = FFI::cdef(self::CDEF, $path);
        $this->ffi->kanti_init();
    }

    private function defaultLibraryPath(): string
    {
        if (PHP_OS_FAMILY === 'Darwin') {
            return 'libkanti.dylib';
        }
        if (PHP_OS_FAMILY === 'Windows') {
            return 'kanti.dll';
        }
        return 'libkanti.so.1';
    }

    private function throwError(int $code): never
    {
        $msg = (string)$this->ffi->kanti_strerror($code);
        throw new KantiException($code, $msg);
    }

    public function version(): string
    {
        return (string)$this->ffi->kanti_version();
    }

    /** Returns raw little-endian 16-bit mono PCM bytes at 24 kHz. */
    public function sayPcm(string $text, int $seed = self::DEFAULT_SEED): string
    {
        if (trim($text) === '') {
            throw new KantiException(KantiException::ERR_EMPTY_TEXT, 'text must not be empty');
        }
        $outPtr = $this->ffi->new('int16_t*');
        $outLen = $this->ffi->new('size_t');
        $err = $this->ffi->kanti_say($text, $seed, FFI::addr($outPtr), FFI::addr($outLen));
        if ($err !== 0) {
            if ($outPtr !== null) {
                $this->ffi->kanti_free($outPtr);
            }
            $this->throwError($err);
        }
        try {
            $nbytes = (int)$outLen->cdata * 2;
            return FFI::string($outPtr, $nbytes);
        } finally {
            $this->ffi->kanti_free($outPtr);
        }
    }

    /** Returns signed 16-bit PCM samples as an array of integers. */
    public function say(string $text, int $seed = self::DEFAULT_SEED): array
    {
        $raw = $this->sayPcm($text, $seed);
        $unsigned = unpack('v*', $raw) ?: [];
        $out = [];
        foreach ($unsigned as $v) {
            $out[] = ($v >= 32768) ? ($v - 65536) : $v;
        }
        return $out;
    }

    /** Returns a complete 24 kHz mono 16-bit WAV binary string. */
    public function wav(string $text, int $seed = self::DEFAULT_SEED): string
    {
        if (trim($text) === '') {
            throw new KantiException(KantiException::ERR_EMPTY_TEXT, 'text must not be empty');
        }
        $outPtr = $this->ffi->new('uint8_t*');
        $outLen = $this->ffi->new('size_t');
        $err = $this->ffi->kanti_wav($text, $seed, FFI::addr($outPtr), FFI::addr($outLen));
        if ($err !== 0) {
            if ($outPtr !== null) {
                $this->ffi->kanti_free($outPtr);
            }
            $this->throwError($err);
        }
        try {
            return FFI::string($outPtr, (int)$outLen->cdata);
        } finally {
            $this->ffi->kanti_free($outPtr);
        }
    }

    public function wavToFile(string $text, string $path, int $seed = self::DEFAULT_SEED): void
    {
        if (trim($text) === '') {
            throw new KantiException(KantiException::ERR_EMPTY_TEXT, 'text must not be empty');
        }
        $err = $this->ffi->kanti_wav_to_file($text, $seed, $path);
        if ($err !== 0) {
            $this->throwError($err);
        }
    }

    /** Streams little-endian PCM byte chunks; return false from callback to abort early. */
    public function stream(string $text, callable $onSamples, int $seed = self::DEFAULT_SEED): int
    {
        if (trim($text) === '') {
            throw new KantiException(KantiException::ERR_EMPTY_TEXT, 'text must not be empty');
        }
        $cb = function ($pcmPtr, int $count, $user) use ($onSamples): int {
            $bytes = FFI::string($pcmPtr, $count * 2);
            $res = $onSamples($bytes, $count);
            return ($res === false) ? 1 : 0;
        };
        $r = $this->ffi->kanti_stream($text, $seed, $cb, null);
        if ($r < 0) {
            $this->throwError($r);
        }
        return $r;
    }
}

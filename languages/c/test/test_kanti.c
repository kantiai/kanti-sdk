#include "kanti.h"

#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static uint32_t fnv1a_pcm(const int16_t *pcm, size_t n, uint32_t sum) {
    for (size_t i = 0; i < n; i++) {
        uint16_t v = (uint16_t)pcm[i];
        sum = (sum ^ (v & 255u)) * 16777619u;
        sum = (sum ^ (v >> 8)) * 16777619u;
    }
    return sum;
}

static uint32_t fnv1a_bytes(const uint8_t *buf, size_t n) {
    uint32_t sum = 2166136261u;
    for (size_t i = 0; i < n; i++) {
        sum = (sum ^ buf[i]) * 16777619u;
    }
    return sum;
}

static int stream_hash_cb(const int16_t *pcm, size_t count, void *user) {
    uint32_t *sum = (uint32_t *)user;
    *sum = fnv1a_pcm(pcm, count, *sum);
    return 0;
}

static int abort_after_one_cb(const int16_t *pcm, size_t count, void *user) {
    (void)pcm;
    (void)count;
    int *calls = (int *)user;
    (*calls)++;
    return 1;
}

typedef struct {
    const char *text;
    int expected_samples;
    uint32_t expected_sum;
    int ok;
} thread_job;

static void *thread_worker(void *arg) {
    thread_job *job = (thread_job *)arg;
    int16_t *pcm = NULL;
    size_t len = 0;
    int err = kanti_say(job->text, 0, &pcm, &len);
    if (err == KANTI_OK && (int)len == job->expected_samples) {
        uint32_t got = fnv1a_pcm(pcm, len, 2166136261u);
        job->ok = (got == job->expected_sum);
    }
    kanti_free(pcm);
    return NULL;
}

static uint32_t rd_le32(const uint8_t *p) {
    return (uint32_t)p[0] | ((uint32_t)p[1] << 8) | ((uint32_t)p[2] << 16) | ((uint32_t)p[3] << 24);
}

static uint16_t rd_le16(const uint8_t *p) {
    return (uint16_t)((uint16_t)p[0] | ((uint16_t)p[1] << 8));
}

int main(int argc, char **argv) {
    const char *sent_path = argc > 1 ? argv[1] : "../test/sentences.txt";
    const char *exp_path  = argc > 2 ? argv[2] : "../test/expected.txt";

    if (kanti_abi_version() != KANTI_ABI_VERSION || kanti_sample_rate() != 24000 ||
        kanti_default_seed() != 0x5EED1234u || strcmp(kanti_version(), KANTI_VERSION_STRING) != 0) {
        fprintf(stderr, "FAIL: metadata mismatch\n");
        return 1;
    }

    if (kanti_init() != KANTI_OK) {
        fprintf(stderr, "FAIL: kanti_init failed\n");
        return 1;
    }

    /* Typed error checks */
    int16_t *pcm = NULL;
    size_t len = 0;
    if (kanti_say(NULL, 0, &pcm, &len) != KANTI_ERR_INVALID_ARG) {
        fprintf(stderr, "FAIL: expected INVALID_ARG for NULL text\n");
        return 1;
    }
    if (kanti_say("", 0, &pcm, &len) != KANTI_ERR_EMPTY_TEXT) {
        fprintf(stderr, "FAIL: expected EMPTY_TEXT for empty string\n");
        return 1;
    }
    if (kanti_say("   \t\r\n ", 0, &pcm, &len) != KANTI_ERR_EMPTY_TEXT) {
        fprintf(stderr, "FAIL: expected EMPTY_TEXT for whitespace string\n");
        return 1;
    }
    if (kanti_stream("", 0, stream_hash_cb, NULL) != KANTI_ERR_EMPTY_TEXT) {
        fprintf(stderr, "FAIL: expected EMPTY_TEXT from kanti_stream\n");
        return 1;
    }

    /* Early abort check */
    int abort_calls = 0;
    int ar = kanti_stream("Hello, welcome to Kanti.", 0, abort_after_one_cb, &abort_calls);
    if (ar != KANTI_ERR_ABORTED || abort_calls != 1) {
        fprintf(stderr, "FAIL: expected KANTI_ERR_ABORTED after 1 chunk (got %d, calls %d)\n", ar, abort_calls);
        return 1;
    }

    /* Reference 50 sentences: test kanti_stream, kanti_say, and kanti_wav */
    FILE *fs = fopen(sent_path, "r");
    FILE *fe = fopen(exp_path, "r");
    if (!fs || !fe) {
        fprintf(stderr, "FAIL: could not open %s or %s\n", sent_path, exp_path);
        return 1;
    }

    char line[2048];
    char s1[256] = {0}, s2[256] = {0};
    int exp_n1 = 0, exp_n2 = 0;
    uint32_t exp_h1 = 0, exp_h2 = 0;

    int count = 0;
    while (fgets(line, sizeof line, fs)) {
        line[strcspn(line, "\r\n")] = '\0';
        int idx = 0, exp_samples = 0;
        unsigned int exp_sum = 0;
        if (fscanf(fe, "%d %d %u", &idx, &exp_samples, &exp_sum) != 3) {
            fprintf(stderr, "FAIL: short expected.txt at line %d\n", count + 1);
            return 1;
        }
        count++;
        if (count == 1) {
            snprintf(s1, sizeof s1, "%s", line);
            exp_n1 = exp_samples;
            exp_h1 = exp_sum;
        } else if (count == 2) {
            snprintf(s2, sizeof s2, "%s", line);
            exp_n2 = exp_samples;
            exp_h2 = exp_sum;
        }

        /* 1) kanti_stream */
        uint32_t sum = 2166136261u;
        int got_n = kanti_stream(line, 0, stream_hash_cb, &sum);
        if (got_n != exp_samples || sum != exp_sum) {
            fprintf(stderr, "FAIL stream line %d: got (%d, %u), expected (%d, %u)\n",
                    idx, got_n, sum, exp_samples, exp_sum);
            return 1;
        }

        /* 2) kanti_say */
        pcm = NULL;
        len = 0;
        int err = kanti_say(line, 0, &pcm, &len);
        if (err != KANTI_OK || (int)len != exp_samples) {
            fprintf(stderr, "FAIL say line %d: err=%d len=%zu expected=%d\n", idx, err, len, exp_samples);
            kanti_free(pcm);
            return 1;
        }
        uint32_t say_sum = fnv1a_pcm(pcm, len, 2166136261u);
        kanti_free(pcm);
        if (say_sum != exp_sum) {
            fprintf(stderr, "FAIL say hash line %d: got %u expected %u\n", idx, say_sum, exp_sum);
            return 1;
        }

        /* 3) kanti_wav */
        uint8_t *wav = NULL;
        size_t wav_len = 0;
        err = kanti_wav(line, 0, &wav, &wav_len);
        if (err != KANTI_OK || wav_len != 44u + (size_t)exp_samples * 2u) {
            fprintf(stderr, "FAIL wav line %d: err=%d wav_len=%zu\n", idx, err, wav_len);
            kanti_free(wav);
            return 1;
        }
        if (memcmp(wav, "RIFF", 4) != 0 || memcmp(wav + 8, "WAVEfmt ", 8) != 0 ||
            rd_le16(wav + 20) != 1 || rd_le16(wav + 22) != 1 ||
            rd_le32(wav + 24) != 24000u || rd_le16(wav + 34) != 16 ||
            rd_le32(wav + 40) != (uint32_t)exp_samples * 2u) {
            fprintf(stderr, "FAIL wav header line %d\n", idx);
            kanti_free(wav);
            return 1;
        }
        uint32_t wav_sum = fnv1a_bytes(wav + 44, wav_len - 44u);
        kanti_free(wav);
        if (wav_sum != exp_sum) {
            fprintf(stderr, "FAIL wav hash line %d: got %u expected %u\n", idx, wav_sum, exp_sum);
            return 1;
        }
    }
    fclose(fs);
    fclose(fe);

    if (count != 50) {
        fprintf(stderr, "FAIL: expected 50 sentences, got %d\n", count);
        return 1;
    }

    /* A text over the 1,023 phonemes of one kt_say() is spoken to its end, as in npm and Python */
    static char text[40 * 57 + 1];
    for (int i = 0; i < 40; i++) strcat(text, "The boat left the harbour at noon and the wind was calm. ");
    text[sizeof text - 2] = 0;
    int16_t *longer = NULL;
    size_t long_len = 0;
    int long_err = kanti_say(text, 0, &longer, &long_len);
    uint32_t long_sum = long_err == KANTI_OK ? fnv1a_pcm(longer, long_len, 2166136261u) : 0;
    kanti_free(longer);
    if (long_len != 2636160u || long_sum != 466356988u) {
        fprintf(stderr, "FAIL long text: err=%d len=%zu hash=%u\n", long_err, long_len, long_sum);
        return 1;
    }

    /* Thread safety test: two concurrent callers */
    thread_job j1 = { s1, exp_n1, exp_h1, 0 };
    thread_job j2 = { s2, exp_n2, exp_h2, 0 };
    pthread_t t1, t2;
    if (pthread_create(&t1, NULL, thread_worker, &j1) != 0 ||
        pthread_create(&t2, NULL, thread_worker, &j2) != 0) {
        fprintf(stderr, "FAIL: pthread_create failed\n");
        return 1;
    }
    pthread_join(t1, NULL);
    pthread_join(t2, NULL);
    if (!j1.ok || !j2.ok) {
        fprintf(stderr, "FAIL: concurrent kanti_say mismatch (%d, %d)\n", j1.ok, j2.ok);
        return 1;
    }

    printf("libkanti: %d of %d sentences match sample for sample (stream, say, wav, threads, long text, errors)\n", count, count);
    return 0;
}

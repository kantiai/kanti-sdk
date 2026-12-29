/*
 * sd_kanti: Speech Dispatcher output module for Kanti Tiny (24 kHz mono English TTS).
 * Implements the Speech Dispatcher SSIP output module protocol over stdin/stdout.
 *
 * Design highlights for screen readers (Orca, Speakup, Emacspeak):
 * - Dedicated synthesis worker thread so stdin stays responsive to STOP and PAUSE.
 * - Direct pipe() + fork() + execvp() audio sink (no shell per utterance) with immediate
 *   SIGTERM preemption of PipeWire/PulseAudio/ALSA playback buffers on STOP/PAUSE.
 * - SSML tag stripping, XML entity decoding, and <mark name="..."/> index mark reporting
 *   (700-<name> / 700 INDEX MARK) for say-all cursor tracking.
 * - Config file support (argv[1] kanti.conf) and bit-exact 24 kHz pass-through at default
 *   rate=0, volume=100.
 */
#define _POSIX_C_SOURCE 200809L

#include "kanti.h"

#include <ctype.h>
#include <errno.h>
#include <pthread.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/types.h>
#include <sys/wait.h>
#include <unistd.h>

typedef enum {
    AUDIO_NONE = 0,
    AUDIO_PIPEWIRE,
    AUDIO_PULSE,
    AUDIO_ALSA
} audio_backend;

typedef struct {
    int rate;    /* -100 .. 100 (0 = 1.0x bit-exact) */
    int pitch;   /* -100 .. 100 */
    int volume;  /* -100 .. 100 (100 = 1.0x bit-exact) */
    uint32_t seed;
    char audio_method[64];
    char alsa_device[128];
} sd_settings;

typedef struct {
    pthread_mutex_t mu;
    pthread_cond_t cv;
    int has_job;
    int quit;
    volatile sig_atomic_t stop_flag;
    volatile sig_atomic_t pause_flag;
    char *pending_text;
    int pending_is_key;
    sd_settings settings;
    audio_backend resolved_backend;
    int backend_resolved;
    pid_t active_audio_pid;
    const char *pcm_out_path;
} sd_state;

static sd_state g_sd;
static pthread_mutex_t g_stdout_mu = PTHREAD_MUTEX_INITIALIZER;

static void sd_reply(const char *line) {
    pthread_mutex_lock(&g_stdout_mu);
    fputs(line, stdout);
    fputc('\n', stdout);
    fflush(stdout);
    pthread_mutex_unlock(&g_stdout_mu);
}

static void sd_reply_mark(const char *name) {
    pthread_mutex_lock(&g_stdout_mu);
    fprintf(stdout, "700-%s\n700 INDEX MARK\n", name);
    fflush(stdout);
    pthread_mutex_unlock(&g_stdout_mu);
}

/* Search PATH for an executable without spawning a shell. */
static int exe_in_path(const char *exe) {
    const char *path_env = getenv("PATH");
    if (!path_env || !*path_env) return 0;
    size_t elen = strlen(exe);
    const char *p = path_env;
    while (*p) {
        const char *colon = strchr(p, ':');
        size_t dlen = colon ? (size_t)(colon - p) : strlen(p);
        if (dlen > 0) {
            char *full = (char *)malloc(dlen + 1 + elen + 1);
            if (full) {
                memcpy(full, p, dlen);
                full[dlen] = '/';
                memcpy(full + dlen + 1, exe, elen + 1);
                int ok = (access(full, X_OK) == 0);
                free(full);
                if (ok) return 1;
            }
        }
        if (!colon) break;
        p = colon + 1;
    }
    return 0;
}

static audio_backend resolve_audio_backend_locked(sd_state *sd) {
    const char *m = sd->settings.audio_method;
    if (strcmp(m, "pipewire") == 0) return AUDIO_PIPEWIRE;
    if (strcmp(m, "pulse") == 0 || strcmp(m, "pulseaudio") == 0) return AUDIO_PULSE;
    if (strcmp(m, "alsa") == 0) return AUDIO_ALSA;
    if (sd->backend_resolved) return sd->resolved_backend;
    if (exe_in_path("pw-cat")) {
        sd->resolved_backend = AUDIO_PIPEWIRE;
    } else if (exe_in_path("paplay")) {
        sd->resolved_backend = AUDIO_PULSE;
    } else if (exe_in_path("aplay")) {
        sd->resolved_backend = AUDIO_ALSA;
    } else {
        sd->resolved_backend = AUDIO_NONE;
    }
    sd->backend_resolved = 1;
    return sd->resolved_backend;
}

static void kill_active_audio(sd_state *sd) {
    pthread_mutex_lock(&sd->mu);
    pid_t pid = sd->active_audio_pid;
    pthread_mutex_unlock(&sd->mu);
    if (pid > 0) {
        kill(pid, SIGTERM);
    }
}

typedef struct {
    FILE *fp;
    pid_t pid;
    int is_file;
} audio_sink;

static audio_sink open_audio_sink(sd_state *sd) {
    audio_sink sink;
    sink.fp = NULL;
    sink.pid = -1;
    sink.is_file = 0;

    if (sd->pcm_out_path && sd->pcm_out_path[0]) {
        sink.fp = fopen(sd->pcm_out_path, "ab");
        sink.is_file = 1;
        return sink;
    }

    pthread_mutex_lock(&sd->mu);
    audio_backend be = resolve_audio_backend_locked(sd);
    char alsa_dev[128];
    snprintf(alsa_dev, sizeof alsa_dev, "%s", sd->settings.alsa_device);
    pthread_mutex_unlock(&sd->mu);

    if (be == AUDIO_NONE) return sink;

    int fds[2];
    if (pipe(fds) != 0) return sink;

    pid_t pid = fork();
    if (pid < 0) {
        close(fds[0]);
        close(fds[1]);
        return sink;
    }
    if (pid == 0) {
        /* Child: connect stdin to pipe read end and exec audio player directly */
        dup2(fds[0], STDIN_FILENO);
        close(fds[0]);
        close(fds[1]);
        if (be == AUDIO_PIPEWIRE) {
            char *argv[] = {
                "pw-cat", "--playback", "--raw",
                "--rate", "24000", "--channels", "1", "--format", "s16", "-", NULL
            };
            execvp("pw-cat", argv);
        } else if (be == AUDIO_PULSE) {
            char *argv[] = {
                "paplay", "--raw", "--rate=24000", "--channels=1", "--format=s16le", NULL
            };
            execvp("paplay", argv);
        } else if (be == AUDIO_ALSA) {
            if (alsa_dev[0]) {
                char *argv[] = {
                    "aplay", "-q", "-D", alsa_dev, "-t", "raw",
                    "-r", "24000", "-c", "1", "-f", "S16_LE", NULL
                };
                execvp("aplay", argv);
            } else {
                char *argv[] = {
                    "aplay", "-q", "-t", "raw",
                    "-r", "24000", "-c", "1", "-f", "S16_LE", NULL
                };
                execvp("aplay", argv);
            }
        }
        _exit(127);
    }

    close(fds[0]);
    sink.fp = fdopen(fds[1], "wb");
    if (!sink.fp) {
        close(fds[1]);
        kill(pid, SIGTERM);
        waitpid(pid, NULL, 0);
        return sink;
    }
    sink.pid = pid;
    pthread_mutex_lock(&sd->mu);
    sd->active_audio_pid = pid;
    pthread_mutex_unlock(&sd->mu);
    return sink;
}

static void close_audio_sink(sd_state *sd, audio_sink *sink, int abort_now) {
    if (!sink) return;
    if (sink->is_file) {
        if (sink->fp) {
            fflush(sink->fp);
            fclose(sink->fp);
            sink->fp = NULL;
        }
        return;
    }
    if (sink->fp) {
        if (!abort_now) fflush(sink->fp);
        fclose(sink->fp);
        sink->fp = NULL;
    }
    if (sink->pid > 0) {
        if (abort_now) {
            kill(sink->pid, SIGTERM);
        }
        int status = 0;
        while (waitpid(sink->pid, &status, 0) < 0 && errno == EINTR) {}
        pthread_mutex_lock(&sd->mu);
        if (sd->active_audio_pid == sink->pid) {
            sd->active_audio_pid = -1;
        }
        pthread_mutex_unlock(&sd->mu);
        sink->pid = -1;
    }
}

/* Parsed segment of SSML input: either spoken plain text or an index mark name. */
typedef struct {
    int is_mark;
    char *text;
} ssml_seg;

typedef struct {
    ssml_seg *items;
    size_t len;
    size_t cap;
} ssml_plan;

static void plan_free(ssml_plan *plan) {
    for (size_t i = 0; i < plan->len; i++) free(plan->items[i].text);
    free(plan->items);
    plan->items = NULL;
    plan->len = 0;
    plan->cap = 0;
}

static int plan_push(ssml_plan *plan, int is_mark, const char *s, size_t n) {
    if (n == 0) return 0;
    if (!is_mark) {
        /* Skip whitespace-only segments */
        size_t i = 0;
        while (i < n && isspace((unsigned char)s[i])) i++;
        if (i == n) return 0;
    }
    if (plan->len == plan->cap) {
        size_t next = plan->cap ? plan->cap * 2u : 8u;
        ssml_seg *ni = (ssml_seg *)realloc(plan->items, next * sizeof(ssml_seg));
        if (!ni) return -1;
        plan->items = ni;
        plan->cap = next;
    }
    char *copy = (char *)malloc(n + 1);
    if (!copy) return -1;
    memcpy(copy, s, n);
    copy[n] = '\0';
    plan->items[plan->len].is_mark = is_mark;
    plan->items[plan->len].text = copy;
    plan->len++;
    return 0;
}

/* Parse SSML into ordered plain-text segments and <mark name="..."/> index marks. */
static int parse_ssml(const char *src, int expand_key_underscores, ssml_plan *plan) {
    memset(plan, 0, sizeof *plan);
    size_t n = strlen(src);
    char *buf = (char *)malloc(n + 2);
    if (!buf) return -1;
    size_t out = 0;

    for (size_t i = 0; i < n; i++) {
        if (src[i] == '<') {
            const char *tag_start = src + i + 1;
            const char *tag_end = strchr(tag_start, '>');
            if (!tag_end) break;

            /* Detect <mark name="..."/> */
            const char *t = tag_start;
            while (t < tag_end && isspace((unsigned char)*t)) t++;
            if ((size_t)(tag_end - t) >= 4 &&
                (t[0] == 'm' || t[0] == 'M') &&
                (t[1] == 'a' || t[1] == 'A') &&
                (t[2] == 'r' || t[2] == 'R') &&
                (t[3] == 'k' || t[3] == 'K') &&
                (t + 4 == tag_end || isspace((unsigned char)t[4]) || t[4] == '/')) {
                const char *np = strstr(t + 4, "name=");
                if (np && np < tag_end) {
                    np += 5;
                    char q = 0;
                    if (np < tag_end && (*np == '"' || *np == '\'')) {
                        q = *np++;
                        const char *ne = np;
                        while (ne < tag_end && *ne != q) ne++;
                        if (ne > np && ne < tag_end) {
                            if (out > 0) {
                                if (plan_push(plan, 0, buf, out) != 0) { free(buf); plan_free(plan); return -1; }
                                out = 0;
                            }
                            if (plan_push(plan, 1, np, (size_t)(ne - np)) != 0) { free(buf); plan_free(plan); return -1; }
                        }
                    }
                }
            } else if (out > 0 && buf[out - 1] != ' ') {
                buf[out++] = ' ';
            }
            i = (size_t)(tag_end - src);
            continue;
        }
        if (src[i] == '&') {
            if (strncmp(src + i, "&amp;", 5) == 0)  { buf[out++] = '&';  i += 4; continue; }
            if (strncmp(src + i, "&lt;", 4) == 0)   { buf[out++] = '<';  i += 3; continue; }
            if (strncmp(src + i, "&gt;", 4) == 0)   { buf[out++] = '>';  i += 3; continue; }
            if (strncmp(src + i, "&quot;", 6) == 0) { buf[out++] = '"';  i += 5; continue; }
            if (strncmp(src + i, "&apos;", 6) == 0) { buf[out++] = '\''; i += 5; continue; }
        }
        if (expand_key_underscores && src[i] == '_') {
            buf[out++] = ' ';
        } else {
            buf[out++] = src[i];
        }
    }
    if (out > 0) {
        if (plan_push(plan, 0, buf, out) != 0) { free(buf); plan_free(plan); return -1; }
    }
    free(buf);
    return 0;
}

typedef struct {
    FILE *sink;
    sd_state *sd;
    int volume;
    int rate;
    double phase;
    int16_t prev_sample;
    int has_prev;
} speak_ctx;

static void write_le16_samples(FILE *fp, const int16_t *pcm, size_t n) {
    uint8_t buf[KANTI_HOP * 2];
    size_t i = 0;
    while (i < n) {
        size_t chunk = (n - i > KANTI_HOP) ? KANTI_HOP : (n - i);
        for (size_t j = 0; j < chunk; j++) {
            uint16_t v = (uint16_t)pcm[i + j];
            buf[j * 2] = (uint8_t)(v & 0xFFu);
            buf[j * 2 + 1] = (uint8_t)(v >> 8);
        }
        if (fwrite(buf, 1, chunk * 2, fp) != chunk * 2) {
            break;
        }
        i += chunk;
    }
}

static int sd_stream_cb(const int16_t *pcm, size_t count, void *user) {
    speak_ctx *ctx = (speak_ctx *)user;
    if (ctx->sd->stop_flag || ctx->sd->pause_flag) {
        return 1; /* Abort kanti_stream within 8 ms */
    }
    if (!ctx->sink || count == 0) return 0;

    /* Default settings (rate=0, volume=100): bit-exact 24 kHz pass-through */
    if (ctx->rate == 0 && ctx->volume == 100) {
        write_le16_samples(ctx->sink, pcm, count);
        return 0;
    }

    /* Rate/volume adjusted output with click-free hop-boundary linear interpolation */
    double gain = (double)(ctx->volume + 100) / 200.0;
    if (gain < 0.0) gain = 0.0;
    if (gain > 1.0) gain = 1.0;

    /* Map Speech Dispatcher rate [-100..100] to speed [0.5x..2.0x] */
    double speed = (ctx->rate >= 0)
        ? (1.0 + (double)ctx->rate / 100.0)
        : (1.0 + (double)ctx->rate / 200.0);
    if (speed < 0.5) speed = 0.5;
    if (speed > 2.0) speed = 2.0;

    int16_t out[KANTI_HOP * 2];
    size_t out_n = 0;

    /* Handle fractional phase carried across the previous hop boundary (-1 < phase < 0) */
    while (ctx->phase < 0.0) {
        double frac = ctx->phase + 1.0;
        double s0 = ctx->has_prev ? (double)ctx->prev_sample : (double)pcm[0];
        double s1 = (double)pcm[0];
        double val = (s0 + (s1 - s0) * frac) * gain;
        if (val > 32767.0) val = 32767.0;
        if (val < -32768.0) val = -32768.0;
        out[out_n++] = (int16_t)val;
        if (out_n == sizeof(out) / sizeof(out[0])) {
            write_le16_samples(ctx->sink, out, out_n);
            out_n = 0;
        }
        ctx->phase += speed;
    }

    /* Interpolate strictly inside [0, count - 1); defer the last interval to next hop */
    double limit = (double)(count > 1 ? count - 1 : 0);
    while (ctx->phase < limit) {
        size_t idx = (size_t)ctx->phase;
        double frac = ctx->phase - (double)idx;
        double s0 = (double)pcm[idx];
        double s1 = (double)pcm[idx + 1];
        double val = (s0 + (s1 - s0) * frac) * gain;
        if (val > 32767.0) val = 32767.0;
        if (val < -32768.0) val = -32768.0;
        out[out_n++] = (int16_t)val;
        if (out_n == sizeof(out) / sizeof(out[0])) {
            write_le16_samples(ctx->sink, out, out_n);
            out_n = 0;
        }
        ctx->phase += speed;
    }
    if (out_n > 0) write_le16_samples(ctx->sink, out, out_n);
    ctx->phase -= (double)count;
    ctx->prev_sample = pcm[count - 1];
    ctx->has_prev = 1;
    return 0;
}

static void *worker_main(void *arg) {
    sd_state *sd = (sd_state *)arg;
    for (;;) {
        pthread_mutex_lock(&sd->mu);
        while (!sd->has_job && !sd->quit) {
            pthread_cond_wait(&sd->cv, &sd->mu);
        }
        if (sd->quit && !sd->has_job) {
            pthread_mutex_unlock(&sd->mu);
            break;
        }
        char *raw_text = sd->pending_text;
        int is_key = sd->pending_is_key;
        sd->pending_text = NULL;
        sd->pending_is_key = 0;
        sd->has_job = 0;
        sd->stop_flag = 0;
        sd->pause_flag = 0;
        int vol = sd->settings.volume;
        int rate = sd->settings.rate;
        uint32_t seed = sd->settings.seed;
        pthread_mutex_unlock(&sd->mu);

        if (!raw_text) continue;

        ssml_plan plan;
        int parsed = parse_ssml(raw_text, is_key, &plan);
        free(raw_text);
        if (parsed != 0) continue;

        sd_reply("701 BEGIN");
        audio_sink sink = open_audio_sink(sd);
        speak_ctx ctx;
        memset(&ctx, 0, sizeof ctx);
        ctx.sink = sink.fp;
        ctx.sd = sd;
        ctx.volume = vol;
        ctx.rate = rate;

        for (size_t i = 0; i < plan.len; i++) {
            if (sd->stop_flag || sd->pause_flag) break;
            if (plan.items[i].is_mark) {
                if (sink.fp) fflush(sink.fp);
                sd_reply_mark(plan.items[i].text);
            } else {
                (void)kanti_stream(plan.items[i].text, seed, sd_stream_cb, &ctx);
            }
        }

        int aborted = (sd->stop_flag || sd->pause_flag) ? 1 : 0;
        close_audio_sink(sd, &sink, aborted);
        plan_free(&plan);

        if (sd->stop_flag) {
            sd_reply("703 STOP");
        } else if (sd->pause_flag) {
            sd_reply("704 PAUSE");
        } else {
            sd_reply("702 END");
        }
    }
    return NULL;
}

/* Read optional kanti.conf key/value settings passed by Speech Dispatcher as argv[1]. */
static void load_config_file(const char *path, sd_state *sd) {
    FILE *fp = fopen(path, "r");
    if (!fp) return;
    char line[512];
    while (fgets(line, sizeof line, fp)) {
        char *p = line;
        while (*p && isspace((unsigned char)*p)) p++;
        if (*p == '\0' || *p == '#') continue;
        char key[64] = {0}, val[128] = {0};
        if (sscanf(p, "%63s %127s", key, val) != 2) continue;
        size_t vl = strlen(val);
        if (vl >= 2 && val[0] == '"' && val[vl - 1] == '"') {
            val[vl - 1] = '\0';
            memmove(val, val + 1, vl - 1);
        }
        if (strcmp(key, "DefaultRate") == 0) {
            sd->settings.rate = atoi(val);
        } else if (strcmp(key, "DefaultPitch") == 0) {
            sd->settings.pitch = atoi(val);
        } else if (strcmp(key, "DefaultVolume") == 0) {
            sd->settings.volume = atoi(val);
        } else if (strcmp(key, "AudioOutputMethod") == 0) {
            snprintf(sd->settings.audio_method, sizeof sd->settings.audio_method, "%s", val);
            sd->backend_resolved = 0;
        } else if (strcmp(key, "AudioALSADevice") == 0) {
            snprintf(sd->settings.alsa_device, sizeof sd->settings.alsa_device, "%s", val);
        } else if (strcmp(key, "KantiSeed") == 0) {
            sd->settings.seed = (uint32_t)strtoul(val, NULL, 0);
        }
    }
    fclose(fp);
}

/* Read SSIP multi-line block terminated by a single "." line. */
static char *read_data_block(FILE *in) {
    size_t cap = 256;
    size_t len = 0;
    char *buf = (char *)malloc(cap);
    if (!buf) return NULL;
    buf[0] = '\0';

    char line[4096];
    while (fgets(line, sizeof line, in)) {
        size_t l = strlen(line);
        while (l > 0 && (line[l - 1] == '\n' || line[l - 1] == '\r')) line[--l] = '\0';
        if (strcmp(line, ".") == 0) break;

        const char *src = line;
        if (src[0] == '.' && src[1] == '.') src++; /* SSIP dot unescaping */
        size_t add = strlen(src);
        if (len + add + 2 >= cap) {
            while (len + add + 2 >= cap) cap *= 2;
            char *nb = (char *)realloc(buf, cap);
            if (!nb) { free(buf); return NULL; }
            buf = nb;
        }
        if (len > 0) buf[len++] = ' ';
        memcpy(buf + len, src, add);
        len += add;
        buf[len] = '\0';
    }
    return buf;
}

static void read_kv_block(FILE *in, sd_state *sd) {
    char line[1024];
    while (fgets(line, sizeof line, in)) {
        size_t l = strlen(line);
        while (l > 0 && (line[l - 1] == '\n' || line[l - 1] == '\r')) line[--l] = '\0';
        if (strcmp(line, ".") == 0) break;
        char *eq = strchr(line, '=');
        if (!eq) continue;
        *eq = '\0';
        const char *k = line;
        const char *v = eq + 1;
        pthread_mutex_lock(&sd->mu);
        if (strcmp(k, "rate") == 0) {
            sd->settings.rate = atoi(v);
        } else if (strcmp(k, "pitch") == 0) {
            sd->settings.pitch = atoi(v);
        } else if (strcmp(k, "volume") == 0) {
            sd->settings.volume = atoi(v);
        } else if (strcmp(k, "audio_output_method") == 0) {
            snprintf(sd->settings.audio_method, sizeof sd->settings.audio_method, "%s", v);
            sd->backend_resolved = 0;
        } else if (strcmp(k, "audio_alsa_device") == 0) {
            snprintf(sd->settings.alsa_device, sizeof sd->settings.alsa_device, "%s", v);
        }
        pthread_mutex_unlock(&sd->mu);
    }
}

static void enqueue_speech(sd_state *sd, char *text, int is_key) {
    pthread_mutex_lock(&sd->mu);
    free(sd->pending_text);
    sd->pending_text = text;
    sd->pending_is_key = is_key;
    sd->has_job = 1;
    pthread_cond_signal(&sd->cv);
    pthread_mutex_unlock(&sd->mu);
}

int main(int argc, char **argv) {
    signal(SIGPIPE, SIG_IGN);

    memset(&g_sd, 0, sizeof g_sd);
    pthread_mutex_init(&g_sd.mu, NULL);
    pthread_cond_init(&g_sd.cv, NULL);
    g_sd.settings.rate = 0;
    g_sd.settings.pitch = 0;
    g_sd.settings.volume = 100;
    g_sd.settings.seed = 0;
    g_sd.active_audio_pid = -1;
    snprintf(g_sd.settings.audio_method, sizeof g_sd.settings.audio_method, "auto");
    g_sd.pcm_out_path = getenv("KANTI_SD_PCM_OUT");

    if (argc >= 2 && argv[1][0] != '\0') {
        load_config_file(argv[1], &g_sd);
    }

    pthread_t worker;
    if (pthread_create(&worker, NULL, worker_main, &g_sd) != 0) {
        fprintf(stderr, "sd_kanti: failed to start worker thread\n");
        return 1;
    }

    char cmd[1024];
    while (fgets(cmd, sizeof cmd, stdin)) {
        size_t l = strlen(cmd);
        while (l > 0 && (cmd[l - 1] == '\n' || cmd[l - 1] == '\r')) cmd[--l] = '\0';
        if (l == 0) continue;

        if (strcmp(cmd, "INIT") == 0) {
            kanti_init();
            pthread_mutex_lock(&g_sd.mu);
            (void)resolve_audio_backend_locked(&g_sd);
            pthread_mutex_unlock(&g_sd.mu);
            sd_reply("299-Kanti Tiny initialized");
            sd_reply("200 OK INIT");
        } else if (strcmp(cmd, "SPEAK") == 0 || strcmp(cmd, "CHAR") == 0 || strcmp(cmd, "KEY") == 0) {
            int is_key = (strcmp(cmd, "KEY") == 0);
            sd_reply("200 OK RECEIVING DATA");
            char *text = read_data_block(stdin);
            if (text && text[0]) {
                enqueue_speech(&g_sd, text, is_key);
            } else {
                free(text);
                sd_reply("701 BEGIN");
                sd_reply("702 END");
            }
        } else if (strcmp(cmd, "SOUND_ICON") == 0) {
            sd_reply("200 OK RECEIVING DATA");
            char *icon = read_data_block(stdin);
            free(icon);
            sd_reply("701 BEGIN");
            sd_reply("702 END");
        } else if (strcmp(cmd, "SET") == 0) {
            sd_reply("203 OK RECEIVING SETTINGS");
            read_kv_block(stdin, &g_sd);
            sd_reply("203 OK SETTINGS RECEIVED");
        } else if (strcmp(cmd, "AUDIO") == 0) {
            sd_reply("207 OK RECEIVING AUDIO SETTINGS");
            read_kv_block(stdin, &g_sd);
            sd_reply("203 OK AUDIO INITIALIZED");
        } else if (strcmp(cmd, "LOGLEVEL") == 0) {
            sd_reply("207 OK RECEIVING LOGLEVEL SETTINGS");
            read_kv_block(stdin, &g_sd);
            sd_reply("203 OK LOGLEVEL SET");
        } else if (strcmp(cmd, "LIST VOICES") == 0) {
            sd_reply("200-kanti-tiny\ten\tnone");
            sd_reply("200 OK VOICE LIST SENT");
        } else if (strcmp(cmd, "STOP") == 0) {
            g_sd.stop_flag = 1;
            kill_active_audio(&g_sd);
        } else if (strcmp(cmd, "PAUSE") == 0) {
            g_sd.pause_flag = 1;
            kill_active_audio(&g_sd);
        } else if (strcmp(cmd, "QUIT") == 0) {
            g_sd.stop_flag = 1;
            kill_active_audio(&g_sd);
            pthread_mutex_lock(&g_sd.mu);
            g_sd.quit = 1;
            pthread_cond_signal(&g_sd.cv);
            pthread_mutex_unlock(&g_sd.mu);
            pthread_join(worker, NULL);
            sd_reply("210 OK QUIT");
            return 0;
        } else {
            sd_reply("300 ERR UNKNOWN COMMAND");
        }
    }

    g_sd.stop_flag = 1;
    kill_active_audio(&g_sd);
    pthread_mutex_lock(&g_sd.mu);
    g_sd.quit = 1;
    pthread_cond_signal(&g_sd.cv);
    pthread_mutex_unlock(&g_sd.mu);
    pthread_join(worker, NULL);
    return 0;
}

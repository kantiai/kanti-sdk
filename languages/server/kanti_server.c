/*
 * kanti-server: tiny local HTTP/1.1 speech server for Kanti Tiny.
 * OpenAI-compatible POST /v1/audio/speech (WAV and streaming PCM), binds to 127.0.0.1:8080 by default.
 * Pure C99 + POSIX sockets, zero external dependencies.
 */
#define _POSIX_C_SOURCE 200809L

#include "kanti.h"
#include "page.h"

#include <arpa/inet.h>
#include <errno.h>
#include <netinet/in.h>
#include <signal.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include <sys/socket.h>
#include <sys/time.h>
#include <sys/types.h>
#include <unistd.h>

static volatile sig_atomic_t g_stop = 0;

static void handle_sig(int sig) {
    (void)sig;
    g_stop = 1;
}

static int send_all(int fd, const void *buf, size_t len) {
    const uint8_t *p = (const uint8_t *)buf;
    size_t sent = 0;
    while (sent < len) {
        ssize_t n = send(fd, p + sent, len - sent, 0);
        if (n < 0) {
            if (errno == EINTR) continue;
            return -1;
        }
        if (n == 0) return -1;
        sent += (size_t)n;
    }
    return 0;
}

static void send_json(int fd, int status, const char *reason, const char *json) {
    char hdr[512];
    size_t blen = strlen(json);
    int hlen = snprintf(hdr, sizeof hdr,
        "HTTP/1.1 %d %s\r\n"
        "Content-Type: application/json\r\n"
        "Content-Length: %zu\r\n"
        "Connection: close\r\n"
        "\r\n",
        status, reason, blen);
    if (hlen > 0) {
        send_all(fd, hdr, (size_t)hlen);
        send_all(fd, json, blen);
    }
}

/* Minimal JSON parser helpers for flat / audio speech request payloads. */
static const char *skip_ws(const char *p, const char *end) {
    while (p < end && (*p == ' ' || *p == '\t' || *p == '\r' || *p == '\n')) p++;
    return p;
}

static int hex_val(char c) {
    if (c >= '0' && c <= '9') return c - '0';
    if (c >= 'a' && c <= 'f') return 10 + (c - 'a');
    if (c >= 'A' && c <= 'F') return 10 + (c - 'A');
    return -1;
}

static const char *parse_json_string(const char *p, const char *end, char **out) {
    if (p >= end || *p != '"') return NULL;
    p++;
    size_t cap = 64;
    size_t len = 0;
    char *buf = (char *)malloc(cap);
    if (!buf) return NULL;

    while (p < end && *p != '"') {
        if (len + 8 >= cap) {
            cap *= 2;
            char *nb = (char *)realloc(buf, cap);
            if (!nb) { free(buf); return NULL; }
            buf = nb;
        }
        if (*p == '\\') {
            p++;
            if (p >= end) { free(buf); return NULL; }
            switch (*p) {
                case '"':  buf[len++] = '"'; p++; break;
                case '\\': buf[len++] = '\\'; p++; break;
                case '/':  buf[len++] = '/'; p++; break;
                case 'b':  buf[len++] = '\b'; p++; break;
                case 'f':  buf[len++] = '\f'; p++; break;
                case 'n':  buf[len++] = '\n'; p++; break;
                case 'r':  buf[len++] = '\r'; p++; break;
                case 't':  buf[len++] = '\t'; p++; break;
                case 'u': {
                    if (p + 4 >= end) { free(buf); return NULL; }
                    int h0 = hex_val(p[1]), h1 = hex_val(p[2]), h2 = hex_val(p[3]), h3 = hex_val(p[4]);
                    if (h0 < 0 || h1 < 0 || h2 < 0 || h3 < 0) { free(buf); return NULL; }
                    unsigned cp = (unsigned)((h0 << 12) | (h1 << 8) | (h2 << 4) | h3);
                    p += 5;
                    if (cp < 0x80u) {
                        buf[len++] = (char)cp;
                    } else if (cp < 0x800u) {
                        buf[len++] = (char)(0xC0u | (cp >> 6));
                        buf[len++] = (char)(0x80u | (cp & 0x3Fu));
                    } else {
                        buf[len++] = (char)(0xE0u | (cp >> 12));
                        buf[len++] = (char)(0x80u | ((cp >> 6) & 0x3Fu));
                        buf[len++] = (char)(0x80u | (cp & 0x3Fu));
                    }
                    break;
                }
                default:
                    free(buf);
                    return NULL;
            }
        } else {
            buf[len++] = *p++;
        }
    }
    if (p >= end || *p != '"') { free(buf); return NULL; }
    buf[len] = '\0';
    *out = buf;
    return p + 1;
}

static const char *skip_json_value(const char *p, const char *end) {
    p = skip_ws(p, end);
    if (p >= end) return NULL;
    if (*p == '"') {
        char *tmp = NULL;
        p = parse_json_string(p, end, &tmp);
        free(tmp);
        return p;
    }
    if (*p == '{' || *p == '[') {
        char open = *p, close = (open == '{') ? '}' : ']';
        int depth = 1;
        p++;
        while (p < end && depth > 0) {
            if (*p == '"') {
                char *tmp = NULL;
                p = parse_json_string(p, end, &tmp);
                free(tmp);
                if (!p) return NULL;
            } else {
                if (*p == open) depth++;
                else if (*p == close) depth--;
                p++;
            }
        }
        return depth == 0 ? p : NULL;
    }
    while (p < end && *p != ',' && *p != '}' && *p != ']' && *p != ' ' && *p != '\t' && *p != '\r' && *p != '\n') {
        p++;
    }
    return p;
}

typedef struct {
    char *input;
    char *format;
    int stream;
    uint32_t seed;
} speech_req;

static int parse_speech_json(const char *body, size_t len, speech_req *req) {
    memset(req, 0, sizeof *req);
    const char *p = skip_ws(body, body + len);
    const char *end = body + len;
    if (p >= end || *p != '{') return -1;
    p++;

    while (p < end) {
        p = skip_ws(p, end);
        if (p < end && *p == '}') return 0;
        char *key = NULL;
        p = parse_json_string(p, end, &key);
        if (!p) return -1;
        p = skip_ws(p, end);
        if (p >= end || *p != ':') { free(key); return -1; }
        p = skip_ws(p + 1, end);

        if (strcmp(key, "input") == 0) {
            free(req->input);
            req->input = NULL;
            p = parse_json_string(p, end, &req->input);
        } else if (strcmp(key, "response_format") == 0) {
            free(req->format);
            req->format = NULL;
            p = parse_json_string(p, end, &req->format);
        } else if (strcmp(key, "stream") == 0) {
            if (p + 4 <= end && strncmp(p, "true", 4) == 0) {
                req->stream = 1;
                p += 4;
            } else if (p + 5 <= end && strncmp(p, "false", 5) == 0) {
                req->stream = 0;
                p += 5;
            } else {
                free(key);
                return -1;
            }
        } else if (strcmp(key, "seed") == 0) {
            char *ep = NULL;
            unsigned long v = strtoul(p, &ep, 10);
            if (ep == p) { free(key); return -1; }
            req->seed = (uint32_t)v;
            p = ep;
        } else {
            p = skip_json_value(p, end);
        }
        free(key);
        if (!p) return -1;

        p = skip_ws(p, end);
        if (p < end && *p == ',') { p++; continue; }
        if (p < end && *p == '}') return 0;
        return -1;
    }
    return -1;
}

typedef struct {
    int fd;
    int headers_sent;
    int io_err;
} chunked_ctx;

static int stream_pcm_chunk(const int16_t *pcm, size_t count, void *user) {
    chunked_ctx *ctx = (chunked_ctx *)user;
    if (!ctx->headers_sent) {
        const char *hdr =
            "HTTP/1.1 200 OK\r\n"
            "Content-Type: audio/pcm; rate=24000; channels=1; format=s16le\r\n"
            "Transfer-Encoding: chunked\r\n"
            "X-Kanti-Sample-Rate: 24000\r\n"
            "Connection: close\r\n"
            "\r\n";
        if (send_all(ctx->fd, hdr, strlen(hdr)) != 0) {
            ctx->io_err = 1;
            return 1;
        }
        ctx->headers_sent = 1;
    }

    size_t nbytes = count * 2u;
    uint8_t le_buf[KANTI_HOP * 2];
    if (nbytes > sizeof le_buf) {
        /* Fallback for unexpected chunk size */
        uint8_t *dyn = (uint8_t *)malloc(nbytes);
        if (!dyn) { ctx->io_err = 1; return 1; }
        for (size_t i = 0; i < count; i++) {
            uint16_t v = (uint16_t)pcm[i];
            dyn[i * 2] = (uint8_t)(v & 0xFFu);
            dyn[i * 2 + 1] = (uint8_t)(v >> 8);
        }
        char chdr[32];
        int clen = snprintf(chdr, sizeof chdr, "%zx\r\n", nbytes);
        int fail = send_all(ctx->fd, chdr, (size_t)clen) != 0 ||
                   send_all(ctx->fd, dyn, nbytes) != 0 ||
                   send_all(ctx->fd, "\r\n", 2) != 0;
        free(dyn);
        if (fail) { ctx->io_err = 1; return 1; }
        return 0;
    }

    for (size_t i = 0; i < count; i++) {
        uint16_t v = (uint16_t)pcm[i];
        le_buf[i * 2] = (uint8_t)(v & 0xFFu);
        le_buf[i * 2 + 1] = (uint8_t)(v >> 8);
    }
    char chdr[32];
    int clen = snprintf(chdr, sizeof chdr, "%zx\r\n", nbytes);
    if (send_all(ctx->fd, chdr, (size_t)clen) != 0 ||
        send_all(ctx->fd, le_buf, nbytes) != 0 ||
        send_all(ctx->fd, "\r\n", 2) != 0) {
        ctx->io_err = 1;
        return 1;
    }
    return 0;
}

static void handle_client(int fd) {
    size_t cap = 8192;
    size_t len = 0;
    char *buf = (char *)malloc(cap);
    if (!buf) return;

    char *hdr_end = NULL;
    while (!hdr_end) {
        if (len + 1 >= cap) {
            if (cap >= 65536) { send_json(fd, 431, "Request Header Fields Too Large", "{\"error\":\"headers too large\"}"); free(buf); return; }
            cap *= 2;
            char *nb = (char *)realloc(buf, cap);
            if (!nb) { free(buf); return; }
            buf = nb;
        }
        ssize_t n = recv(fd, buf + len, cap - len - 1, 0);
        if (n <= 0) { free(buf); return; }
        len += (size_t)n;
        buf[len] = '\0';
        hdr_end = strstr(buf, "\r\n\r\n");
    }

    size_t hdr_len = (size_t)(hdr_end - buf) + 4u;

    /* Parse request line */
    char method[16] = {0}, path[256] = {0};
    if (sscanf(buf, "%15s %255s", method, path) != 2) {
        send_json(fd, 400, "Bad Request", "{\"error\":\"malformed request line\"}");
        free(buf);
        return;
    }

    /* Strip query string from path */
    char *q = strchr(path, '?');
    if (q) *q = '\0';

    /* Find Content-Length */
    size_t content_length = 0;
    const char *p = buf;
    while (p < hdr_end) {
        const char *eol = strstr(p, "\r\n");
        if (!eol) break;
        if (strncasecmp(p, "Content-Length:", 15) == 0) {
            content_length = (size_t)strtoull(p + 15, NULL, 10);
        }
        p = eol + 2;
    }

    if (content_length > 1024u * 1024u) {
        send_json(fd, 413, "Payload Too Large", "{\"error\":\"request body exceeds 1 MiB\"}");
        free(buf);
        return;
    }

    /* Read remainder of body */
    size_t total_needed = hdr_len + content_length;
    if (total_needed + 1 > cap) {
        char *nb = (char *)realloc(buf, total_needed + 1);
        if (!nb) { free(buf); return; }
        buf = nb;
        cap = total_needed + 1;
    }
    while (len < total_needed) {
        ssize_t n = recv(fd, buf + len, total_needed - len, 0);
        if (n <= 0) { free(buf); return; }
        len += (size_t)n;
    }
    buf[len] = '\0';

    if (strcmp(method, "GET") == 0 && strcmp(path, "/health") == 0) {
        char out[256];
        snprintf(out, sizeof out,
            "{\"status\":\"ok\",\"voice\":\"kanti-tiny\",\"sample_rate\":%d,\"version\":\"%s\"}",
            kanti_sample_rate(), kanti_version());
        send_json(fd, 200, "OK", out);
        free(buf);
        return;
    }

    if (strcmp(method, "GET") == 0 && strcmp(path, "/") == 0) {
        char hdr[256];
        int hlen = snprintf(hdr, sizeof hdr,
            "HTTP/1.1 200 OK\r\n"
            "Content-Type: text/html; charset=utf-8\r\n"
            "Content-Length: %zu\r\n"
            "Connection: close\r\n"
            "\r\n", sizeof PAGE);
        if (send_all(fd, hdr, (size_t)hlen) == 0) send_all(fd, PAGE, sizeof PAGE);
        free(buf);
        return;
    }

    if (strcmp(method, "GET") == 0 && strcmp(path, "/v1/models") == 0) {
        send_json(fd, 200, "OK",
            "{\"object\":\"list\",\"data\":[{\"id\":\"kanti-tiny\",\"object\":\"model\",\"owned_by\":\"kanti-ai\"}]}");
        free(buf);
        return;
    }

    if (strcmp(method, "POST") == 0 && strcmp(path, "/v1/audio/speech") == 0) {
        speech_req req;
        if (parse_speech_json(buf + hdr_len, content_length, &req) != 0) {
            free(req.input);
            free(req.format);
            send_json(fd, 400, "Bad Request", "{\"error\":{\"message\":\"invalid JSON body\",\"type\":\"invalid_request_error\"}}");
            free(buf);
            return;
        }
        if (!req.input || req.input[0] == '\0') {
            free(req.input);
            free(req.format);
            send_json(fd, 400, "Bad Request", "{\"error\":{\"message\":\"input must not be empty\",\"type\":\"invalid_request_error\"}}");
            free(buf);
            return;
        }

        const char *fmt = req.format ? req.format : "wav";
        int is_wav = (strcmp(fmt, "wav") == 0);
        int is_pcm = (strcmp(fmt, "pcm") == 0);
        if (!is_wav && !is_pcm) {
            free(req.input);
            free(req.format);
            send_json(fd, 400, "Bad Request", "{\"error\":{\"message\":\"response_format must be wav or pcm\",\"type\":\"invalid_request_error\"}}");
            free(buf);
            return;
        }

        if (is_pcm && req.stream) {
            chunked_ctx cctx = { fd, 0, 0 };
            int r = kanti_stream(req.input, req.seed, stream_pcm_chunk, &cctx);
            if (!cctx.headers_sent) {
                char errjson[256];
                int status = (r == KANTI_ERR_EMPTY_TEXT || r == KANTI_ERR_INVALID_ARG) ? 400 : 422;
                snprintf(errjson, sizeof errjson, "{\"error\":{\"message\":\"%s\",\"code\":%d}}", kanti_strerror(r), r);
                send_json(fd, status, status == 400 ? "Bad Request" : "Unprocessable Entity", errjson);
            } else if (!cctx.io_err) {
                send_all(fd, "0\r\n\r\n", 5);
            }
        } else if (is_pcm) {
            int16_t *pcm = NULL;
            size_t nsamples = 0;
            int err = kanti_say(req.input, req.seed, &pcm, &nsamples);
            if (err != KANTI_OK) {
                char errjson[256];
                int status = (err == KANTI_ERR_EMPTY_TEXT || err == KANTI_ERR_INVALID_ARG) ? 400 : 422;
                snprintf(errjson, sizeof errjson, "{\"error\":{\"message\":\"%s\",\"code\":%d}}", kanti_strerror(err), err);
                send_json(fd, status, status == 400 ? "Bad Request" : "Unprocessable Entity", errjson);
            } else {
                size_t nbytes = nsamples * 2u;
                uint8_t *le = (uint8_t *)malloc(nbytes);
                if (le) {
                    for (size_t i = 0; i < nsamples; i++) {
                        uint16_t v = (uint16_t)pcm[i];
                        le[i * 2] = (uint8_t)(v & 0xFFu);
                        le[i * 2 + 1] = (uint8_t)(v >> 8);
                    }
                    char hdr[512];
                    int hlen = snprintf(hdr, sizeof hdr,
                        "HTTP/1.1 200 OK\r\n"
                        "Content-Type: audio/pcm; rate=24000; channels=1; format=s16le\r\n"
                        "Content-Length: %zu\r\n"
                        "X-Kanti-Sample-Rate: 24000\r\n"
                        "Connection: close\r\n"
                        "\r\n", nbytes);
                    send_all(fd, hdr, (size_t)hlen);
                    send_all(fd, le, nbytes);
                    free(le);
                }
                kanti_free(pcm);
            }
        } else {
            uint8_t *wav = NULL;
            size_t wlen = 0;
            int err = kanti_wav(req.input, req.seed, &wav, &wlen);
            if (err != KANTI_OK) {
                char errjson[256];
                int status = (err == KANTI_ERR_EMPTY_TEXT || err == KANTI_ERR_INVALID_ARG) ? 400 : 422;
                snprintf(errjson, sizeof errjson, "{\"error\":{\"message\":\"%s\",\"code\":%d}}", kanti_strerror(err), err);
                send_json(fd, status, status == 400 ? "Bad Request" : "Unprocessable Entity", errjson);
            } else if (req.stream) {
                const char *hdr =
                    "HTTP/1.1 200 OK\r\n"
                    "Content-Type: audio/wav\r\n"
                    "Transfer-Encoding: chunked\r\n"
                    "X-Kanti-Sample-Rate: 24000\r\n"
                    "Connection: close\r\n"
                    "\r\n";
                if (send_all(fd, hdr, strlen(hdr)) == 0) {
                    size_t off = 0;
                    while (off < wlen) {
                        size_t chunk = (wlen - off > 4096u) ? 4096u : (wlen - off);
                        char chdr[32];
                        int clen = snprintf(chdr, sizeof chdr, "%zx\r\n", chunk);
                        if (send_all(fd, chdr, (size_t)clen) != 0 ||
                            send_all(fd, wav + off, chunk) != 0 ||
                            send_all(fd, "\r\n", 2) != 0) break;
                        off += chunk;
                    }
                    send_all(fd, "0\r\n\r\n", 5);
                }
                kanti_free(wav);
            } else {
                char hdr[512];
                int hlen = snprintf(hdr, sizeof hdr,
                    "HTTP/1.1 200 OK\r\n"
                    "Content-Type: audio/wav\r\n"
                    "Content-Length: %zu\r\n"
                    "X-Kanti-Sample-Rate: 24000\r\n"
                    "Connection: close\r\n"
                    "\r\n", wlen);
                send_all(fd, hdr, (size_t)hlen);
                send_all(fd, wav, wlen);
                kanti_free(wav);
            }
        }

        free(req.input);
        free(req.format);
        free(buf);
        return;
    }

    send_json(fd, 404, "Not Found", "{\"error\":\"not found\"}");
    free(buf);
}

int main(int argc, char **argv) {
    const char *env_host = getenv("KANTI_HOST");
    const char *env_port = getenv("KANTI_PORT");
    const char *host = (env_host && env_host[0]) ? env_host : "127.0.0.1";
    int port = (env_port && env_port[0]) ? atoi(env_port) : 8080;

    for (int i = 1; i < argc; i++) {
        if ((strcmp(argv[i], "--host") == 0 || strcmp(argv[i], "-h") == 0) && i + 1 < argc) {
            host = argv[++i];
        } else if ((strcmp(argv[i], "--port") == 0 || strcmp(argv[i], "-p") == 0) && i + 1 < argc) {
            port = atoi(argv[++i]);
        } else if (strcmp(argv[i], "--help") == 0) {
            printf("usage: kanti-server [--host 127.0.0.1] [--port 8080]\n");
            return 0;
        }
    }

    /* sigaction without SA_RESTART: signal() restarts accept() on macOS. */
    struct sigaction sa;
    memset(&sa, 0, sizeof sa);
    sa.sa_handler = handle_sig;
    sigemptyset(&sa.sa_mask);
    sigaction(SIGINT, &sa, NULL);
    sigaction(SIGTERM, &sa, NULL);
    signal(SIGPIPE, SIG_IGN);

    kanti_init();

    int srv = socket(AF_INET, SOCK_STREAM, 0);
    if (srv < 0) { perror("socket"); return 1; }
    int yes = 1;
    setsockopt(srv, SOL_SOCKET, SO_REUSEADDR, &yes, sizeof yes);

    struct sockaddr_in addr;
    memset(&addr, 0, sizeof addr);
    addr.sin_family = AF_INET;
    addr.sin_port = htons((uint16_t)port);
    if (inet_pton(AF_INET, host, &addr.sin_addr) != 1) {
        fprintf(stderr, "invalid bind host: %s\n", host);
        close(srv);
        return 1;
    }

    if (bind(srv, (struct sockaddr *)&addr, sizeof addr) != 0) {
        perror("bind");
        close(srv);
        return 1;
    }
    if (listen(srv, 16) != 0) {
        perror("listen");
        close(srv);
        return 1;
    }

    struct sockaddr_in bound;
    socklen_t blen = sizeof bound;
    if (getsockname(srv, (struct sockaddr *)&bound, &blen) == 0) {
        port = ntohs(bound.sin_port);
    }

    fprintf(stdout, "kanti-server listening on http://%s:%d\n", host, port);
    fflush(stdout);

    while (!g_stop) {
        int cfd = accept(srv, NULL, NULL);
        if (cfd < 0) {
            if (errno == EINTR) continue;
            break;
        }
        struct timeval tv;
        tv.tv_sec = 30;
        tv.tv_usec = 0;
        setsockopt(cfd, SOL_SOCKET, SO_RCVTIMEO, &tv, sizeof tv);
        setsockopt(cfd, SOL_SOCKET, SO_SNDTIMEO, &tv, sizeof tv);
        handle_client(cfd);
        close(cfd);
    }

    close(srv);
    return 0;
}

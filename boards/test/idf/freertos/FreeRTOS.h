/* Just enough of FreeRTOS on threads to run the two-core voice on a desktop. */
#pragma once
#include <pthread.h>
#include <stdint.h>
#include <stdlib.h>
#include <time.h>
typedef uint32_t TickType_t;
typedef int BaseType_t;
typedef struct { pthread_mutex_t m; pthread_cond_t c; int full; } *SemaphoreHandle_t;
#define portMAX_DELAY 0xffffffffu
#define pdMS_TO_TICKS(ms) (ms)
static inline TickType_t xTaskGetTickCount(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return (TickType_t)(t.tv_sec * 1000 + t.tv_nsec / 1000000);
}
static inline void vTaskDelay(TickType_t n) { (void)n; }
static inline SemaphoreHandle_t xSemaphoreCreateBinary(void) {
    SemaphoreHandle_t s = calloc(1, sizeof *s);
    pthread_mutex_init(&s->m, 0);
    pthread_cond_init(&s->c, 0);
    return s;
}
static inline void xSemaphoreGive(SemaphoreHandle_t s) {
    pthread_mutex_lock(&s->m);
    s->full = 1;
    pthread_cond_signal(&s->c);
    pthread_mutex_unlock(&s->m);
}
static inline void xSemaphoreTake(SemaphoreHandle_t s, TickType_t wait) {
    (void)wait;
    pthread_mutex_lock(&s->m);
    while (!s->full) pthread_cond_wait(&s->c, &s->m);
    s->full = 0;
    pthread_mutex_unlock(&s->m);
}
typedef struct { void (*f)(void *); void *arg; } shim_task;
static inline void *shim_run(void *p) { shim_task t = *(shim_task *)p; free(p); t.f(t.arg); return 0; }
static inline void xTaskCreatePinnedToCore(void (*f)(void *), const char *name, uint32_t stack, void *arg, int priority, void *handle, int core) {
    (void)name; (void)stack; (void)priority; (void)handle; (void)core;
    shim_task *t = malloc(sizeof *t);
    t->f = f;
    t->arg = arg;
    pthread_t id;
    pthread_create(&id, 0, shim_run, t);
    pthread_detach(id);
}

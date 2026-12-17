#ifndef SENKO_TRAFFIC_HISTORY_H
#define SENKO_TRAFFIC_HISTORY_H

#include <stdint.h>
#include <string.h>

enum { SENKO_RATE_SAMPLES = 60 };

typedef struct {
    double rate[2][SENKO_RATE_SAMPLES];
    unsigned next, count;
    uint64_t down, up;
    double at;
    int known;
} senko_traffic_history_t;

static inline void senko_traffic_sample(senko_traffic_history_t *h, int known,
                                        uint64_t down, uint64_t up, double now) {
    double elapsed = now - h->at;
    /* a restarted tunnel has a new counter origin */
    if (!known || !h->known || down < h->down || up < h->up ||
        elapsed <= 0 || elapsed > 5.0) {
        memset(h, 0, sizeof *h);
        if (!known) return;
    } else {
        if (elapsed < 0.2) return;
        h->rate[0][h->next] = (down - h->down) / elapsed;
        h->rate[1][h->next] = (up - h->up) / elapsed;
        h->next = (h->next + 1) % SENKO_RATE_SAMPLES;
        if (h->count < SENKO_RATE_SAMPLES) ++h->count;
    }
    h->down = down;
    h->up = up;
    h->known = 1;
    h->at = now;
}

static inline double senko_traffic_rate(const senko_traffic_history_t *h,
                                       unsigned direction, unsigned age) {
    if (direction > 1 || age >= h->count) return 0;
    return h->rate[direction][(h->next + SENKO_RATE_SAMPLES - 1 - age) % SENKO_RATE_SAMPLES];
}
#endif

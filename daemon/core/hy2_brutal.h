#ifndef SENKO_HY2_BRUTAL_H
#define SENKO_HY2_BRUTAL_H

#include <stdint.h>
#include <stddef.h>

typedef struct {
    uint64_t second;
    unsigned acked, lost;
} hy2_sample_t;

typedef struct {
    uint64_t rate;
    hy2_sample_t samples[5];
} hy2_brutal_t;

static inline uint64_t hy2_peer_rate(const uint8_t *p, size_t n) {
    uint64_t rate = 0;
    if (!n || n > 20) return 0;
    for (size_t i = 0; i < n; ++i) {
        if (p[i] < '0' || p[i] > '9') return 0;
        unsigned d = p[i] - '0';
        if (rate > (UINT64_MAX - d) / 10) return 0;
        rate = rate * 10 + d;
    }
    return rate;
}

static inline uint64_t hy2_upload_rate(uint64_t requested, uint64_t peer, int force) {
    return force || requested < peer ? requested : peer;
}

/* the peer states bytes delivered per second. replace losses over the last
   five seconds, with the same 80 percent ack floor as the core */
static inline double hy2_brutal_sample(hy2_brutal_t *b, uint64_t second, int lost) {
    hy2_sample_t *slot = &b->samples[second % 5];
    if (slot->second != second) *slot = (hy2_sample_t){second, 0, 0};
    if (lost) ++slot->lost;
    else ++slot->acked;
    uint64_t acked = 0, total = 0;
    for (unsigned i = 0; i < 5; ++i) {
        slot = &b->samples[i];
        if (second - slot->second >= 5) continue;
        acked += slot->acked;
        total += (uint64_t)slot->acked + slot->lost;
    }
    if (total < 50) return (double)b->rate;
    double ratio = (double)acked / total;
    return b->rate / (ratio < 0.8 ? 0.8 : ratio);
}

#endif

#include "traffic_history.h"
#include <assert.h>

int main(void) {
    senko_traffic_history_t h = {0};
    senko_traffic_sample(&h, 1, 100, 10, 0);
    senko_traffic_sample(&h, 1, 110, 11, 0.1);
    assert(!h.count);
    senko_traffic_sample(&h, 1, 200, 30, 2);
    assert(senko_traffic_rate(&h, 0, 0) == 50);
    assert(senko_traffic_rate(&h, 1, 0) == 10);
    senko_traffic_sample(&h, 1, 0, 31, 3);
    assert(!h.count && h.known);
    for (unsigned i = 1; i <= 70; ++i)
        senko_traffic_sample(&h, 1, i * i, 31 + i, 3 + i);
    assert(h.count == 60 && senko_traffic_rate(&h, 0, 59) == 21);
    assert(senko_traffic_rate(&h, 0, 0) == 139);
    senko_traffic_sample(&h, 1, 5000, 110, 80);
    assert(!h.count);
    senko_traffic_sample(&h, 0, 0, 0, 81);
    assert(!h.known);
    return 0;
}

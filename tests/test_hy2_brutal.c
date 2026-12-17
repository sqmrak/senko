#include "hy2_brutal.h"
#include <assert.h>

int main(void) {
    assert(hy2_peer_rate((const uint8_t *)"65536", 5) == 65536);
    assert(!hy2_peer_rate((const uint8_t *)"auto", 4));
    assert(!hy2_peer_rate((const uint8_t *)"18446744073709551616", 20));
    assert(hy2_upload_rate(100000, 0, 0) == 0);
    assert(hy2_upload_rate(100000, 0, 1) == 100000);
    assert(hy2_upload_rate(100000, 70000, 0) == 70000);
    hy2_brutal_t b = {.rate = 100000};
    for (int i = 0; i < 49; ++i)
        assert(hy2_brutal_sample(&b, 10, i < 15) == 100000);
    assert(hy2_brutal_sample(&b, 11, 0) == 125000);
    assert(hy2_brutal_sample(&b, 15, 0) == 100000);
    return 0;
}
